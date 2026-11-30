import JavaScriptKit
import Events
import WebFoundation

/// Owns one Worker-like wrapper's native `onerror` property generation.
public final class WorkerErrorOwner {
    package enum NativeOperationBoundary { case beforePropertyGet, afterPropertyGet, beforePropertySet, afterPropertySet }
    private enum State: Equatable { case open, shuttingDown, closed, poisoned }
    private enum GenerationState: Equatable { case pending, active, retiring, poisoned }
    private enum Slot: Equatable { case absent, uncertain, attached, detached }

    package final class LifecycleReceipt {
        package fileprivate(set) var allocations = 0
        package fileprivate(set) var releases = 0
        package fileprivate(set) var manualReleases = 0
        package init() {}
    }

    private final class Generation {
        let receiver: JSObject
        let receipt: LifecycleReceipt?
        var callback: JSClosure?
        var handler: (() -> Void)?
        var state: GenerationState = .pending
        var slot: Slot = .absent
        var operationDepth = 0
        var cleanupActive = false
        var released = false
        var retainedHold: RetainedHold?
        init(receiver: JSObject, receipt: LifecycleReceipt?, handler: @escaping () -> Void) {
            self.receiver = receiver
            self.receipt = receipt
            self.handler = handler
        }
    }

    private struct RetainedHold { let ticket: UInt64? }
    package enum CleanupResult { case detached, deferred, retained(String) }
    private var localOperations = 0
    private var replacementActive = false
    private var stateBeforePoison: State?
    private weak var boundOwner: AnyObject?
    private var boundIdentity: ObjectIdentifier?
    private var generation: Generation?
    private var state: State = .open
    private let barrier: EventOwnerTeardownBarrier?
    private var lifecycleReceipt: LifecycleReceipt?
    package func setLifecycleReceipt(_ receipt: LifecycleReceipt?) { lifecycleReceipt = receipt }
    private var nativeOperationHook: ((NativeOperationBoundary) throws -> Void)?

    public convenience init() { self.init(barrier: nil) }
    package init(barrier: EventOwnerTeardownBarrier?) { self.barrier = barrier }
    package func setNativeOperationHook(_ hook: ((NativeOperationBoundary) throws -> Void)?) { nativeOperationHook = hook }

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
        if state == .shuttingDown, generation == nil, localOperations == 0 { state = .open }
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

