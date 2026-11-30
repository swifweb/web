//
//  AbortController.swift
//  WebFoundation
//
//  Created by Mihael Isaev on 19.03.2021.
//

import JavaScriptKit

/// Represents a controller object that allows you to abort one or more Web requests as and when desired.
public class AbortController {
    let jsValue: JSValue
    private var cachedSignal: AbortSignal?

    public init(_ jsValue: JSValue) { self.jsValue = jsValue }

    public init() {
        #if arch(wasm32)
        guard let constructor = JSObject.global["AbortController"].function else {
            preconditionFailure("AbortController constructor is unavailable")
        }
        do { jsValue = .object(try constructor.throws.new()) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortController construction").description) }
        #else
        jsValue = .undefined
        #endif
    }

    /// Returns the same wrapper for this controller's native signal on every read.
    public var signal: AbortSignal {
        if let cachedSignal { return cachedSignal }
        let value: JSValue
        #if arch(wasm32)
        do {
            guard let constructor = JSObject.global["AbortController"].function,
                  let prototype = constructor["prototype"].object,
                  let objectConstructor = JSObject.global["Object"].function,
                  let descriptor = objectConstructor["getOwnPropertyDescriptor"].function,
                  let getter = descriptor.callAsFunction(prototype, "signal").object?["get"].function,
                  let controller = jsValue.object else {
                preconditionFailure("AbortController.signal is unavailable")
            }
            value = try getter.throws.callAsFunction(this: controller)
            guard value.object != nil else { preconditionFailure("AbortController has no native signal") }
        } catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortController.signal read").description) }
        #else
        value = .undefined
        #endif
        let signal = AbortSignal(value)
        cachedSignal = signal
        return signal
    }

    /// Aborts requests associated with this controller using the browser's default reason.
    public func abort() {
        #if arch(wasm32)
        guard let constructor = JSObject.global["AbortController"].function,
              let prototype = constructor["prototype"].object,
              let abort = prototype["abort"].function else { preconditionFailure("AbortController.abort is unavailable") }
        guard let controller = jsValue.object else { preconditionFailure("Invalid AbortController receiver") }
        do { try abort.throws.callAsFunction(this: controller) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortController.abort").description) }
        #endif
    }

    /// Aborts requests with the supplied JavaScript reason, preserving undefined and null.
    public func abort(reason: JSValue) {
        #if arch(wasm32)
        guard let constructor = JSObject.global["AbortController"].function,
              let prototype = constructor["prototype"].object,
              let abort = prototype["abort"].function else { preconditionFailure("AbortController.abort is unavailable") }
        guard let controller = jsValue.object else { preconditionFailure("Invalid AbortController receiver") }
        do { try abort.throws.callAsFunction(this: controller, reason) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "AbortController.abort(reason:)").description) }
        #endif
    }
}
