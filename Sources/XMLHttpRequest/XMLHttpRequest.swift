//
//  XMLHttpRequest.swift
//  XMLHttpRequest
//
//  Created by Mihael Isaev on 20.03.2021.
//

import WebFoundation
#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Events

public final class XMLHttpRequest: XMLHttpRequestEventTarget {
	private enum Role { case request, requestObservingUpload, uploadTarget }
	private let role: Role
	private var rawValue: JSValue
	public var jsValue: JSValue {
		get { rawValue }
		set {
			let oldRaw = rawValue
			let oldCache = uploadCache
			#if arch(wasm32)
			let same = Self.sameIdentity(rawValue, newValue)
			rawValue = newValue
			if !same { uploadCache = nil }
			#else
			let oldPlaceholder = nativeUploadPlaceholder
			rawValue = newValue
			uploadCache = nil
			nativeUploadPlaceholder = nil
			#endif
			withExtendedLifetime((oldRaw, oldCache)) {}
			#if !arch(wasm32)
			withExtendedLifetime(oldPlaceholder) {}
			#endif
		}
	}
	public let eventListenerOwner = EventListenerOwner()
	private var uploadCache: (request: JSValue, target: JSValue, wrapper: XMLHttpRequest)?
	private var nativeUploadPlaceholder: XMLHttpRequest?
	
    public lazy var storage: Storage = .init()
    
    /// The constructor initializes an `XMLHttpRequest`.
    ///
    /// It must be called before any other method calls.
	///
	/// Set `uploading`to `true` in order to have correct `progress` events.
	public init (uploading: Bool = false) {
		#if arch(wasm32)
		if let constructor = JSObject.global["XMLHttpRequest"].function {
			rawValue = .object(constructor.new())
		} else {
			rawValue = .undefined
		}
		#else
		rawValue = .undefined
		#endif
		role = uploading ? .requestObservingUpload : .request
    }
	
	init (_ value: JSValue, uploading: Bool = false) {
		rawValue = value
		role = uploading ? .uploadTarget : .request
	}

    deinit { eventListenerOwner.close() }
    
    public var readyState: ReadyState {
        #if !arch(wasm32)
        return .unknown
        #else
        if case .uploadTarget = role { return .unknown }
        guard let value = Self.readNativeReadyState(jsValue) else { return .unknown }
        guard value.isFinite, value.rounded(.towardZero) == value, value >= 0, value <= 4 else { return .unknown }
        return ReadyState(rawValue: Int(value)) ?? .unknown
        #endif
    }
    
    /// An EventHandler that is called whenever the readyState attribute changes.
    @discardableResult
    public func onReadyStateChange(_ closure: @escaping (ReadyState) -> Void) -> Self {
		#if arch(wasm32)
        let isUploadTarget: Bool
        if case .uploadTarget = role { isUploadTarget = true } else { isUploadTarget = false }
		registerReadyStateChange { [isUploadTarget] receiver, _ in
			if isUploadTarget { closure(.unknown); return }
			guard let value = Self.readNativeReadyState(receiver) else { closure(.unknown); return }
			guard value.isFinite, value.rounded(.towardZero) == value, value >= 0, value <= 4 else { closure(.unknown); return }
			closure(ReadyState(rawValue: Int(value)) ?? .unknown)
		}
		#endif
        return self
    }
    
    /// Is an enumerated value that defines the response type.
    public var responseType: ResponseType {
        get { ResponseType(rawValue: jsValue.responseType.string ?? "") ?? .default }
        set { jsValue.responseType = newValue.rawValue.jsValue }
    }
    
    /// Contains the response entity body.
    public var response: Response {
        switch responseType {
        case .arrayBuffer: return .arrayBuffer(.init(jsValue.response))
        case .blob: return .blob(.init(jsValue.response))
        case .default, .text: return .text(jsValue.response.string ?? "")
        case .document: return .document(jsValue.response)
        case .json: return .json(jsValue.response)
        }
    }
    
    /// Contains the response to the request as text, or null if the request was unsuccessful or has not yet been sent.
    public var responseText: String? {
        jsValue.responseText.string
    }
    
    /// The serialized URL of the response or the empty string if the URL is null.
    public var responseURL: String? {
        jsValue.responseURL.string
    }
    
    /// Returns a `Document` containing the response to the request,
    /// or null if the request was unsuccessful, has not yet been sent, or cannot be parsed as XML or HTML.
    ///
    /// Not available in workers.
    public var responseXML: JSValue? {
        let xml = jsValue.responseXML.jsValue
        guard !xml.isNull else { return nil }
        return xml
    }
    
    /// The status of the response of the request.
    public var status: Int {
        Int(jsValue.status.number ?? -1)
    }
    
