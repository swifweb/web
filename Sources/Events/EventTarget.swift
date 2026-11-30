//
//  EventTarget.swift
//  Events
//
//  Created by Mihael Isaev on 27.02.2021.
//

import WebFoundation

/// DOM interface implemented by objects that can receive events and may have listeners for them.
///
/// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/EventTarget)
public protocol EventTarget: JSValuable, Storageable {
    /// The wrapper's unique, stable listener slot. Keep a public `let` slot for the wrapper's
    /// lifetime, never share or replace it, and call shutdown/close and destroy it in the owning
    /// JavaScript realm. It is not Sendable and cannot be transferred to another realm.
    var eventListenerOwner: EventListenerOwner { get }
}

/// Specifies characteristics about the event listener.
public struct EventListenerAddOptions: ConvertibleToJSValue {
    public let capture: Bool
    public let once: Bool
    /// Compatibility projection: omitted passive is reported as `false`; use `passiveOverride`
    /// to distinguish omission from an explicit `false`.
    public var passive: Bool { passiveOverride ?? false }
    public let passiveOverride: Bool?
    public var signal: AbortSignal?
    public let mozSystemGroup: Bool?

    /// The legacy initializer continues to serialize the supplied `passive` value explicitly.
    public init(capture: Bool, once: Bool, passive: Bool, signal: AbortSignal? = nil, mozSystemGroup: Bool? = nil) {
        self.capture = capture
        self.once = once
        self.passiveOverride = passive
        self.signal = signal
        self.mozSystemGroup = mozSystemGroup
    }

    /// Creates listener options while preserving browser omission semantics for `passive`.
    public init(capture: Bool = false, once: Bool = false, passive: Bool? = nil, signal: AbortSignal? = nil, mozSystemGroup: Bool? = nil) {
        self.capture = capture
        self.once = once
        self.passiveOverride = passive
        self.signal = signal
        self.mozSystemGroup = mozSystemGroup
    }

    public var jsValue: JSValue {
        var result: [String: ConvertibleToJSValue] = ["capture": capture, "once": once]
        if let passiveOverride { result["passive"] = passiveOverride }
        if let signal { result["signal"] = signal.jsValue }
        if let mozSystemGroup { result["mozSystemGroup"] = mozSystemGroup }
        return result.jsValue
    }
}

/// Specifies characteristics about the event listener to remove.
public struct EventListenerRemoveOptions: ConvertibleToJSValue {
    public let capture: Bool
    public let mozSystemGroup: Bool?

    public init(capture: Bool, mozSystemGroup: Bool? = nil) {
        self.capture = capture
        self.mozSystemGroup = mozSystemGroup
    }

    public var jsValue: JSValue {
        var result: [String: ConvertibleToJSValue] = ["capture": capture]
        if let mozSystemGroup { result["mozSystemGroup"] = mozSystemGroup }
        return result.jsValue
    }
}

final class BaseEvent: AnyEvent {
    let jsEvent: JSValue
    let type: EventName

    required init(_ jsEvent: JSValue) {
        self.jsEvent = jsEvent
        self.type = .init(stringLiteral: jsEvent.isUndefined ? "" : (jsEvent.type.string ?? ""))
    }
}

extension EventTarget {
    @discardableResult
    public func addEventListener(_ name: EventName, options: EventListenerAddOptions, _ handler: @escaping (AnyEvent) -> Void) -> Self {
        #if arch(wasm32)
        do { try eventListenerOwner.add(owner: self, receiver: jsValue, name: name, options: options, wantsUntrusted: nil, handler: handler) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "EventTarget.addEventListener").description) }
        #endif
        return self
    }

    @discardableResult
    public func addEventListener(_ name: EventName, options: EventListenerAddOptions, _ handler: @escaping () -> Void) -> Self {
        addEventListener(name, options: options) { _ in handler() }
    }

    @discardableResult
    public func addEventListener(_ name: EventName, useCapture: Bool? = nil, wantsUntrusted: Bool? = nil, _ handler: @escaping (AnyEvent) -> Void) -> Self {
        #if arch(wasm32)
        let options = EventListenerAddOptions(capture: useCapture ?? false, once: false, passive: nil)
        do { try eventListenerOwner.add(owner: self, receiver: jsValue, name: name, options: options, wantsUntrusted: wantsUntrusted, legacyUseCapture: useCapture ?? false, handler: handler) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "EventTarget.addEventListener").description) }
        #endif
        return self
    }

    @discardableResult
    public func addEventListener(_ name: EventName, useCapture: Bool? = nil, wantsUntrusted: Bool? = nil, _ handler: @escaping () -> Void) -> Self {
        addEventListener(name, useCapture: useCapture, wantsUntrusted: wantsUntrusted) { _ in handler() }
    }

    /// Registers an independently removable listener and reports capability/target failures.
    public func listen(_ name: EventName, options: EventListenerAddOptions = .init(), _ handler: @escaping (AnyEvent) -> Void) throws -> EventListenerRegistration {
        #if arch(wasm32)
        try eventListenerOwner.add(owner: self, receiver: jsValue, name: name, options: options, wantsUntrusted: nil, handler: handler)
        #else
        throw EventListenerRegistrationError.runtimeUnavailable
        #endif
    }

    /// Registers an independently removable listener and reports capability/target failures.
    public func listen(_ name: EventName, options: EventListenerAddOptions = .init(), _ handler: @escaping () -> Void) throws -> EventListenerRegistration {
        try listen(name, options: options) { _ in handler() }
    }

    @discardableResult
    public func removeEventListener(_ name: EventName, options: EventListenerRemoveOptions) -> Self {
        #if arch(wasm32)
        eventListenerOwner.removeMatching(owner: self, name: name, capture: options.capture, group: options.mozSystemGroup ?? false)
        #endif
        return self
    }

    @discardableResult
    public func removeEventListener(_ name: EventName, useCapture: Bool? = nil) -> Self {
        #if arch(wasm32)
        eventListenerOwner.removeMatching(owner: self, name: name, capture: useCapture ?? false, group: false)
        #endif
        return self
    }
}
