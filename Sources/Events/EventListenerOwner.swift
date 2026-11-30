import JavaScriptKit
import WebFoundation

/// Errors reported by checked listener registration.
public enum EventListenerRegistrationError: Error, Equatable, CustomStringConvertible {
    case runtimeUnavailable
    case invalidTarget
    case invalidAbortSignal
    case unsupportedAbortSignal
    case ownerUnavailable
    case registrationCancelled

    public var description: String {
        switch self {
        case .runtimeUnavailable: "JavaScript runtime is unavailable"
        case .invalidTarget: "The receiver is not a usable EventTarget"
        case .invalidAbortSignal: "The signal is not a genuine AbortSignal"
        case .unsupportedAbortSignal: "This browser does not support AbortSignal.any required for deterministic signal cleanup"
        case .ownerUnavailable: "The EventTarget owner slot is closed or bound to another wrapper"
        case .registrationCancelled: "Registration was cancelled while native attachment was in progress"
        }
    }
}

extension EventListenerRegistrationError: BridgeContractDiagnostic {}

/// A handle for one exact registration. Dropping the handle leaves the listener installed.
public final class EventListenerRegistration {
    private weak var owner: EventListenerOwner?
    private let token: EventListenerOwner.Token
    package var tokenForTesting: EventListenerOwner.Token { token }

    package init(owner: EventListenerOwner, token: EventListenerOwner.Token) {
        self.owner = owner
        self.token = token
    }

    /// Removes this registration. Repeated calls are harmless.
    public func remove() { owner?.remove(token: token) }
}

/// Per-wrapper listener registry. Use synchronously in the JavaScript realm that owns its values.
public final class EventListenerOwner {
    package final class Token {}
    package enum CleanupResult { case complete, deferred, retained(String) }
    package enum RegistrationFixtureResult {
        case registered(EventListenerRegistration)
        case retained(EventListenerRegistration, String)
    }
    /// Fixture-owned counters at actual allocation/release transitions.
    /// A normal-mode release counts dropping the Swift bridge reference,
    /// never a claim about JavaScript GC timing.
    package final class LifecycleReceipt {
        package fileprivate(set) var targetAllocations = 0
        package fileprivate(set) var observerAllocations = 0
        package fileprivate(set) var targetReleases = 0
        package fileprivate(set) var observerReleases = 0
        package fileprivate(set) var manualTargetReleases = 0
        package fileprivate(set) var manualObserverReleases = 0
        package init() {}
    }

    private final class RegistrationFixtureCapture {
        var retainedDiagnostic: String?
    }
    package enum NativeOperationBoundary { case beforeTargetAdd, afterTargetAdd, beforeTargetRemove, afterTargetRemove, beforeObserverAdd, afterObserverAdd, beforeObserverRemove, afterObserverRemove }

    private enum EntryState: Equatable { case pending, active, cancelling, removed, poisoned }
    private enum NativeSlot: Equatable { case absent, uncertain, attached, detached }
    private enum CancellationCause: Equatable { case onceConsumed, abort, explicit }

    /// A nonfatal fixture failure owns this hold until its actual native slots
    /// are safely detached and cleanup-owned references have been relinquished.
    private struct RetainedPoisonHold {
        let sharedTicket: UInt64?
    }

    private final class Entry {
        let token: Token
        let receiver: JSObject
        let name: EventName
        let capture: Bool
        let group: Bool?
        let once: Bool
        let remove: JSFunction
        let receipt: LifecycleReceipt?
        var handler: ((AnyEvent) -> Void)?
        var closure: JSClosure?
        var observation: AbortObservation?
        var native: NativeSlot = .absent
        var state: EntryState = .pending
        var operationDepth = 0
        var cleanupActive = false
        var cancellationCause: CancellationCause?
        var retainedPoisonHold: RetainedPoisonHold?

