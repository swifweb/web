//
//  XMLHttpRequestEventTarget.swift
//  XMLHttpRequest
//
//  Created by Mihael Isaev on 20.03.2021.
//

import WebFoundation
import Events

/// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/XMLHttpRequestEventTarget)
public protocol XMLHttpRequestEventTarget: EventTarget {
    /// Contains the function to call when a request is aborted and the abort event is received by this object.
    func onAbort(_ closure: @escaping () -> Void) -> Self
    
    /// Contains the function to call when a request is aborted and the abort event is received by this object.
    func onAbort(_ closure: @escaping (JSValue) -> Void) -> Self

    /// Contains the function to call when a request encounters an error and the error event is received by this object.
    func onError(_ closure: @escaping () -> Void) -> Self
    
    /// Contains the function to call when a request encounters an error and the error event is received by this object.
    func onError(_ closure: @escaping (JSValue) -> Void) -> Self

    /// Contains the function to call when an HTTP request returns after successfully fetching content and the load event is received by this object.
    func onLoad(_ closure: @escaping () -> Void) -> Self
    
    /// Contains the function to call when an HTTP request returns after successfully fetching content and the load event is received by this object.
    func onLoad(_ closure: @escaping (ProgressEvent) -> Void) -> Self

    /// Contains the function that gets called when the HTTP request first begins loading data and the loadstart event is received by this object.
    func onLoadStart(_ closure: @escaping () -> Void) -> Self
    
    /// Contains the function that gets called when the HTTP request first begins loading data and the loadstart event is received by this object.
    func onLoadStart(_ closure: @escaping (ProgressEvent) -> Void) -> Self

    /// Contains the function that is called periodically with information about the progress of the request and the progress event is received by this object.
    ///
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/XMLHttpRequestEventTarget/onprogress)
    func onProgress(_ closure: @escaping (ProgressEvent) -> Void) -> Self

    /// Contains the function that is called if the event times out and the timeout event is received by this object.
    /// This only happens if a timeout has been previously established by setting the value of the XMLHttpRequest object's timeout attribute.
    func onTimeout(_ closure: @escaping () -> Void) -> Self
    
    /// Contains the function that is called if the event times out and the timeout event is received by this object.
    /// This only happens if a timeout has been previously established by setting the value of the XMLHttpRequest object's timeout attribute.
    func onTimeout(_ closure: @escaping (JSValue) -> Void) -> Self

    /// Contains the function that is called when the load is completed, even if the request failed, and the loadend event is received by this object.
    func onLoadEnd(_ closure: @escaping () -> Void) -> Self
    
    /// Contains the function that is called when the load is completed, even if the request failed, and the loadend event is received by this object.
    func onLoadEnd(_ closure: @escaping (JSValue) -> Void) -> Self
}

extension XMLHttpRequestEventTarget {
    private func registerXHR(_ name: String, _ handler: @escaping (JSValue) -> Void) -> Self {
        if let request = self as? XMLHttpRequest {
            request.registerSpecialized(name) { event in handler(event.jsEvent) }
        } else {
            addEventListener(EventName(stringLiteral: name), options: .init()) { event in handler(event.jsEvent) }
        }
        return self
    }

    @discardableResult public func onAbort(_ closure: @escaping () -> Void) -> Self { registerXHR("abort") { _ in closure() } }
    @discardableResult public func onAbort(_ closure: @escaping (JSValue) -> Void) -> Self { registerXHR("abort", closure) }
    @discardableResult public func onError(_ closure: @escaping () -> Void) -> Self { registerXHR("error") { _ in closure() } }
    @discardableResult public func onError(_ closure: @escaping (JSValue) -> Void) -> Self { registerXHR("error", closure) }
    @discardableResult public func onLoad(_ closure: @escaping () -> Void) -> Self { registerXHR("load") { _ in closure() } }
    @discardableResult public func onLoad(_ closure: @escaping (ProgressEvent) -> Void) -> Self { registerXHR("load") { closure(.init($0)) } }
    @discardableResult public func onLoadStart(_ closure: @escaping () -> Void) -> Self { registerXHR("loadstart") { _ in closure() } }
    @discardableResult public func onLoadStart(_ closure: @escaping (ProgressEvent) -> Void) -> Self { registerXHR("loadstart") { closure(.init($0)) } }
    @discardableResult public func onProgress(_ closure: @escaping (ProgressEvent) -> Void) -> Self { registerXHR("progress") { closure(.init($0)) } }
    @discardableResult public func onTimeout(_ closure: @escaping () -> Void) -> Self { registerXHR("timeout") { _ in closure() } }
    @discardableResult public func onTimeout(_ closure: @escaping (JSValue) -> Void) -> Self { registerXHR("timeout", closure) }
    @discardableResult public func onLoadEnd(_ closure: @escaping () -> Void) -> Self { registerXHR("loadend") { _ in closure() } }
    @discardableResult public func onLoadEnd(_ closure: @escaping (JSValue) -> Void) -> Self { registerXHR("loadend", closure) }
}