    /// Returns a String containing the response string returned by the HTTP server.
    /// Unlike `status`, this includes the entire text of the response message ("200 OK", for example).
    public var statusText: String {
        jsValue.statusText.string ?? ""
    }
    
    /// Representing the number of milliseconds a request can take before automatically being terminated.
    public var timeout: TimeInterval {
        jsValue.timeout.number ?? 0
    }
    
    /// Set request timeout
    /// - Parameter time: Time interval in seconds
    public func setTimeout(_ time: TimeInterval) -> Self {
        jsValue.timeout = (time / 1_000).jsValue
        return self
    }
	
	/// Representing the upload process.
	///
	/// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/XMLHttpRequest/upload)
	public var upload: XMLHttpRequest {
		switch role {
		case .requestObservingUpload, .uploadTarget: return self
		case .request:
			#if arch(wasm32)
			let request = rawValue
			let target = Self.readNativeUpload(request)
			guard target.object != nil else { preconditionFailure("XMLHttpRequest.upload did not return an object") }
			if let cache = uploadCache, Self.sameIdentity(cache.request, request), Self.sameIdentity(cache.target, target), Self.sameIdentity(cache.wrapper.rawValue, target) {
				return cache.wrapper
			}
			let child = XMLHttpRequest(target, uploading: true)
			let oldCache = uploadCache
			uploadCache = (request, target, child)
			withExtendedLifetime(oldCache) {}
			return child
			#else
			if let nativeUploadPlaceholder { return nativeUploadPlaceholder }
			let child = XMLHttpRequest(.undefined, uploading: true)
			nativeUploadPlaceholder = child
			return child
			#endif
		}
	}