        init(token: Token, receiver: JSObject, name: EventName, options: EventListenerAddOptions, remove: JSFunction, receipt: LifecycleReceipt?, handler: @escaping (AnyEvent) -> Void) {
            self.token = token
            self.receiver = receiver
            self.name = name
            self.capture = options.capture
            self.group = options.mozSystemGroup
            self.once = options.once
            self.remove = remove
            self.receipt = receipt
            self.handler = handler
        }
    }

    private weak var boundOwner: AnyObject?
    private var boundIdentity: ObjectIdentifier?
    private var entries: [ObjectIdentifier: Entry] = [:]
    private var state: State = .open
    private var localOperationCount = 0
    private var stateBeforePoison: State?
    private let barrier: EventOwnerTeardownBarrier?
    private var lifecycleReceipt: LifecycleReceipt?
    package func setLifecycleReceipt(_ receipt: LifecycleReceipt?) { lifecycleReceipt = receipt }
    private var nativeOperationHook: ((NativeOperationBoundary) throws -> Void)?
    private enum State { case open, shuttingDown, closed, poisoned }

    public convenience init() { self.init(barrier: nil) }
    package init(barrier: EventOwnerTeardownBarrier?) { self.barrier = barrier }
    package func setNativeOperationHook(_ hook: ((NativeOperationBoundary) throws -> Void)?) { nativeOperationHook = hook }

    // Shared brand check for property owners; no listener or callback allocated.
    package static func checkedPropertyReceiver(_ value: JSValue) throws -> JSObject {
        #if arch(wasm32)
        guard let target = value.object else { throw EventListenerRegistrationError.invalidTarget }
        guard let constructor = JSObject.global["EventTarget"].function,
              let prototype = constructor["prototype"].object,
              let remove = prototype["removeEventListener"].function else {
            throw EventListenerRegistrationError.runtimeUnavailable
        }
        do { try remove.throws.callAsFunction(this: target, "__swifweb_property_brand_check__", JSValue.null, false) }
        catch { throw EventListenerRegistrationError.invalidTarget }
        return target
        #else
        throw EventListenerRegistrationError.runtimeUnavailable
        #endif
    }

    private func bind(to owner: AnyObject) throws {
        let identity = ObjectIdentifier(owner)
        if let boundIdentity {
            guard boundIdentity == identity, boundOwner === owner else { throw EventListenerRegistrationError.ownerUnavailable }
            return
        }
        guard state == .open, barrier?.admit() != false else { throw EventListenerRegistrationError.ownerUnavailable }
        boundIdentity = identity
        boundOwner = owner
    }

    package func bindForTesting(_ owner: AnyObject) throws { try bind(to: owner) }

    private func canCommit(_ ticket: UInt64?) -> Bool {
        guard let ticket else { return true }
        return barrier?.canCommit(ticket) ?? false
    }

    // The operation body owns temporary transaction references. Its frame
    // returns before the local and shared admission holds are relinquished.
    private func withOperation<T>(_ body: (UInt64?) throws -> T) rethrows -> T {
        localOperationCount += 1
        let ticket = barrier?.enterOperation()
        defer {
            finishLocalOperation()
            if let ticket { barrier?.leaveOperation(ticket) }
        }
        return try body(ticket)
    }

    /// Holds wrapper admission while a caller resolves a receiver that may invoke JavaScript.
    package func withAdmission<T>(owner: AnyObject, _ body: () throws -> T) throws -> T {
        #if !arch(wasm32)
        throw EventListenerRegistrationError.runtimeUnavailable
        #else
        try withOperation { ticket in
            guard state == .open, barrier?.admit() != false else { throw EventListenerRegistrationError.ownerUnavailable }
            try bind(to: owner)
            guard canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
            return try body()
        }
        #endif
    }

    @discardableResult
    package func add(owner: AnyObject, receiver: @autoclosure () -> JSValue, name: EventName, options: EventListenerAddOptions, wantsUntrusted: Bool?, legacyUseCapture: Bool? = nil, handler: @escaping (AnyEvent) -> Void) throws -> EventListenerRegistration {
        #if !arch(wasm32)
        throw EventListenerRegistrationError.runtimeUnavailable
        #else
        try withOperation { ticket in
            try register(owner: owner, receiver: receiver, name: name, options: options,
                         wantsUntrusted: wantsUntrusted, legacyUseCapture: legacyUseCapture,
                         handler: handler, ticket: ticket)
        }
        #endif
    }

