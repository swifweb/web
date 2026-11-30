//
//  Worker.swift
//  WorkersAPI
//
//  Created by Mihael Isaev on 27.02.2021.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import WebFoundation
import Events
import ChannelMessagingAPI

/// Represents a background task which can send messages back to its creator.
///
/// Workers may themselves spawn new workers,
/// as long as those workers are hosted at the same origin as the parent page.
///
/// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Worker)
open class Worker: AbstractWorker, EventTarget {
    package enum PropertyBoundary { case beforeGet, afterGet, beforeSet, afterSet }
    package final class PropertyLifecycleReceipt {
        package fileprivate(set) var allocations = 0
        package fileprivate(set) var releases = 0
        package fileprivate(set) var manualReleases = 0
        package init() {}
    }
    private var propertyLifecycleReceipt: PropertyLifecycleReceipt?
    private enum PropertyInstallationCancellation: Error { case cancelled }
    private enum PropertySlot: Equatable { case absent, uncertain, attached, detached }
    public lazy var storage: Storage = .init()
    private let ownerTeardownBarrier = EventOwnerTeardownBarrier(participants: [.listeners, .workerError, .workerProperties])
    private var eventListenerOwnerStorage: EventListenerOwner?
    private var workerErrorOwnerStorage: WorkerErrorOwner?
    public var eventListenerOwner: EventListenerOwner {
        if let eventListenerOwnerStorage { return eventListenerOwnerStorage }
        let owner = EventListenerOwner(barrier: ownerTeardownBarrier)
        eventListenerOwnerStorage = owner
        return owner
    }
    public var workerErrorOwner: WorkerErrorOwner {
        if let workerErrorOwnerStorage { return workerErrorOwnerStorage }
        let owner = WorkerErrorOwner(barrier: ownerTeardownBarrier)
        workerErrorOwnerStorage = owner
        return owner
    }
    
    /// Reference to JS-object
    public var jsValue: JSValue
    
    private var stringMessageHandlers: [(String) -> Void] = []
    private var eventMessageHandlers: [String: [(Data) -> Void]] = [:]
    private var errorMessageHandlers: [() -> Void] = []
    private var rejectionhandledHandlers: [(String) -> Void] = []
    private var unhandledrejectionHandlers: [(String) -> Void] = []
    