	private static func readNativeUpload(_ request: JSValue) -> JSValue {
		guard let constructor = JSObject.global["XMLHttpRequest"].function,
			  let prototype = constructor["prototype"].object,
			  let objectConstructor = JSObject.global["Object"].function,
			  let descriptor = objectConstructor["getOwnPropertyDescriptor"].function,
			  let getter = descriptor.callAsFunction(prototype, "upload").object?["get"].function,
		let receiver = request.object else {
			preconditionFailure("XMLHttpRequest.upload getter is unavailable")
		}
		do { return try getter.throws.callAsFunction(this: receiver) }
		catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "XMLHttpRequest.upload read").description) }
	}

	private static func readNativeReadyState(_ request: JSValue) -> Double? {
		guard let receiver = request.object,
			  let constructor = JSObject.global["XMLHttpRequest"].function,
			  let prototype = constructor["prototype"].object,
			  let brandCheck = prototype["getAllResponseHeaders"].function else {
			preconditionFailure("XMLHttpRequest brand check is unavailable")
		}
		do { _ = try brandCheck.throws.callAsFunction(this: receiver) }
		catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "XMLHttpRequest brand check").description) }
		guard let objectConstructor = JSObject.global["Object"].function,
			  let descriptor = objectConstructor["getOwnPropertyDescriptor"].function,
			  let getter = descriptor.callAsFunction(prototype, "readyState").object?["get"].function else { return nil }
		do { return try getter.throws.callAsFunction(this: receiver).number }
		catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "XMLHttpRequest.readyState read").description) }
	}

	private static func sameIdentity(_ lhs: JSValue, _ rhs: JSValue) -> Bool {
		#if arch(wasm32)
			guard let constructor = JSObject.global["Object"].function,
				  let isFunction = constructor["is"].function else { preconditionFailure("Object.is is unavailable") }
			return isFunction.callAsFunction(lhs, rhs).boolean == true
		#else
			return lhs == rhs
		#endif
	}

	func registerSpecialized(_ name: String, handler: @escaping (AnyEvent) -> Void) {
		#if arch(wasm32)
		do {
			try eventListenerOwner.withAdmission(owner: self) {
				let original = rawValue
				let receiver: JSValue
				switch role {
				case .request:
					_ = Self.readNativeReadyState(original)
					receiver = original
				case .requestObservingUpload:
					receiver = Self.readNativeUpload(original)
				case .uploadTarget:
					Self.validateUploadTarget(original)
					receiver = original
				}
				_ = try eventListenerOwner.add(owner: self, receiver: receiver, name: EventName(stringLiteral: name), options: .init(), wantsUntrusted: nil, handler: handler)
			}
		} catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "XMLHttpRequest listener registration").description) }
		#endif
	}

	/// Captures the actual request receiver and installs the readystatechange listener
	/// within the same admission transaction. The handler never consults mutable `self`.
	private func registerReadyStateChange(handler: @escaping (JSValue, AnyEvent) -> Void) {
		#if arch(wasm32)
		do {
			try eventListenerOwner.withAdmission(owner: self) {
				let requestReceiver = rawValue
				let eventReceiver: JSValue
				switch role {
				case .request:
					_ = Self.readNativeReadyState(requestReceiver)
					eventReceiver = requestReceiver
				case .requestObservingUpload:
					_ = Self.readNativeReadyState(requestReceiver)
					eventReceiver = requestReceiver
				case .uploadTarget:
					Self.validateUploadTarget(requestReceiver)
					eventReceiver = requestReceiver
				}
				let callback: (AnyEvent) -> Void = { [requestReceiver] event in
					handler(requestReceiver, event)
				}
				_ = try eventListenerOwner.add(owner: self, receiver: eventReceiver, name: .readyStateChange, options: .init(), wantsUntrusted: nil, handler: callback)
			}
		} catch {
			preconditionFailure(JavaScriptError.snapshot(error, stage: "XMLHttpRequest readystatechange registration").description)
		}
		#endif
	}

	private static func validateUploadTarget(_ value: JSValue) {
		guard let target = value.object,
			  let constructor = JSObject.global["XMLHttpRequestUpload"].function,
			  let prototype = constructor["prototype"].object,
			  let objectConstructor = JSObject.global["Object"].function,
			  let objectPrototype = objectConstructor["prototype"].object,
			  let isPrototypeOf = objectPrototype["isPrototypeOf"].function,
			  isPrototypeOf.callAsFunction(this: prototype, target).boolean == true,
			  let eventTarget = JSObject.global["EventTarget"].function,
			  let eventPrototype = eventTarget["prototype"].object,
			  let remove = eventPrototype["removeEventListener"].function else {
			preconditionFailure("Invalid XMLHttpRequestUpload receiver")
		}
		do { try remove.throws.callAsFunction(this: target, "__swifweb_upload_brand_check__", JSValue.null, false) }
		catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "XMLHttpRequestUpload brand check").description) }
	}
    
    /// Indicates whether or not cross-site `Access-Control` requests should be made using credentials such as cookies or authorization headers.
    public var withCredentials: Bool {
        jsValue.withCredentials.boolean ?? false
    }
    
    /// Aborts the request if it has already been sent.
    public func abort() {
        jsValue.abort.function?.callAsFunction(optionalThis: jsValue.object)
    }
    
    /// Returns all the response headers, separated by CRLF, as a string, or null if no response has been received.
    public func getAllResponseHeaders() -> String {
        jsValue.getAllResponseHeaders.function?.callAsFunction(optionalThis: jsValue.object)?.string ?? ""
    }
    
    /// Returns the string containing the text of the specified header,
    /// or null if either the response has not yet been received or the header doesn't exist in the response.
    public func getResponseHeader(_ headerName: String) -> String? {
        jsValue.getResponseHeader.function?.callAsFunction(optionalThis: jsValue.object, headerName)?.string
    }
    
    /// Initializes a request.
    /// - Parameters:
    ///   - method: The HTTP request method to use, such as "GET", "POST", "PUT", "DELETE", etc.
    ///   - url: Кepresenting the URL to send the request to.
    ///   - user: The optional user name to use for authentication purposes; by default, this is the `null` value.
    ///   - password: The optional password to use for authentication purposes; by default, this is the `null` value.
    @discardableResult
    public func open(method: String, url: URLValue, user: String? = nil, password: String? = nil) -> Self {
        jsValue.open.function?.callAsFunction(optionalThis: jsValue.object, method, url.urlValue, true, user, password)
        return self
    }
    
    /// Overrides the MIME type returned by the server.
    @discardableResult
    public func overrideMimeType(_ mimeType: String) -> Self {
        jsValue.overrideMimeType.function?.callAsFunction(optionalThis: jsValue.object, mimeType)
        return self
    }
    
    /// Sends the request.
    @discardableResult
    public func send(_ body: Blob) -> Self {
        jsValue.send.function?.callAsFunction(optionalThis: jsValue.object, body.jsValue)
        return self
    }
    
    /// Sends the request.
    @discardableResult
    public func send(_ body: BufferSource) -> Self {
        jsValue.send.function?.callAsFunction(optionalThis: jsValue.object, body.jsValue)
        return self
    }
    
    /// Sends the request.
    @discardableResult
    public func send(_ body: FormData) -> Self {
        jsValue.send.function?.callAsFunction(optionalThis: jsValue.object, body.jsValue)
        return self
    }
    
    /// Sends the request.
    @discardableResult
    public func send(_ body: String? = nil) -> Self {
        jsValue.send.function?.callAsFunction(optionalThis: jsValue.object, body)
        return self
    }
    
    /// Sets the value of an HTTP request header.
    ///
    /// You must call `setRequestHeader()` after `open()`, but before `send()`.
    @discardableResult
    public func setRequestHeader(_ name: String, _ value: String) -> Self {
        jsValue.setRequestHeader.function?.callAsFunction(optionalThis: jsValue.object, name, value)
        return self
    }
}
