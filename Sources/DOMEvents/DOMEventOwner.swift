#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import JavaScriptKit
import Events
import WebFoundation

/// MainActor-owned property-handler registrations for one concrete DOM wrapper.
@MainActor public final class DOMEventOwner {
    package enum NativeOperationBoundary { case beforePropertyGet, afterPropertyGet, beforePropertySet, afterPropertySet }
    package enum CleanupResult { case detached, deferred, retained(String) }
    @MainActor package final class LifecycleReceipt {
        package fileprivate(set) var allocations = 0
        package fileprivate(set) var releases = 0
        package fileprivate(set) var manualReleases = 0
        package init() {}
    }
    private enum State: Equatable { case open, shuttingDown, closed, poisoned }
    private enum SlotState: Equatable { case pending, active, retiring, poisoned }
    private enum NativeSlot: Equatable { case absent, uncertain, attached, detached }
    private struct Key: Hashable {
        let containerType: ObjectIdentifier
        let property: String
        init(_ property: String, _ container: AnyContainer) {
            self.containerType = ObjectIdentifier(Swift.type(of: container))
            self.property = property
        }
    }
    private final class Generation {
        let receiver: JSValue
        let key: Key
        let container: AnyContainer
        let receipt: LifecycleReceipt?
        var state: SlotState = .pending
        var nativeSlot: NativeSlot = .absent
        var operationDepth = 0
        var cleanupActive = false
        var retainedHold: RetainedHold?
        init(receiver: JSValue, key: Key, container: AnyContainer, receipt: LifecycleReceipt?) {
            self.receiver = receiver
            self.key = key
            self.container = container
            self.receipt = receipt
        }
    }

    private struct RetainedHold { let ticket: UInt64? }
    private var generations: [Key: Generation] = [:]
    private var reservedKeys: Set<Key> = []
    private var localOperations = 0
    private var stateBeforePoison: State?
    private var state: State = .open
    private let barrier: EventOwnerTeardownBarrier?
    private weak var boundOwner: AnyObject?
    private var boundIdentity: ObjectIdentifier?
    private var lifecycleReceipt: LifecycleReceipt?
    package func setLifecycleReceipt(_ receipt: LifecycleReceipt?) { lifecycleReceipt = receipt }
    private var nativeOperationHook: ((NativeOperationBoundary) throws -> Void)?

    public convenience init() { self.init(barrier: nil) }
    package init(barrier: EventOwnerTeardownBarrier?) { self.barrier = barrier }
    package func setNativeOperationHook(_ hook: ((NativeOperationBoundary) throws -> Void)?) { nativeOperationHook = hook }

    private func canCommit(_ ticket: UInt64?) -> Bool {
        guard let ticket else { return true }
        return barrier?.canCommit(ticket) ?? false
    }

    private func withOperation<T>(_ body: (UInt64?) throws -> T) rethrows -> T {
        localOperations += 1
        let ticket = barrier?.enterOperation()
        defer {
            leaveLocalOperation()
            if let ticket { barrier?.leaveOperation(ticket) }
        }
        return try body(ticket)
    }

    private func leaveLocalOperation() {
        precondition(localOperations > 0)
        localOperations -= 1
        finishReusableShutdownIfEmpty()
    }

    package func checkAdmission(owner: AnyObject) throws {
        guard state == .open, barrier?.admit() != false else { throw EventListenerRegistrationError.ownerUnavailable }
        let identity = ObjectIdentifier(owner)
        if let boundIdentity {
            guard boundIdentity == identity, boundOwner === owner else { throw EventListenerRegistrationError.ownerUnavailable }
        } else {
            boundIdentity = identity
            boundOwner = owner
        }
    }