    // Nonfatal failed-add rollback fixture. Production add never supplies
    // this capture and always fail-stops on uncertain native ownership.
    package func addForTesting(owner: AnyObject, receiver: @autoclosure () -> JSValue, name: EventName,
                               options: EventListenerAddOptions, handler: @escaping (AnyEvent) -> Void) throws -> RegistrationFixtureResult {
        #if arch(wasm32)
        let capture = RegistrationFixtureCapture()
        let handle = try withOperation { ticket in
            try register(owner: owner, receiver: receiver, name: name, options: options,
                         wantsUntrusted: nil, legacyUseCapture: nil, handler: handler,
                         ticket: ticket, fixture: capture)
        }
        if let diagnostic = capture.retainedDiagnostic { return .retained(handle, diagnostic) }
        return .registered(handle)
        #else
        throw EventListenerRegistrationError.runtimeUnavailable
        #endif
    }

    #if arch(wasm32)
    private func register(owner: AnyObject, receiver: () -> JSValue, name: EventName,
                          options: EventListenerAddOptions, wantsUntrusted: Bool?,
                          legacyUseCapture: Bool?, handler: @escaping (AnyEvent) -> Void,
                          ticket: UInt64?, fixture: RegistrationFixtureCapture? = nil) throws -> EventListenerRegistration {
        guard state == .open, barrier?.admit() != false else { throw EventListenerRegistrationError.ownerUnavailable }
        try bind(to: owner)
        guard let target = receiver().object else { throw EventListenerRegistrationError.invalidTarget }
        guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
        guard let constructor = JSObject.global["EventTarget"].function,
              let prototype = constructor["prototype"].object,
              let add = prototype["addEventListener"].function,
              let remove = prototype["removeEventListener"].function else { throw EventListenerRegistrationError.runtimeUnavailable }
        do {
            try remove.throws.callAsFunction(this: target, "__swifweb_target_brand_check__", JSValue.null, false)
        } catch { throw EventListenerRegistrationError.invalidTarget }
        guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }

        if let signal = options.signal {
            do {
                if try signal.checkedAborted() { return EventListenerRegistration(owner: self, token: Token()) }
            } catch AbortObservationError.invalidSignal {
                throw EventListenerRegistrationError.invalidAbortSignal
            } catch AbortObservationError.runtimeUnavailable {
                throw EventListenerRegistrationError.runtimeUnavailable
            } catch {
                // The trusted native `aborted` getter throws for a non-signal
                // receiver. Classify that brand failure before allocating a
                // registration or touching the target.
                throw EventListenerRegistrationError.invalidAbortSignal
            }
            guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
            guard AbortSignal.supportsAny else { throw EventListenerRegistrationError.unsupportedAbortSignal }
            guard state == .open, canCommit(ticket) else { throw EventListenerRegistrationError.registrationCancelled }
        }

        let token = Token()
        let entry = Entry(token: token, receiver: target, name: name, options: options, remove: remove, receipt: lifecycleReceipt, handler: handler)
        let key = ObjectIdentifier(token)
        // One reservation spans the entire pending transaction, including
        // preparation, argument conversion, native calls and postchecks.
        entry.operationDepth = 1
        entries[key] = entry
        let callback = JSClosure { [weak self, weak token] args in
            guard let self, let token, let current = self.entries[ObjectIdentifier(token)] else { return .undefined }
            if current.state == .pending {
                if current.once { self.cancelState(current, cause: .onceConsumed) }
                return .undefined
            }
            guard self.state == .open, self.barrier?.admit() != false,
                  current.state == .active, let body = current.handler else { return .undefined }
            let event = BaseEvent(args.first ?? .undefined)
            if current.once { self.remove(token: token) }
            body(event)
            return .undefined
        }
        entry.closure = callback
        entry.receipt?.targetAllocations += 1