    package func set(owner: AnyObject, _ value: @autoclosure () -> JSValue, handler: @escaping () -> Void) {
        #if arch(wasm32)
        do { try setChecked(owner: owner, value(), handler: handler) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "Worker.onerror registration").description) }
        #endif
    }

    package func setChecked(owner: AnyObject, _ value: @autoclosure () -> JSValue, handler: @escaping () -> Void) throws {
        #if arch(wasm32)
        try withOperation { ticket in
            try install(owner: owner, value: value, handler: handler, ticket: ticket)
        }
        #else
        throw EventListenerRegistrationError.runtimeUnavailable
        #endif
    }

    #if arch(wasm32)
    private func install(owner: AnyObject, value: () -> JSValue, handler: @escaping () -> Void, ticket: UInt64?) throws {
        try checkAdmission(owner: owner)
        guard !replacementActive else { throw EventListenerRegistrationError.registrationCancelled }
        replacementActive = true
        defer { replacementActive = false }
        let actualReceiver = value()
        guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
        let target = try EventListenerOwner.checkedPropertyReceiver(actualReceiver)
        guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }

        if let old = generation {
            guard old.state == .active, old.operationDepth == 0, !old.cleanupActive else {
                throw EventListenerRegistrationError.registrationCancelled
            }
            old.state = .retiring
            do {
                guard try retire(old) else { throw EventListenerRegistrationError.registrationCancelled }
            }
            catch { poison(old, "Worker.onerror replacement detach failed", cause: error) }
            if generation === old { generation = nil }
        }
        guard state == .open, canCommit(ticket), generation == nil else { throw EventListenerRegistrationError.registrationCancelled }
        let candidate = Generation(receiver: target, receipt: lifecycleReceipt, handler: handler)
        candidate.operationDepth = 1
        generation = candidate
        candidate.callback = JSClosure { [weak self, weak candidate] _ in
            guard let self, let candidate, self.state == .open, self.generation === candidate,
                  candidate.state == .active, candidate.slot == .attached,
                  self.barrier?.admit() != false, let body = candidate.handler else { return .undefined }
            body()
            return .undefined
        }
        candidate.receipt?.allocations += 1
        var failure: Error? = nil
        do {
            candidate.slot = .uncertain
            guard try reflectSet(target, key: "onerror", value: candidate.callback!.jsValue, shouldWrite: {
                self.state == .open && self.canCommit(ticket) && self.generation === candidate && candidate.state == .pending
            }) else { throw EventListenerRegistrationError.registrationCancelled }
            candidate.slot = .attached
            guard sameValue(try reflectGet(target, key: "onerror"), candidate.callback!.jsValue) else {
                throw EventListenerRegistrationError.registrationCancelled
            }
        } catch let error as EventListenerRegistrationError { failure = error }
        catch { failure = JavaScriptError.snapshot(error, stage: "Worker.onerror installation") }
        candidate.operationDepth = 0
        if failure == nil, state == .open, candidate.state == .pending, generation === candidate, canCommit(ticket) {
            candidate.state = .active
            return
        }
        candidate.state = .retiring
        do {
            guard try retire(candidate) else { throw EventListenerRegistrationError.registrationCancelled }
        } catch {
            let original = failure.map { JavaScriptError.snapshot($0, stage: "Worker.onerror registration").description } ?? "Worker.onerror registration cancelled"
            let rollback = JavaScriptError.snapshot(error, stage: "Worker.onerror rollback")
            poison(candidate, "Worker.onerror rollback failed", cause: JavaScriptError(description: "\(original); \(rollback.description)", message: nil, stack: nil))
        }
        if generation === candidate { generation = nil }
        throw failure ?? EventListenerRegistrationError.registrationCancelled
    }
    #endif

    private func canCommit(_ ticket: UInt64?) -> Bool {
        guard let ticket else { return true }
        return barrier?.canCommit(ticket) ?? false
    }

    public func shutdown() { retireCurrent(terminal: false) }
    public func close() { retireCurrent(terminal: true) }

    private func retireCurrent(terminal: Bool) {
        guard state != .poisoned else { preconditionFailure("Worker.onerror owner is poisoned; callback retained") }
        guard state != .closed else { return }
        if state == .shuttingDown {
            if terminal { state = .closed }
            return
        }
        withOperation { _ in
            state = terminal ? .closed : .shuttingDown
            drainGeneration()
        }
    }

    private func drainGeneration() {
        guard let current = generation else { return }
        current.state = .retiring
        guard !current.cleanupActive, current.operationDepth == 0 else { return }
        do {
            guard try retire(current) else { return }
        }
        catch { poison(current, "Worker.onerror detach failed", cause: error) }
        if generation === current { generation = nil }
    }

    package func attemptCleanupForTesting() -> CleanupResult {
        withOperation { _ in
            let (result, hold) = recoverFixtureGeneration()
            if let hold {
                leaveLocalOperation()
                if let ticket = hold.ticket { barrier?.leaveOperation(ticket) }
            }
            return result
        }
    }

    private func recoverFixtureGeneration() -> (CleanupResult, RetainedHold?) {
        guard let current = generation else { return (.detached, nil) }
        current.state = .retiring
        do {
            guard try retire(current) else { return (.deferred, nil) }
            if generation === current { generation = nil }
            let hold = current.retainedHold
            current.retainedHold = nil
            if state == .poisoned {
                state = stateBeforePoison ?? .closed
                stateBeforePoison = nil
            }
            return (.detached, hold)
        } catch {
            if current.retainedHold == nil {
                localOperations += 1
                current.retainedHold = RetainedHold(ticket: barrier?.enterOperation())
            }
            if state != .poisoned { stateBeforePoison = state }
            state = .poisoned
            current.state = .poisoned
            return (.retained(JavaScriptError.snapshot(error, stage: "Worker.onerror cleanup fixture").description), nil)
        }
    }

    private func retire(_ current: Generation) throws -> Bool {
        guard !current.cleanupActive, current.operationDepth == 0 else { return false }
        current.cleanupActive = true
        defer { current.cleanupActive = false }
        #if arch(wasm32)
        if current.slot == .uncertain || current.slot == .attached {
            guard let callback = current.callback else { throw EventListenerRegistrationError.registrationCancelled }
            current.slot = .uncertain
            current.operationDepth += 1
            defer { current.operationDepth -= 1 }
            let installed = try reflectGet(current.receiver, key: "onerror")
            if sameValue(installed, callback.jsValue) {
                guard try reflectSet(current.receiver, key: "onerror", value: .null, expectedOwnedValue: callback.jsValue) else {
                    throw EventListenerRegistrationError.registrationCancelled
                }
                guard !sameValue(try reflectGet(current.receiver, key: "onerror"), callback.jsValue) else {
                    throw EventListenerRegistrationError.registrationCancelled
                }
            }
            current.slot = .detached
        }
        #else
        current.slot = .detached
        #endif
        guard current.slot == .absent || current.slot == .detached else {
            throw EventListenerRegistrationError.registrationCancelled
        }
        current.handler = nil
        if !current.released {
            current.released = true
            if let callback = current.callback {
                #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
                callback.release()
                current.receipt?.manualReleases += 1
                #endif
                current.callback = nil
                current.receipt?.releases += 1
            }
        }
        return true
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

    private func sameValue(_ lhs: JSValue, _ rhs: JSValue) -> Bool {
        guard let constructor = JSObject.global["Object"].function, let isFunction = constructor["is"].function else {
            preconditionFailure("Object.is is unavailable")
        }
        return isFunction.callAsFunction(lhs, rhs).boolean == true
    }

    private func poison(_ current: Generation, _ message: String, cause: Error) -> Never {
        current.state = .poisoned
        state = .poisoned
        generation = current
        preconditionFailure("\(message): \(JavaScriptError.snapshot(cause, stage: message).description)")
    }

    deinit { close() }
}