    func install(owner: AnyObject, key property: String, candidate: AnyContainer, receiver: @autoclosure () -> JSValue) {
        #if arch(wasm32)
        do { try installChecked(owner: owner, property: property, candidate: candidate, receiver: receiver) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "DOM property registration").description) }
        #endif
    }

    // Same transaction as the typed fluent path; package fixture uses the
    // ordinary Event container without exposing a public recovery API.
    package func installForTesting(owner: AnyObject, property: String, receiver: @autoclosure () -> JSValue, handler: @escaping (AnyEvent) -> Void) throws {
        #if arch(wasm32)
        try checkAdmission(owner: owner)
        try installChecked(owner: owner, property: property, candidate: Container<Event> { handler($0) }, receiver: receiver)
        #else
        throw EventListenerRegistrationError.runtimeUnavailable
        #endif
    }

    #if arch(wasm32)
    private func installChecked(owner: AnyObject, property: String, candidate: AnyContainer, receiver: () -> JSValue) throws {
        try withOperation { ticket in
            defer {
                // A discarded candidate must drop its handler references
                // behind the operation hold, not when the caller's frame ends.
                if !candidate.isAddedToDOM { candidate.shutdown() }
            }
            try installGeneration(owner: owner, property: property, candidate: candidate, receiver: receiver, ticket: ticket)
        }
    }

    private func installGeneration(owner: AnyObject, property: String, candidate: AnyContainer, receiver: () -> JSValue, ticket: UInt64?) throws {
        try checkAdmission(owner: owner)
        let key = Key(property, candidate)
        guard reservedKeys.insert(key).inserted else { throw EventListenerRegistrationError.registrationCancelled }
        defer { reservedKeys.remove(key) }
        let actualReceiver = receiver()
        guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
        let target = try EventListenerOwner.checkedPropertyReceiver(actualReceiver)
        guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
        if let current = generations[key] {
            guard current.state == .active, current.operationDepth == 0, !current.cleanupActive else {
                throw EventListenerRegistrationError.registrationCancelled
            }
            let same = sameLiveGeneration(current, receiver: actualReceiver)
            guard state == .open, canCommit(ticket), generations[key] === current, current.state == .active else {
                throw EventListenerRegistrationError.registrationCancelled
            }
            if same {
                current.container.appendHandlers(from: candidate)
                return
            }
            current.state = .retiring
            current.container.isAddedToDOM = false
            do {
                guard try retire(current) else { throw EventListenerRegistrationError.registrationCancelled }
            } catch {
                poison(current, message: JavaScriptError.snapshot(error, stage: "DOM property replacement detach").description)
            }
            if generations[key] === current { generations[key] = nil }
        }
        guard state == .open, barrier?.admit() != false, canCommit(ticket), generations[key] == nil else {
            throw EventListenerRegistrationError.registrationCancelled
        }

        candidate.dispatchBarrier = barrier
        candidate.dispatchCheck = { [weak self, weak candidate] in
            guard let self, let candidate else { return false }
            return self.isCurrentGeneration(key, candidate: candidate)
        }
        candidate.isAddedToDOM = false
        let pending = Generation(receiver: actualReceiver, key: key, container: candidate, receipt: lifecycleReceipt)
        pending.operationDepth = 1
        generations[key] = pending
        let callback = candidate.closure
        pending.receipt?.allocations += 1
        var failure: Error? = nil
        do {
            pending.nativeSlot = .uncertain
            guard try reflectSet(target, key: property, value: callback.jsValue, shouldWrite: {
                self.state == .open && self.canCommit(ticket) && pending.state == .pending && self.generations[key] === pending
            }) else { throw EventListenerRegistrationError.registrationCancelled }
            pending.nativeSlot = .attached
            let installed = try reflectGet(target, key: property)
            guard sameValue(installed, callback.jsValue) else { throw EventListenerRegistrationError.registrationCancelled }
        } catch let error as EventListenerRegistrationError { failure = error }
        catch { failure = JavaScriptError.snapshot(error, stage: "DOM property installation") }
        pending.operationDepth = 0
        if failure == nil, state == .open, canCommit(ticket), generations[key] === pending, pending.state == .pending {
            pending.state = .active
            candidate.isAddedToDOM = true
            return
        }
        pending.state = .retiring
        candidate.isAddedToDOM = false
        do {
            guard try retire(pending) else { throw EventListenerRegistrationError.registrationCancelled }
        } catch {
            let original = failure.map { JavaScriptError.snapshot($0, stage: "DOM property registration").description } ?? "DOM property registration cancelled"
            let rollback = JavaScriptError.snapshot(error, stage: "DOM property rollback")
            poison(pending, message: "\(original); \(rollback.description)")
        }
        if generations[key] === pending { generations[key] = nil }
        throw failure ?? EventListenerRegistrationError.registrationCancelled
    }
    #endif

    private func sameLiveGeneration(_ generation: Generation, receiver: JSValue) -> Bool {
        #if arch(wasm32)
        guard let target = generation.receiver.object, let callback = generation.container.allocatedClosure else { return false }
        generation.operationDepth += 1
        do {
            let current = try reflectGet(target, key: generation.key.property)
            let matches = sameValue(generation.receiver, receiver) && sameValue(current, callback.jsValue)
            finishIdentityRead(generation)
            return matches
        } catch {
            let failure = JavaScriptError.snapshot(error, stage: "DOM property identity read")
            generation.operationDepth -= 1
            poison(generation, message: failure.description)
        }
        #else
        return false
        #endif
    }

    private func finishIdentityRead(_ generation: Generation) {
        generation.operationDepth -= 1
        guard generation.operationDepth == 0, generation.state == .retiring else { return }
        do {
            guard try retire(generation) else { return }
            if generations[generation.key] === generation { generations[generation.key] = nil }
            finishReusableShutdownIfEmpty()
        } catch {
            poison(generation, message: JavaScriptError.snapshot(error, stage: "DOM property deferred detach").description)
        }
    }

    private func isCurrentGeneration(_ key: Key, candidate: AnyContainer) -> Bool {
        withOperation { ticket in
            guard state == .open, barrier?.admit() != false,
                  let generation = generations[key], generation.state == .active,
                  generation.container === candidate else { return false }
            let matches = sameLiveGeneration(generation, receiver: generation.receiver)
            return matches && state == .open && barrier?.admit() != false && canCommit(ticket)
                && generations[key] === generation && generation.state == .active
        }
    }

    private func sameValue(_ lhs: JSValue, _ rhs: JSValue) -> Bool {
        guard let constructor = JSObject.global["Object"].function,
              let isFunction = constructor["is"].function else { preconditionFailure("Object.is is unavailable") }
        return isFunction.callAsFunction(lhs, rhs).boolean == true
    }

    #if arch(wasm32)
    private func rawPropertyGet(_ receiver: JSObject, key: String) throws -> JSValue {
        guard let reflect = JSObject.global["Reflect"].object, let get = reflect["get"].function else {
            preconditionFailure("Reflect.get is unavailable")
        }
        return try get.throws.callAsFunction(this: reflect, receiver, key, receiver)
    }

    private func reflectGet(_ receiver: JSObject, key: String) throws -> JSValue {
        try nativeOperationHook?(.beforePropertyGet)
        let result = try rawPropertyGet(receiver, key: key)
        if let hook = nativeOperationHook {
            try hook(.afterPropertyGet)
            // The controlled hook can perform an external replacement. Never
            // use its stale pre-reentry property value as a detach proof.
            return try rawPropertyGet(receiver, key: key)
        }
        return result
    }

    private func reflectSet(_ receiver: JSObject, key: String, value: JSValue,
                            expectedOwnedValue: JSValue? = nil,
                            shouldWrite: () -> Bool = { true }) throws -> Bool {
        try nativeOperationHook?(.beforePropertySet)
        guard shouldWrite() else { throw EventListenerRegistrationError.registrationCancelled }
        if let expectedOwnedValue, !sameValue(try rawPropertyGet(receiver, key: key), expectedOwnedValue) {
            // Another native callback replaced ours during the read/set hook.
            // It is not ours to clear; the caller still verifies read-back.
            return true
        }
        guard let reflect = JSObject.global["Reflect"].object, let set = reflect["set"].function else {
            preconditionFailure("Reflect.set is unavailable")
        }
        let result = try set.throws.callAsFunction(this: reflect, receiver, key, value, receiver)
        try nativeOperationHook?(.afterPropertySet)
        guard let accepted = result.boolean else { throw EventListenerRegistrationError.registrationCancelled }
        return accepted
    }
    #endif

    private func retire(_ generation: Generation) throws -> Bool {
        guard !generation.cleanupActive, generation.operationDepth == 0 else { return false }
        generation.cleanupActive = true
        defer { generation.cleanupActive = false }
        #if arch(wasm32)
        if generation.nativeSlot == .uncertain || generation.nativeSlot == .attached {
            guard let target = generation.receiver.object,
                  let callback = generation.container.allocatedClosure else {
                throw EventListenerRegistrationError.registrationCancelled
            }
            generation.nativeSlot = .uncertain
            generation.operationDepth += 1
            defer { generation.operationDepth -= 1 }
            let current = try reflectGet(target, key: generation.key.property)
            if sameValue(current, callback.jsValue) {
                guard try reflectSet(target, key: generation.key.property, value: .null, expectedOwnedValue: callback.jsValue) else {
                    throw EventListenerRegistrationError.registrationCancelled
                }
                let detachedValue = try reflectGet(target, key: generation.key.property)
                guard !sameValue(detachedValue, callback.jsValue) else { throw EventListenerRegistrationError.registrationCancelled }
            }
            generation.nativeSlot = .detached
        }
        #else
        generation.nativeSlot = .detached
        #endif
        guard generation.nativeSlot == .absent || generation.nativeSlot == .detached else {
            throw EventListenerRegistrationError.registrationCancelled
        }
        generation.container.shutdown()
        if generation.container.releaseAfterProof() {
            generation.receipt?.releases += 1
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            generation.receipt?.manualReleases += 1
            #endif
        }
        return true
    }

    private func poison(_ generation: Generation, message: String) -> Never {
        generation.state = .poisoned
        generation.container.isAddedToDOM = false
        state = .poisoned
        generations[generation.key] = generation
        preconditionFailure("DOM property cleanup retained its callback: \(message)")
    }

    package func attemptCleanupForTesting(property: String) -> CleanupResult {
        withOperation { _ in
            let (result, hold) = recoverFixtureGeneration(property)
            if let hold {
                leaveLocalOperation()
                if let ticket = hold.ticket { barrier?.leaveOperation(ticket) }
            }
            return result
        }
    }

    private func recoverFixtureGeneration(_ property: String) -> (CleanupResult, RetainedHold?) {
        let matches = generations.values.filter { $0.key.property == property }
        precondition(matches.count <= 1, "Fixture property must identify one exact typed generation")
        guard let generation = matches.first else { return (.detached, nil) }
        generation.state = .retiring
        generation.container.isAddedToDOM = false
        do {
            guard try retire(generation) else { return (.deferred, nil) }
            if generations[generation.key] === generation { generations[generation.key] = nil }
            let hold = generation.retainedHold
            generation.retainedHold = nil
            if state == .poisoned, !generations.values.contains(where: { $0.retainedHold != nil }) {
                state = stateBeforePoison ?? .closed
                stateBeforePoison = nil
            }
            return (.detached, hold)
        } catch {
            if generation.retainedHold == nil {
                localOperations += 1
                generation.retainedHold = RetainedHold(ticket: barrier?.enterOperation())
            }
            if state != .poisoned { stateBeforePoison = state }
            state = .poisoned
            generation.state = .poisoned
            generations[generation.key] = generation
            return (.retained(JavaScriptError.snapshot(error, stage: "DOM property cleanup fixture").description), nil)
        }
    }

    private func drain(terminal: Bool) {
        guard state != .poisoned else { preconditionFailure("DOM property owner is poisoned; callback retained") }
        guard state != .closed else { return }
        if state == .shuttingDown {
            if terminal { state = .closed }
            return
        }
        withOperation { _ in
            state = terminal ? .closed : .shuttingDown
            drainGenerations()
        }
    }

    private func drainGenerations() {
        let current = Array(generations.values)
        var failures: [String] = []
        for generation in current {
            guard generations[generation.key] === generation,
                  generation.retainedHold == nil, generation.state != .poisoned else { continue }
            generation.state = .retiring
            generation.container.isAddedToDOM = false
        }
        for generation in current {
            // A previous generation's native cleanup may reenter the fixture
            // and retain this one. Only explicit fixture recovery owns its hold.
            guard generations[generation.key] === generation,
                  generation.retainedHold == nil, generation.state == .retiring,
                  generation.operationDepth == 0, !generation.cleanupActive else { continue }
            do {
                guard try retire(generation) else { continue }
                if generations[generation.key] === generation { generations[generation.key] = nil }
            } catch {
                generation.state = .poisoned
                generations[generation.key] = generation
                failures.append(JavaScriptError.snapshot(error, stage: "DOM property teardown").description)
            }
        }
        if !failures.isEmpty {
            state = .poisoned
            preconditionFailure("DOM property teardown retained callbacks: \(failures.joined(separator: "; "))")
        }
    }

    private func finishReusableShutdownIfEmpty() {
        if state == .shuttingDown, generations.isEmpty, localOperations == 0 { state = .open }
    }

    public func shutdown() { drain(terminal: false) }
    public func close() { drain(terminal: true) }

    isolated deinit { close() }
}
