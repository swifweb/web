//
//  AbortSignal.swift
//  WebFoundation
//
//  Created by Mihael Isaev on 19.03.2021.
//

import JavaScriptKit

/// A signal object that communicates cancellation to Web APIs.
public class AbortSignal {
    public let jsValue: JSValue
    private var abortClosures: [() -> Void] = []
    private var observation: AbortObservation?
    private var observationAttachInProgress = false
    private var abortObservedDuringAttach = false

    /// Raw wrapping is side-effect-free. Each independently created wrapper owns its observer.
    public init(_ jsValue: JSValue) { self.jsValue = jsValue }

    public static var supportsAny: Bool {
        #if arch(wasm32)
        guard let constructor = JSObject.global["AbortSignal"].function else { return false }
        return constructor["any"].function != nil
        #else
        return false
        #endif
    }

    public var aborted: Bool {
        #if arch(wasm32)
        do { return try checkedAborted() }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortSignal.aborted read").description) }
        #else
        return false
        #endif
    }

    package func checkedAborted() throws -> Bool {
        #if arch(wasm32)
        return try AbortObservation.checkedAborted(jsValue)
        #else
        return false
        #endif
    }

    /// The native abort reason; undefined before abort or where the browser lacks the getter.
    public var reason: JSValue {
        #if arch(wasm32)
        do {
            _ = try checkedAborted()
        } catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortSignal.reason brand check").description) }
        guard let constructor = JSObject.global["AbortSignal"].function,
              let prototype = constructor["prototype"].object,
              let objectConstructor = JSObject.global["Object"].function,
              let descriptor = objectConstructor["getOwnPropertyDescriptor"].function,
              let getter = descriptor.callAsFunction(prototype, "reason").object?["get"].function else { return .undefined }
        guard let signal = jsValue.object else { preconditionFailure("Invalid AbortSignal receiver") }
        do { return try getter.throws.callAsFunction(this: signal) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortSignal.reason read").description) }
        #else
        return .undefined
        #endif
    }

    /// Invoked after an actual abort. Synthetic `abort` events do not trigger this lifecycle hook.
    @discardableResult
    public func onAbort(_ closure: @escaping () -> Void) -> Self {
        #if arch(wasm32)
        guard !aborted else { return self }
        guard Self.supportsAny else { preconditionFailure("AbortSignal.onAbort requires native AbortSignal.any") }
        abortClosures.append(closure)
        if observation == nil, !observationAttachInProgress {
            observationAttachInProgress = true
            do {
                let prepared = try AbortObservation(source: jsValue) { [weak self] in self?.finishAbort() }
                observation = prepared
                try prepared.attach()
                observationAttachInProgress = false
                if abortObservedDuringAttach {
                    finishAbort()
                } else if try prepared.checkedDependentAborted() {
                    finishAbort()
                }
            } catch AbortObservationError.alreadyAborted {
                observationAttachInProgress = false
                finishAbort()
            } catch {
                // Preserve the original failure before touching native cleanup.
                let original = JavaScriptError.snapshot(error, stage: "AbortSignal observation")
                let current = observation
                // Suppress notification while rollback is active.
                observationAttachInProgress = true
                do {
                    try current?.attemptDetach()
                } catch {
                    let rollback = JavaScriptError.snapshot(error, stage: "AbortSignal observation rollback")
                    preconditionFailure("\(original.description); \(rollback.description); observer retained")
                }
                current?.releaseAfterProof()
                observation = nil
                abortClosures.removeAll()
                abortObservedDuringAttach = false
                observationAttachInProgress = false
                preconditionFailure(original.description)
            }
        }
        #endif
        return self
    }

    private func finishAbort() {
        guard !abortClosures.isEmpty else { return }
        guard !observationAttachInProgress else {
            abortObservedDuringAttach = true
            return
        }
        let current = abortClosures
        abortClosures.removeAll()
        let currentObservation = observation
        observation = nil
        abortObservedDuringAttach = false
        currentObservation?.shutdown()
        current.forEach { $0() }
    }

    deinit {
        observation?.shutdown()
        abortClosures.removeAll()
    }
}