    // TODO: implement options
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Worker/Worker)
    public init? (_ name: String) {
        let path = name.lowercased() + ".js"
        #if arch(wasm32)
        guard let constructor = JSObject.global["Worker"].function,
              let value = try? constructor.throws.new(path) else {
            return nil
        }
        jsValue = value.jsValue
        subscribeToEvents()
        #else
        return nil
        #endif
    }
    
    public init (_ value: JSValue) {
        jsValue = value
        subscribeToEvents()
    }
    
    package init(_ value: JSValue, lifecycleReceipt: PropertyLifecycleReceipt) {
        jsValue = value
        propertyLifecycleReceipt = lifecycleReceipt
        subscribeToEvents()
    }

    /// Same-package fixture entry to the actual initial property transaction.
    /// The hook is installed before subscription, and discarded on return.
    package init(_ value: JSValue, lifecycleReceipt: PropertyLifecycleReceipt,
                 installationHook: @escaping (Worker, PropertyBoundary) throws -> Void) {
        jsValue = value
        propertyLifecycleReceipt = lifecycleReceipt
        propertyOperationHook = { [weak self] boundary in
            guard let self else { return }
            try installationHook(self, boundary)
        }
        defer { propertyOperationHook = nil }
        subscribeToEvents()
    }

    private var onmessageClosure: JSClosure?
    private var onmessageerrorClosure: JSClosure?
    private var installedReceiver: JSObject?
    private var propertyInstallationActive = false
    private var propertyCleanupActive = false
    private var propertiesCommitted = false
    private var propertySlots: [String: PropertySlot] = [:]
    private var propertyOperationHook: ((PropertyBoundary) throws -> Void)?
    package func setPropertyOperationHook(_ hook: ((PropertyBoundary) throws -> Void)?) { propertyOperationHook = hook }

    private func makeMessageClosure() -> JSClosure { JSClosure { [weak self] args -> JSValue in
        guard let self, !self.isTerminated, self.propertiesCommitted, self.ownerTeardownBarrier.admit() else { return .undefined }
        guard let data = args.first?.data.string else { return .undefined }
        if let data = data.data(using: .utf8), let prototype = try? JSONDecoder().decode(WebWorkerEventPrototype.self, from: data) {
            let handlers = self.eventMessageHandlers[prototype.event] ?? []
            for handler in handlers {
                guard !self.isTerminated, self.propertiesCommitted, self.ownerTeardownBarrier.admit() else { break }
                handler(data)
            }
        } else {
            let handlers = self.stringMessageHandlers
            for handler in handlers {
                guard !self.isTerminated, self.propertiesCommitted, self.ownerTeardownBarrier.admit() else { break }
                handler(data)
            }
        }
        return .undefined
    } }

    private func makeMessageErrorClosure() -> JSClosure { JSClosure { [weak self] _ -> JSValue in
        guard let self, !self.isTerminated, self.propertiesCommitted, self.ownerTeardownBarrier.admit() else { return .undefined }
        let handlers = self.errorMessageHandlers
        for handler in handlers {
            guard !self.isTerminated, self.propertiesCommitted, self.ownerTeardownBarrier.admit() else { break }
            handler()
        }
        return .undefined
    } }

    private func subscribeToEvents() {
        #if arch(wasm32)
        let ticket = ownerTeardownBarrier.enterOperation()
        defer { ownerTeardownBarrier.leaveOperation(ticket) }
        installProperties(ticket)
        #endif
    }

    #if arch(wasm32)
    private func installProperties(_ ticket: UInt64) {
        guard ownerTeardownBarrier.canCommit(ticket), !isTerminated else { return }
        // A raw wrapper may represent an absent ServiceWorker. It remains
        // inert until a genuine native receiver exists; no callbacks allocated.
        let raw = jsValue
        guard raw.object != nil else { return }
        let receiver: JSObject
        do { receiver = try EventListenerOwner.checkedPropertyReceiver(raw) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "Worker property receiver").description) }
        guard ownerTeardownBarrier.canCommit(ticket), !isTerminated else { return }
        installedReceiver = receiver
        let message = makeMessageClosure()
        let error = makeMessageErrorClosure()
        onmessageClosure = message
        onmessageerrorClosure = error
        propertyLifecycleReceipt?.allocations += 2
        propertyInstallationActive = true
        var failure: JavaScriptError? = nil
        for (key, callback) in [("onmessage", message), ("onmessageerror", error), ("onrejectionhandled", error), ("onunhandledrejection", error)] {
            guard !isTerminated, ownerTeardownBarrier.canCommit(ticket) else { break }
            do {
                propertySlots[key] = .uncertain
                guard try reflectSet(receiver, key: key, value: callback.jsValue, shouldWrite: {
                    !self.isTerminated && self.ownerTeardownBarrier.canCommit(ticket)
                }) else {
                    throw EventListenerRegistrationError.registrationCancelled
                }
                propertySlots[key] = .attached
                guard sameValue(try reflectGet(receiver, key: key), callback.jsValue) else {
                    throw EventListenerRegistrationError.registrationCancelled
                }
            } catch PropertyInstallationCancellation.cancelled {
                break
            } catch {
                failure = JavaScriptError.snapshot(error, stage: "Worker.\(key) property installation")
                break
            }
        }
        propertyInstallationActive = false
        if failure != nil || isTerminated || !ownerTeardownBarrier.canCommit(ticket) {
            detachInstalledProperties(originalFailure: failure)
            if let failure { preconditionFailure(failure.description) }
            return
        }
        propertiesCommitted = true
    }
    #endif

    package func checkMessageAdmission() throws {
        guard !isTerminated, ownerTeardownBarrier.admit() else { throw EventListenerRegistrationError.ownerUnavailable }
        #if arch(wasm32)
        guard propertiesCommitted else { throw EventListenerRegistrationError.invalidTarget }
        #endif
    }

    private func requireMessageAdmission() {
        do { try checkMessageAdmission() }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "Worker message registration").description) }
    }

    // MARK: Receiving messages
    
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Worker/onmessageerror)
    @discardableResult
    public func onMessage(_ handler: @escaping (String) -> Void) -> Self {
        #if arch(wasm32)
        requireMessageAdmission()
        stringMessageHandlers.append(handler)
        #endif
        return self
    }
    
    @discardableResult
    public func onMessage<P: Codable, EID: WebWorkerEID<P>>(_ eid: EID, _ handler: @escaping (P) -> Void) -> Self {
        #if arch(wasm32)
        requireMessageAdmission()
        let ticket = ownerTeardownBarrier.enterOperation()
        defer { ownerTeardownBarrier.leaveOperation(ticket) }
        let event = eid.event
        requireMessageAdmission()
        guard ownerTeardownBarrier.canCommit(ticket) else { preconditionFailure("Worker message registration was cancelled") }
        if eventMessageHandlers[event] == nil {
            eventMessageHandlers[event] = []
        }
        eventMessageHandlers[event]?.append { [weak self] data in
            if let payload = try? JSONDecoder().decode(WebWorkerEvent<P>.self, from: data).payload {
                guard let self, !self.isTerminated, self.ownerTeardownBarrier.admit() else { return }
                handler(payload)
            }
        }
        #endif
        return self
    }
    
    @discardableResult
    public func onMessage<P: Codable, EID: WebWorkerEID<P>>(_ eid: EID, _ handler: @escaping () -> Void) -> Self {
        #if arch(wasm32)
        requireMessageAdmission()
        let ticket = ownerTeardownBarrier.enterOperation()
        defer { ownerTeardownBarrier.leaveOperation(ticket) }
        let event = eid.event
        requireMessageAdmission()
        guard ownerTeardownBarrier.canCommit(ticket) else { preconditionFailure("Worker message registration was cancelled") }
        if eventMessageHandlers[event] == nil {
            eventMessageHandlers[event] = []
        }
        eventMessageHandlers[event]?.append { _ in
            handler()
        }
        #endif
        return self
    }
    
    /// Called whenever an `MessageEvent` of type `messageerror` is fired on the Worker instance.
    /// That is, when it receives a message that cannot be deserialized.
    ///
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Worker/onmessageerror)
    @discardableResult
    public func onMessageError(_ handler: @escaping () -> Void) -> Self {
        #if arch(wasm32)
        requireMessageAdmission()
        errorMessageHandlers.append(handler)
        #endif
        return self
    }
    
    // MARK: Sending messages
    
    /// Sends a message to the worker's inner scope.
    ///
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Worker/postMessage)
    @discardableResult
    public func postMessage(_ value: String) -> Self {
        jsValue.postMessage.function?.callAsFunction(optionalThis: jsValue.object, value)
        return self
    }
    
    /// Sends a message to the worker's inner scope.
    @discardableResult
    public func postMessage<P: Codable, EID: WebWorkerEID<P>>(_ eid: EID) -> Self {
        guard let data = try? JSONEncoder().encode(WebWorkerEventPrototype(eid.event)) else { return self }
        guard let message = String(data: data, encoding: .utf8) else { return self }
        jsValue.postMessage.function?.callAsFunction(optionalThis: jsValue.object, message)
        return self
    }
    
    /// Sends a message to the worker's inner scope.
    @discardableResult
    public func postMessage<P: Codable, EID: WebWorkerEID<P>>(_ eid: EID, _ payload: P) -> Self {
        guard let data = try? JSONEncoder().encode(WebWorkerEvent(eid.event, payload)) else { return self }
        guard let message = String(data: data, encoding: .utf8) else { return self }
        jsValue.postMessage.function?.callAsFunction(optionalThis: jsValue.object, message)
        return self
    }
    
    // MARK: Promise Handlers
    
    /// It is sent whenever a JavaScript Promise is rejected but after the promise rejection has been handled.
    /// This can be used in debugging and for general application resiliency, in tandem with the `onUnhandledRejection` event,
    /// which is sent when a promise is rejected but there is no handler for the rejection.
    ///
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Window/rejectionhandled_event)
    @discardableResult
    public func onRejectionHandled(_ handler: @escaping (String) -> Void) -> Self {
        #if arch(wasm32)
        requireMessageAdmission()
        rejectionhandledHandlers.append(handler)
        #endif
        return self
    }
    
    /// It is sent when a JavaScript Promise that has no rejection handler is rejected.
    /// Typically, this is the window, but may also be a Worker.
    /// This is useful for debugging and for providing fallback error handling for unexpected situations.
    ///
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/Window/unhandledrejection_event)
    @discardableResult
    public func onUnhandledRejection(_ handler: @escaping (String) -> Void) -> Self {
        #if arch(wasm32)
        requireMessageAdmission()
        unhandledrejectionHandlers.append(handler)
        #endif
        return self
    }
    
    // MARK: Termination
    
    public private(set) var isTerminated = false
    
    /// Immediately terminates the Worker. This does not offer the worker an opportunity to finish its operations; it is stopped at once.
    open func terminate() {
        guard !isTerminated else { return }
        isTerminated = true
        let isLeader = ownerTeardownBarrier.begin(terminal: true)
        guard isLeader else { return }
        // Capture the invocation receiver/function immediately after mark,
        // before any cleanup-owned ARC can mutate the public jsValue.
        #if arch(wasm32)
        guard let receiver = jsValue.object,
              let constructor = JSObject.global["Worker"].function,
              let prototype = constructor["prototype"].object,
              let terminate = prototype["terminate"].function else { preconditionFailure("Worker.prototype.terminate is unavailable") }
        ownerTeardownBarrier.setTerminalAction {
            do { try terminate.throws.callAsFunction(this: receiver) }
            catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "Worker.prototype.terminate").description) }
        }
        #endif
        ownerTeardownBarrier.drainParticipant(.listeners) { eventListenerOwnerStorage?.close() }
        ownerTeardownBarrier.drainParticipant(.workerError) { workerErrorOwnerStorage?.close() }
        ownerTeardownBarrier.drainParticipant(.workerProperties) { detachInstalledProperties() }
        ownerTeardownBarrier.complete()
    }

    private func detachInstalledProperties(originalFailure: JavaScriptError? = nil) {
        propertiesCommitted = false
        if propertyInstallationActive || propertyCleanupActive { return }
        propertyCleanupActive = true
        defer { propertyCleanupActive = false }
        guard let receiver = installedReceiver else { clearHandlers(); return }
        #if arch(wasm32)
        let slots: [(String, JSClosure?)] = [
            ("onmessage", onmessageClosure),
            ("onmessageerror", onmessageerrorClosure),
            ("onrejectionhandled", onmessageerrorClosure),
            ("onunhandledrejection", onmessageerrorClosure)
        ]
        var failures: [String] = []
        for (key, callback) in slots {
            guard let callback, propertySlots[key] == .uncertain || propertySlots[key] == .attached else { continue }
            propertySlots[key] = .uncertain
            do {
                if try sameValue(reflectGet(receiver, key: key), callback.jsValue) {
                    guard try reflectSet(receiver, key: key, value: .null, expectedOwnedValue: callback.jsValue) else { throw EventListenerRegistrationError.registrationCancelled }
                    guard !sameValue(try reflectGet(receiver, key: key), callback.jsValue) else { throw EventListenerRegistrationError.registrationCancelled }
                }
                propertySlots[key] = .detached
            } catch {
                failures.append(JavaScriptError.snapshot(error, stage: "Worker.\(key) detach").description)
            }
        }
        guard failures.isEmpty else {
            let original = originalFailure.map { $0.description + "; " } ?? ""
            preconditionFailure("Worker property detach failed; callbacks retained: " + original + failures.joined(separator: "; "))
        }
        // Both distinct callbacks remain allocated until all four slots have
        // proven safe; three slots intentionally share the error callback.
        releasePropertyCallbacks()
        installedReceiver = nil
        propertySlots.removeAll()
        clearHandlers()
        #else
        _ = receiver
        installedReceiver = nil
        onmessageClosure = nil
        onmessageerrorClosure = nil
        clearHandlers()
        #endif
    }

    private func releasePropertyCallbacks() {
        if let callback = onmessageClosure {
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            callback.release()
            propertyLifecycleReceipt?.manualReleases += 1
            #endif
            onmessageClosure = nil
            propertyLifecycleReceipt?.releases += 1
        }
        if let callback = onmessageerrorClosure {
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            callback.release()
            propertyLifecycleReceipt?.manualReleases += 1
            #endif
            onmessageerrorClosure = nil
            propertyLifecycleReceipt?.releases += 1
        }
    }

    private func clearHandlers() {
        stringMessageHandlers.removeAll()
        eventMessageHandlers.removeAll()
        errorMessageHandlers.removeAll()
        rejectionhandledHandlers.removeAll()
        unhandledrejectionHandlers.removeAll()
    }

    #if arch(wasm32)
    private func rawPropertyGet(_ receiver: JSObject, key: String) throws -> JSValue {
        guard let reflect = JSObject.global["Reflect"].object, let get = reflect["get"].function else {
            preconditionFailure("Reflect.get is unavailable")
        }
        return try get.throws.callAsFunction(this: reflect, receiver, key, receiver)
    }

    private func reflectGet(_ receiver: JSObject, key: String) throws -> JSValue {
        try propertyOperationHook?(.beforeGet)
        let result = try rawPropertyGet(receiver, key: key)
        if let hook = propertyOperationHook {
            try hook(.afterGet)
            // The controlled hook can perform an external replacement. Never
            // use its stale pre-reentry property value as a detach proof.
            return try rawPropertyGet(receiver, key: key)
        }
        return result
    }

    private func reflectSet(_ receiver: JSObject, key: String, value: JSValue,
                            expectedOwnedValue: JSValue? = nil,
                            shouldWrite: () -> Bool = { true }) throws -> Bool {
        try propertyOperationHook?(.beforeSet)
        guard shouldWrite() else { throw PropertyInstallationCancellation.cancelled }
        if let expectedOwnedValue, !sameValue(try rawPropertyGet(receiver, key: key), expectedOwnedValue) {
            // Another native callback replaced ours during the read/set hook.
            // It is not ours to clear; the caller still verifies read-back.
            return true
        }
        guard let reflect = JSObject.global["Reflect"].object, let set = reflect["set"].function else {
            preconditionFailure("Reflect.set is unavailable")
        }
        let result = try set.throws.callAsFunction(this: reflect, receiver, key, value, receiver)
        try propertyOperationHook?(.afterSet)
        guard let accepted = result.boolean else { throw EventListenerRegistrationError.registrationCancelled }
        return accepted
    }
    #endif
    private func sameValue(_ lhs: JSValue, _ rhs: JSValue) -> Bool {
        guard let constructor = JSObject.global["Object"].function, let isFunction = constructor["is"].function else { preconditionFailure("Object.is is unavailable") }
        return isFunction.callAsFunction(lhs, rhs).boolean == true
    }
    
    deinit {
        isTerminated = true
        let isLeader = ownerTeardownBarrier.begin(terminal: true)
        if isLeader {
            ownerTeardownBarrier.drainParticipant(.listeners) { eventListenerOwnerStorage?.close() }
            ownerTeardownBarrier.drainParticipant(.workerError) { workerErrorOwnerStorage?.close() }
            ownerTeardownBarrier.drainParticipant(.workerProperties) { detachInstalledProperties() }
            ownerTeardownBarrier.complete()
        } else {
            eventListenerOwnerStorage?.close()
            workerErrorOwnerStorage?.close()
        }
    }
}