        // Snapshot any real failure while the pending transaction still owns
        // its resources. Cancellation-only outcomes never mask that failure.
        let failure: Error?
        do {
            try attach(entry, callback: callback, add: add, options: options,
                       wantsUntrusted: wantsUntrusted, legacyUseCapture: legacyUseCapture,
                       ticket: ticket)
            failure = nil
        } catch let contract as EventListenerRegistrationError {
            failure = contract
        } catch {
            failure = JavaScriptError.snapshot(error, stage: "EventTarget.addEventListener")
        }
        entry.operationDepth = 0

        if failure == nil, entry.state == .pending, state == .open, canCommit(ticket) {
            entry.state = .active
            return EventListenerRegistration(owner: self, token: token)
        }

        if failure != nil || entry.cancellationCause == nil {
            cancelState(entry, cause: .explicit)
        }
        do { try cleanup(entry, key: key) }
        catch {
            let rollback = JavaScriptError.snapshot(error, stage: "EventTarget registration rollback")
            let original: String
            if let contract = failure as? EventListenerRegistrationError {
                original = contract.description
            } else if let failure {
                original = JavaScriptError.snapshot(failure, stage: "EventTarget registration").description
            } else {
                original = "EventTarget registration cancelled"
            }
            let diagnostic = "\(original); \(rollback.description)"
            if let fixture {
                retainFixturePoison(entry, key: key)
                fixture.retainedDiagnostic = diagnostic
                return EventListenerRegistration(owner: self, token: token)
            }
            poison(entry, key: key, cause: JavaScriptError(description: diagnostic, message: nil, stack: nil))
        }
        if let failure { throw failure }
        if entry.cancellationCause == .explicit { throw EventListenerRegistrationError.registrationCancelled }
        return EventListenerRegistration(owner: self, token: Token())
    }

    private func pendingMayProceed(_ entry: Entry, signal: AbortSignal?, ticket: UInt64?) throws -> Bool {
        if state != .open || !canCommit(ticket) { cancelState(entry, cause: .explicit) }
        if let signal, try signal.checkedAborted() { cancelState(entry, cause: .abort) }
        if let observation = entry.observation, try observation.checkedDependentAborted() { cancelState(entry, cause: .abort) }
        return entry.state == .pending
    }

    private func attach(_ entry: Entry, callback: JSClosure, add: JSFunction,
                        options: EventListenerAddOptions, wantsUntrusted: Bool?,
                        legacyUseCapture: Bool?, ticket: UInt64?) throws {
        if let signal = options.signal {
            do {
                let observation = try AbortObservation(source: signal.jsValue) { [weak self, weak token = entry.token] in
                    guard let self, let token else { return }
                    self.cancel(token: token, cause: .abort)
                }
                entry.observation = observation
                entry.receipt?.observerAllocations += 1
            } catch AbortObservationError.alreadyAborted {
                cancelState(entry, cause: .abort)
                return
            } catch AbortObservationError.invalidSignal {
                throw EventListenerRegistrationError.invalidAbortSignal
            } catch AbortObservationError.unsupported {
                throw EventListenerRegistrationError.unsupportedAbortSignal
            } catch AbortObservationError.runtimeUnavailable {
                throw EventListenerRegistrationError.runtimeUnavailable
            }
        }
        guard try pendingMayProceed(entry, signal: options.signal, ticket: ticket) else { return }

        var arguments: [ConvertibleToJSValue] = [entry.name.value, callback]
        if let legacyUseCapture {
            arguments.append(legacyUseCapture)
        } else {
            // The target receives the original source; only the private
            // observation uses the dependent signal.
            arguments.append(options.jsValue)
        }
        if let wantsUntrusted { arguments.append(wantsUntrusted) }
        try nativeOperationHook?(.beforeTargetAdd)
        guard try pendingMayProceed(entry, signal: options.signal, ticket: ticket) else { return }
        entry.native = .uncertain
        try add.throws.callAsFunction(this: entry.receiver, arguments: arguments)
        entry.native = .attached
        try nativeOperationHook?(.afterTargetAdd)
        guard try pendingMayProceed(entry, signal: options.signal, ticket: ticket) else { return }

        if let observation = entry.observation {
            observation.setNativeOperationHook { [weak self] boundary in
                guard let self else { return }
                switch boundary {
                case .beforeObserverAdd: try self.nativeOperationHook?(.beforeObserverAdd)
                case .afterObserverAdd: try self.nativeOperationHook?(.afterObserverAdd)
                case .beforeObserverRemove: try self.nativeOperationHook?(.beforeObserverRemove)
                case .afterObserverRemove: try self.nativeOperationHook?(.afterObserverRemove)
                }
            }
            try observation.attach {
                entry.state == .pending && self.state == .open && self.canCommit(ticket)
            }
        }
        _ = try pendingMayProceed(entry, signal: options.signal, ticket: ticket)
    }
    #endif

    private func detach(_ entry: Entry) throws {
        guard entry.native == .uncertain || entry.native == .attached else { return }
        guard let callback = entry.closure else { throw EventListenerRegistrationError.registrationCancelled }
        entry.native = .uncertain
        entry.operationDepth += 1
        defer { entry.operationDepth -= 1 }
        try nativeOperationHook?(.beforeTargetRemove)
        try entry.remove.throws.callAsFunction(this: entry.receiver, entry.name.value, callback, EventListenerRemoveOptions(capture: entry.capture, mozSystemGroup: entry.group).jsValue)
        entry.native = .detached
        try nativeOperationHook?(.afterTargetRemove)
    }

    private func release(_ entry: Entry) {
        entry.handler = nil
        if let callback = entry.closure {
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            callback.release()
            entry.receipt?.manualTargetReleases += 1
            #endif
            entry.closure = nil
            entry.receipt?.targetReleases += 1
        }
        entry.state = .removed
    }

    private func cancelState(_ entry: Entry, cause: CancellationCause) {
        if cause == .explicit || entry.cancellationCause == nil || entry.cancellationCause == .onceConsumed {
            entry.cancellationCause = cause
        }
        entry.state = .cancelling
    }

    private func cleanup(_ entry: Entry, key: ObjectIdentifier) throws {
        guard entry.operationDepth == 0, !entry.cleanupActive else { throw EventListenerRegistrationError.registrationCancelled }
        entry.state = .cancelling
        entry.cleanupActive = true
        defer { entry.cleanupActive = false }
        // Reentrant ARC cannot dispatch or start a second cleanup. An admitted
        // invocation has its own local copy of the handler.
        entry.handler = nil
        var failures: [String] = []
        if entry.native == .uncertain || entry.native == .attached {
            do { try detach(entry) }
            catch { failures.append(JavaScriptError.snapshot(error, stage: "EventTarget detach").description) }
        }
        if let observation = entry.observation {
            do { try observation.attemptDetach() }
            catch { failures.append(JavaScriptError.snapshot(error, stage: "Abort observer detach").description) }
        }
        guard failures.isEmpty else { throw JavaScriptError(description: failures.joined(separator: "; "), message: nil, stack: nil) }
        if entry.observation?.releaseAfterProof() == true {
            entry.receipt?.observerReleases += 1
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            entry.receipt?.manualObserverReleases += 1
            #endif
        }
        entry.observation = nil
        release(entry)
        entries[key] = nil
    }

    private func poison(_ entry: Entry, key: ObjectIdentifier, cause: Error) -> Never {
        entry.state = .poisoned
        if state != .poisoned { stateBeforePoison = state }
        state = .poisoned
        entries[key] = entry
        preconditionFailure("Event listener ownership is uncertain; preserving callback: \(JavaScriptError.snapshot(cause, stage: "Event listener cleanup").description)")
    }

    package func remove(token: Token) { cancel(token: token, cause: .explicit) }

    /// Nonfatal package fixture seam over the production cleanup transition.
    package func attemptCleanupForTesting(_ registration: EventListenerRegistration) -> CleanupResult {
        withOperation { _ in
            // The inner frame owns the entry and all cleanup references.
            // Only a value-only hold is transferred back after successful cleanup.
            let (result, recoveredHold) = recoverFixtureEntry(registration)
            if let recoveredHold {
                finishLocalOperation()
                if let ticket = recoveredHold.sharedTicket { barrier?.leaveOperation(ticket) }
            }
            return result
        }
    }

    private func recoverFixtureEntry(_ registration: EventListenerRegistration) -> (CleanupResult, RetainedPoisonHold?) {
        let key = ObjectIdentifier(registration.tokenForTesting)
        guard let entry = entries[key] else { return (.complete, nil) }
        cancelState(entry, cause: .explicit)
        guard entry.operationDepth == 0, !entry.cleanupActive else { return (.deferred, nil) }
        do {
            try cleanup(entry, key: key)
            let recoveredHold = entry.retainedPoisonHold
            entry.retainedPoisonHold = nil
            if state == .poisoned, !entries.values.contains(where: { $0.retainedPoisonHold != nil }) {
                state = stateBeforePoison ?? .closed
                stateBeforePoison = nil
            }
            return (.complete, recoveredHold)
        } catch {
            retainFixturePoison(entry, key: key)
            return (.retained(JavaScriptError.snapshot(error, stage: "Event listener cleanup fixture").description), nil)
        }
    }

    private func retainFixturePoison(_ entry: Entry, key: ObjectIdentifier) {
        // Acquire the persistent hold while the current temporary operation
        // is still outstanding. A repeated failure reuses the same hold.
        if entry.retainedPoisonHold == nil {
            localOperationCount += 1
            entry.retainedPoisonHold = RetainedPoisonHold(sharedTicket: barrier?.enterOperation())
        }
        entry.state = .poisoned
        if state != .poisoned { stateBeforePoison = state }
        state = .poisoned
        entries[key] = entry
    }

    private func cancel(token: Token, cause: CancellationCause) {
        withOperation { _ in
            let key = ObjectIdentifier(token)
            guard let entry = entries[key], entry.state != .removed, entry.state != .poisoned else { return }
            cancelState(entry, cause: cause)
            if entry.operationDepth > 0 || entry.cleanupActive { return }
            do { try cleanup(entry, key: key) }
            catch { poison(entry, key: key, cause: error) }
        }
    }

    private func finishLocalOperation() {
        precondition(localOperationCount > 0, "Unbalanced local EventTarget operation")
        localOperationCount -= 1
        finishReusableShutdownIfDrained()
    }

    private func finishReusableShutdownIfDrained() {
        if state == .shuttingDown, entries.isEmpty, localOperationCount == 0 { state = .open }
    }

    package func removeMatching(owner: AnyObject, name: EventName, capture: Bool, group: Bool) {
        withOperation { _ in
            if entries.isEmpty, boundIdentity == nil { return }
            do { try bind(to: owner) }
            catch { preconditionFailure("EventTarget removal used an owner slot bound to another wrapper") }
            let matches = entries.values.filter { $0.name == name && $0.capture == capture && ($0.group ?? false) == group }.map(\.token)
            matches.forEach(remove(token:))
        }
    }

    public func shutdown() { drain(terminal: false) }

    public func close() { drain(terminal: true) }

    private func drain(terminal: Bool) {
        guard state != .poisoned else {
            preconditionFailure("Event listener owner is poisoned; its native callback resources remain retained")
        }
        guard state != .closed else { return }
        if state == .shuttingDown {
            if terminal { state = .closed }
            return
        }
        withOperation { _ in
            state = terminal ? .closed : .shuttingDown
            // Mark the entire slot before releasing any handler or invoking JS.
            for entry in entries.values { cancelState(entry, cause: .explicit) }
            let tokens = entries.values.map(\.token)
            tokens.forEach(remove(token:))
        }
    }

    deinit { close() }
}

