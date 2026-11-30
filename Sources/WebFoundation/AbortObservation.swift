import JavaScriptKit

/// Owns the private dependent-signal callback used to observe a real abort.
package final class AbortObservation {
    package enum NativeOperationBoundary {
        case beforeObserverAdd, afterObserverAdd, beforeObserverRemove, afterObserverRemove
    }

    private enum NativeSlot: Equatable { case absent, uncertain, attached, detached }

    private final class FireState {
        let receiver: JSObject
        let getter: JSFunction
        let onAbort: () -> Void
        var didFire = false
        var mayDeliver = false
        var didDeliver = false

        init(receiver: JSObject, getter: JSFunction, onAbort: @escaping () -> Void) {
            self.receiver = receiver
            self.getter = getter
            self.onAbort = onAbort
        }

        func noteNativeAbort() {
            guard !didFire else { return }
            do {
                guard try getter.throws.callAsFunction(this: receiver).boolean == true else { return }
            } catch {
                preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortSignal.aborted observer read").description)
            }
            recordActualAbort()
        }

        func recordActualAbort() {
            guard !didFire else { return }
            didFire = true
            deliverIfReady()
        }

        func publish() {
            mayDeliver = true
            deliverIfReady()
        }

        private func deliverIfReady() {
            guard didFire, mayDeliver, !didDeliver else { return }
            didDeliver = true
            onAbort()
        }
    }

    private let receiver: JSObject
    private let add: JSFunction
    private let remove: JSFunction
    private let state: FireState
    private var callback: JSClosure?
    private let source: JSValue
    package let dependent: JSValue
    private var slot: NativeSlot = .absent
    private var cleanupActive = false
    private var released = false
    private var operationDepth = 0
    private var hook: ((NativeOperationBoundary) throws -> Void)?

    /// Prepare validates and allocates only. The caller publishes this instance before attach().
    package init(source: JSValue, onAbort: @escaping () -> Void) throws {
        #if arch(wasm32)
        guard let abortConstructor = JSObject.global["AbortSignal"].function,
              let abortPrototype = abortConstructor["prototype"].object,
              let objectConstructor = JSObject.global["Object"].function,
              let descriptor = objectConstructor["getOwnPropertyDescriptor"].function,
              let abortedDescriptor = descriptor.callAsFunction(abortPrototype, "aborted").object,
              let abortedGetter = abortedDescriptor["get"].function,
              let targetConstructor = JSObject.global["EventTarget"].function,
              let targetPrototype = targetConstructor["prototype"].object,
              let add = targetPrototype["addEventListener"].function,
              let remove = targetPrototype["removeEventListener"].function else {
            throw AbortObservationError.unsupported
        }
        let sourceAborted = try Self.readAborted(source, getter: abortedGetter)
        guard !sourceAborted else { throw AbortObservationError.alreadyAborted }
        guard let any = abortConstructor["any"].function else { throw AbortObservationError.unsupported }
        let childValue: JSValue
        // AbortSignal.any receives one iterable argument. JSThrowingFunction's
        // `arguments` array is the positional argument list, so wrap source in a
        // JavaScript Array before passing it as the single argument.
        do { childValue = try any.throws.callAsFunction(this: abortConstructor, [source].jsValue) }
        catch { throw JavaScriptError.snapshot(error, stage: "AbortSignal.any construction") }
        guard let child = childValue.object else { throw AbortObservationError.invalidSignal }
        guard try Self.readAborted(childValue, getter: abortedGetter) == false else {
            throw AbortObservationError.alreadyAborted
        }

        let fireState = FireState(receiver: child, getter: abortedGetter, onAbort: onAbort)
        self.receiver = child
        self.add = add
        self.remove = remove
        self.state = fireState
        self.source = source
        self.dependent = childValue
        self.callback = JSClosure { [weak fireState] _ in
            fireState?.noteNativeAbort()
            return .undefined
        }
        #else
        throw AbortObservationError.runtimeUnavailable
        #endif
    }

    package func setNativeOperationHook(_ hook: ((NativeOperationBoundary) throws -> Void)?) {
        self.hook = hook
    }

    package func checkedDependentAborted() throws -> Bool {
        try Self.readAborted(dependent, getter: state.getter)
    }

    /// Attach only after the owning transaction has published this observer.
    /// The owner remains responsible for draining after this function returns.
    package func attach(shouldAttach: () -> Bool = { true }) throws {
        guard slot == .absent, operationDepth == 0, !cleanupActive, !released, let callback else {
            throw AbortObservationError.operationInProgress
        }
        operationDepth += 1
        do {
            try hook?(.beforeObserverAdd)
            // A source abort can complete while the operation seam is reentrant.
            // Only a genuinely aborted dependent constitutes an observation.
            _ = try Self.readAborted(source, getter: state.getter)
            if try checkedDependentAborted() {
                state.recordActualAbort()
            } else if shouldAttach() {
                slot = .uncertain
                try add.throws.callAsFunction(this: receiver, "abort", callback)
                slot = .attached
                try hook?(.afterObserverAdd)
                _ = try Self.readAborted(source, getter: state.getter)
                if try checkedDependentAborted() { state.recordActualAbort() }
            }
        } catch {
            let original = JavaScriptError.snapshot(error, stage: "Abort dependent listener installation")
            operationDepth -= 1
            throw original
        }
        operationDepth -= 1
        // All fallible native attachment work has returned. The containing
        // transaction still holds its own operation reservation.
        state.publish()
    }

    /// Establishes native detachment without releasing the callback.
    package func attemptDetach() throws {
        guard operationDepth == 0 else { throw AbortObservationError.operationInProgress }
        guard !cleanupActive else { throw AbortObservationError.operationInProgress }
        guard slot == .uncertain || slot == .attached else { return }
        guard let callback else { throw AbortObservationError.operationInProgress }
        cleanupActive = true
        defer { cleanupActive = false }
        slot = .uncertain
        operationDepth += 1
        defer { operationDepth -= 1 }
        do {
            try hook?(.beforeObserverRemove)
            try remove.throws.callAsFunction(this: receiver, "abort", callback)
            slot = .detached
            try hook?(.afterObserverRemove)
        } catch {
            throw JavaScriptError.snapshot(error, stage: "Abort dependent listener removal")
        }
    }

    /// Release is a separate step so a containing transaction can prove both native slots safe.
    @discardableResult package func releaseAfterProof() -> Bool {
        guard !released else { return false }
        precondition(operationDepth == 0 && !cleanupActive && (slot == .absent || slot == .detached), "Abort observer callback released before detach proof")
        released = true
        let allocated = callback != nil
        #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
        callback?.release()
        #endif
        callback = nil
        hook = nil
        return allocated
    }

    package func attemptShutdown() throws {
        try attemptDetach()
        releaseAfterProof()
    }

    package func shutdown() {
        do { try attemptShutdown() }
        catch { preconditionFailure("Abort observer detach failed; callback retained: \(JavaScriptError.snapshot(error, stage: "Abort observer detach").description)") }
    }

    package static func checkedAborted(_ signal: JSValue) throws -> Bool {
        #if arch(wasm32)
        guard let constructor = JSObject.global["AbortSignal"].function,
              let prototype = constructor["prototype"].object,
              let objectConstructor = JSObject.global["Object"].function,
              let descriptor = objectConstructor["getOwnPropertyDescriptor"].function,
              let getter = descriptor.callAsFunction(prototype, "aborted").object?["get"].function else {
            throw AbortObservationError.runtimeUnavailable
        }
        return try readAborted(signal, getter: getter)
        #else
        throw AbortObservationError.runtimeUnavailable
        #endif
    }

    private static func readAborted(_ signal: JSValue, getter: JSFunction) throws -> Bool {
        guard let receiver = signal.object else { throw AbortObservationError.invalidSignal }
        do {
            let result = try getter.throws.callAsFunction(this: receiver)
            guard let aborted = result.boolean else { throw AbortObservationError.invalidSignal }
            return aborted
        } catch let error as AbortObservationError { throw error }
        catch { throw JavaScriptError.snapshot(error, stage: "AbortSignal.aborted read") }
    }

    deinit { shutdown() }
}

package enum AbortObservationError: BridgeContractDiagnostic {
    case runtimeUnavailable
    case invalidSignal
    case unsupported
    case alreadyAborted
    case operationInProgress

    package var description: String {
        switch self {
        case .runtimeUnavailable: "JavaScript runtime or native AbortSignal intrinsics are unavailable"
        case .invalidSignal: "The receiver is not a genuine AbortSignal"
        case .unsupported: "Native AbortSignal.any is required for deterministic abort observation"
        case .alreadyAborted: "The source or dependent AbortSignal is already aborted"
        case .operationInProgress: "An AbortSignal observation operation is already in progress"
        }
    }
}