/// Shared synchronous admission state for wrapper-owned listener/property slots.
package final class EventOwnerTeardownBarrier {
    package enum Participant: Hashable { case listeners, domProperties, storage, workerError, workerProperties }
    private let requiredParticipants: Set<Participant>
    private var requestedParticipants: Set<Participant> = []
    private var completedParticipants: Set<Participant> = []
    private var epochStorage: UInt64 = 0
    package var epoch: UInt64 { epochStorage }
    private(set) var isTerminal = false
    private var drainDepth = 0
    private var drainRequested = false
    private var operations: Set<UInt64> = []
    private var cancelledTickets: Set<UInt64> = []
    private var nextTicket: UInt64 = 0
    private var deferredCompletions: [@Sendable () -> Void] = []
    private var terminalAction: (() -> Void)?
    private var didRunTerminalAction = false

    package init(participants: Set<Participant> = []) { requiredParticipants = participants }
    package var isDraining: Bool { drainRequested || drainDepth > 0 }
    package var isNestedDrain: Bool { drainDepth > 0 }
    package func admit() -> Bool { !isTerminal && !isDraining }
    @discardableResult package func begin(terminal: Bool = false) -> Bool {
        // Decide leadership from the pre-call state. A first terminal request
        // still needs to lead a drain; only a previously closed, idle gate is a
        // nonleader.
        if drainRequested || drainDepth > 0 {
            isTerminal = isTerminal || terminal
            cancelledTickets.formUnion(operations)
            return false
        }
        guard !isTerminal else { return false }
        precondition(epochStorage < UInt64.max, "Event teardown epoch space exhausted")
        epochStorage += 1
        requestedParticipants.removeAll()
        completedParticipants.removeAll()
        isTerminal = terminal
        drainDepth = 1
        drainRequested = true
        cancelledTickets.formUnion(operations)
        return true
    }
    @discardableResult package func enterOperation() -> UInt64 {
        precondition(nextTicket < UInt64.max, "Event teardown ticket space exhausted")
        nextTicket += 1
        operations.insert(nextTicket)
        return nextTicket
    }
    package func leaveOperation(_ ticket: UInt64) {
        precondition(operations.remove(ticket) != nil, "Unknown or already completed teardown ticket")
        cancelledTickets.remove(ticket)
        runDeferredCompletionsIfReady()
    }
    package func canCommit(_ ticket: UInt64) -> Bool {
        !isTerminal && !isDraining && operations.contains(ticket) && !cancelledTickets.contains(ticket)
    }
    // Called only by the typed wrapper leader. Pending native work may outlive
    // the synchronous drain request; its existing operation tickets keep the
    // epoch held after the participant's request frame returns.
    package func drainParticipant(_ participant: Participant, _ body: () -> Void) {
        precondition(drainDepth == 1 && requiredParticipants.contains(participant), "Unexpected teardown participant")
        precondition(requestedParticipants.insert(participant).inserted, "Duplicate teardown participant")
        body()
        completedParticipants.insert(participant)
    }
    package func complete() {
        precondition(drainDepth == 1, "Only the active teardown epoch leader may complete")
        precondition(requestedParticipants == requiredParticipants && completedParticipants == requiredParticipants, "Teardown participants have not all drained")
        drainDepth = 0
        runDeferredCompletionsIfReady()
    }
    package func whenDrained(_ completion: @escaping @Sendable () -> Void) {
        if isDraining { deferredCompletions.append(completion) }
        else { completion() }
    }
    package func setTerminalAction(_ action: @escaping () -> Void) {
        precondition(isTerminal && terminalAction == nil && !didRunTerminalAction, "Terminal action already set or gate is reusable")
        terminalAction = action
        runDeferredCompletionsIfReady()
    }
    private func runDeferredCompletionsIfReady() {
        guard drainDepth == 0, operations.isEmpty, completedParticipants == requiredParticipants else { return }
        drainRequested = false
        if isTerminal, !didRunTerminalAction, let action = terminalAction {
            didRunTerminalAction = true
            terminalAction = nil
            action()
        }
        guard !deferredCompletions.isEmpty else { return }
        let callbacks = deferredCompletions
        deferredCompletions.removeAll()
        callbacks.forEach { $0() }
    }
}
