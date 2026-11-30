//
//  BaseElement.swift
//  DOM
//
//  Created by Mihael Isaev on 29.11.2020.
//

import WebFoundation
import Events
import DOMEvents

@MainActor open class BaseElement: @MainActor DOMElement, DOMContent, @MainActor DOMEventsBaseScope, @MainActor EventTarget {
    // MARK: Storageable
    
    private var storageStorage: Storage?
    public var storage: Storage {
        get {
            if let storageStorage { return storageStorage }
            let value = Storage()
            storageStorage = value
            return value
        }
        set { storageStorage = newValue }
    }
    public var jsValue: JSValue { domElement }
    private let ownerTeardownBarrier = EventOwnerTeardownBarrier(participants: [.listeners, .domProperties, .storage])
    private var eventListenerOwnerStorage: EventListenerOwner?
    private var domEventOwnerStorage: DOMEventOwner?
    public var eventListenerOwner: EventListenerOwner {
        if let eventListenerOwnerStorage { return eventListenerOwnerStorage }
        let owner = EventListenerOwner(barrier: ownerTeardownBarrier)
        eventListenerOwnerStorage = owner
        return owner
    }
    public var domEventOwner: DOMEventOwner {
        if let domEventOwnerStorage { return domEventOwnerStorage }
        let owner = DOMEventOwner(barrier: ownerTeardownBarrier)
        domEventOwnerStorage = owner
        return owner
    }
    private struct ShutdownNotification {
        let token: UInt64
        let handlers: [(BaseElement) -> Void]
        var nextHandler = 0
    }
    private var pendingShutdownSnapshots: [ShutdownNotification] = []
    private var shutdownNotificationToken: UInt64 = 0
    private var deliveredShutdownNotificationToken: UInt64 = 0
    private var notificationDeliveryEpoch: UInt64?
    
    public private(set) lazy var properties: DOMElementProperties = .init()
    
    isolated deinit {
        let isLeader = ownerTeardownBarrier.begin(terminal: true)
        if isLeader {
            ownerTeardownBarrier.drainParticipant(.domProperties) { domEventOwnerStorage?.close() }
            ownerTeardownBarrier.drainParticipant(.listeners) { eventListenerOwnerStorage?.close() }
            ownerTeardownBarrier.drainParticipant(.storage) { forwardShutdownStorage() }
            ownerTeardownBarrier.complete()
        } else {
            domEventOwnerStorage?.close()
            eventListenerOwnerStorage?.close()
        }
    }

    private func forwardShutdownStorage() {
        // The local snapshot dies before the participant frame returns.
        var snapshot = storageStorage
        snapshot?.shutdown()
        snapshot = nil
    }

    // MARK: DOMContent
    
    public var domContentItem: DOMItem { .elements([self]) }
    
    // MARK: DOMElement
    
    nonisolated open class var name: String { "\(Self.self)".lowercased() }
    
    public var domElement: JSValue
    
    var addToDOMHandlers: [() -> Void] = []
    var removeFromDOMHandlers: [() -> Void] = []
    var shutdownHandlers: [(BaseElement) -> Void] = []
    
    public private(set) var isInDOM = false
    
    open func didAddToDOM() {
        isInDOM = true
        addToDOMHandlers.forEach { $0() }
    }
    
    open func didRemoveFromDOM() {
        isInDOM = false
        removeFromDOMHandlers.forEach { $0() }
    }
    
    @discardableResult
    public func onDidAddToDOM(_ handler: @escaping () -> Void) -> Self {
        addToDOMHandlers.append(handler)
        return self
    }
    
    @discardableResult
    public func onDidRemoveFromDOM(_ handler: @escaping () -> Void) -> Self {
        removeFromDOMHandlers.append(handler)
        return self
    }
    
    @discardableResult
    public func onShutdown(_ handler: @escaping (BaseElement) -> Void) -> Self {
        shutdownHandlers.append(handler)
        return self
    }
    
    public var superview: BaseElement? { properties.parent as? BaseElement }
    
    public init (_ domElement: JSValue?) {
        self.domElement = domElement ?? JSValue.boolean(false)
        postInit()
    }
    
    required public init () {
        self.domElement = Window.shared.document.createElement(Self.name)
        postInit()
    }
    
    public convenience init (in document: Document) {
        self.init(document.createElement(Self.name))
        self.shutdown()
    }
    
    open func postInit() {
        #if arch(wasm32)
        domElement.id = properties._id.jsValue
        #endif
    }
    
    open func shutdown() {
        precondition(shutdownNotificationToken < UInt64.max, "Shutdown notification identity exhausted")
        let isLeader = ownerTeardownBarrier.begin()
        shutdownNotificationToken += 1
        pendingShutdownSnapshots.append(ShutdownNotification(token: shutdownNotificationToken, handlers: shutdownHandlers))
        if isLeader {
            ownerTeardownBarrier.drainParticipant(.domProperties) { domEventOwnerStorage?.shutdown() }
            ownerTeardownBarrier.drainParticipant(.listeners) { eventListenerOwnerStorage?.shutdown() }
            ownerTeardownBarrier.drainParticipant(.storage) { forwardShutdownStorage() }
            ownerTeardownBarrier.complete()
        }
        // Nested calls inside the synchronous leader must not schedule a Task.
        // The leader will deliver all queued snapshots or schedule once if a
        // real pending operation outlives the leader frame.
        if !ownerTeardownBarrier.isNestedDrain { scheduleShutdownNotificationDelivery() }
    }

    private func scheduleShutdownNotificationDelivery() {
        guard !pendingShutdownSnapshots.isEmpty else { return }
        guard !ownerTeardownBarrier.isDraining else {
            let epoch = ownerTeardownBarrier.epoch
            guard notificationDeliveryEpoch != epoch else { return }
            notificationDeliveryEpoch = epoch
            ownerTeardownBarrier.whenDrained { [self, epoch] in
                Task { @MainActor [self, epoch] in
                    guard notificationDeliveryEpoch == epoch else { return }
                    notificationDeliveryEpoch = nil
                    scheduleShutdownNotificationDelivery()
                }
            }
            return
        }
        notificationDeliveryEpoch = nil
        deliverShutdownNotifications()
    }

    // Advance the queue before invoking user code. Reentrant synchronous
    // shutdown may pump remaining older handlers and its own snapshot in FIFO
    // invocation order, without replaying a currently executing handler.
    private func takeNextShutdownHandler() -> ((BaseElement) -> Void)? {
        while !pendingShutdownSnapshots.isEmpty, !ownerTeardownBarrier.isDraining {
            let index = pendingShutdownSnapshots[0].nextHandler
            if index == pendingShutdownSnapshots[0].handlers.count {
                let completed = pendingShutdownSnapshots.removeFirst()
                precondition(completed.token > deliveredShutdownNotificationToken)
                deliveredShutdownNotificationToken = completed.token
                continue
            }
            let handler = pendingShutdownSnapshots[0].handlers[index]
            pendingShutdownSnapshots[0].nextHandler += 1
            return handler
        }
        return nil
    }

    private func deliverShutdownNotifications() {
        while let handler = takeNextShutdownHandler() {
            handler(self)
        }
        // A handler can start a later epoch whose native work is still pending.
        // Leave all unadmitted handlers queued for the existing epoch thunk.
        if !pendingShutdownSnapshots.isEmpty, ownerTeardownBarrier.isDraining {
            scheduleShutdownNotificationDelivery()
        }
    }

//    var rootElement: JSValue?
//
//    func removeFromSuperview() {
//        #if arch(wasm32)
//        guard let rootElement = rootElement else { return }
//        rootElement.removeChild.function?.callAsFunction(optionalThis: rootElement.object, domElement)
//        self.rootElement = nil
//        #else
//
//        #endif
//    }
    
    // MARK: Equatable
    
    public static func == (lhs: BaseElement, rhs: BaseElement) -> Bool {
        lhs.properties.uid == rhs.properties.uid
    }
    
    // MARK: Hashable
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(properties.uid)
    }
    
    // MARK: CustomStringConvertible
    
    public var description: String {
        "\(Self.name)#\(properties._id)"
    }
    
    // MARK: Sizes
    
    public var boundingClientRect: Rect {
        guard let jsValue = domElement.object?["getBoundingClientRect"].function?.callAsFunction(optionalThis: domElement.object, arguments: []) else {
            return .zero
        }
        return Rect(jsValue)
    }
    
    // MARK: - left
    
    /// Returns absolute left
    public var absoluteLeft: Double {
        Double(boundingClientRect.left)
    }
    
    /// Returns left till border
    public var clientLeft: Double {
        domElement.object?["clientLeft"].number ?? 0
    }
    
    /// Returns left till first positioned parent
    public var offsetLeft: Double {
        domElement.object?["offsetLeft"].number ?? 0
    }
    
    // MARK: - right
    
    /// Returns absolute right
    public var absoluteRight: Double {
        Double(boundingClientRect.right)
    }
    
    /// Returns right till border
    public var clientRight: Double {
        domElement.object?["clientRight"].number ?? 0
    }
    
    /// Returns right till first positioned parent
    public var offsetRight: Double {
        domElement.object?["offsetRight"].number ?? 0
    }
    
    // MARK: - top
    
    /// Returns absolute top
    public var absoluteTop: Double {
        Double(boundingClientRect.top)
    }
    
    /// Returns top till border
    public var clientTop: Double {
        domElement.object?["clientTop"].number ?? 0
    }
    
    /// Returns top till first positioned parent
    public var offsetTop: Double {
        domElement.object?["offsetTop"].number ?? 0
    }
    
    // MARK: - bottom
    
    /// Returns absolute bottom
    public var absoluteBottom: Double {
        Double(boundingClientRect.bottom)
    }
    
    /// Returns bottom till border
    public var clientBottom: Double {
        domElement.object?["clientBottom"].number ?? 0
    }
    
    /// Returns bottom till first positioned parent
    public var offsetBottom: Double {
        domElement.object?["offsetBottom"].number ?? 0
    }
    
    // MARK: - width
    
    /// Returns width including border
    public var offsetWidth: Double {
        domElement.object?["offsetWidth"].number ?? 0
    }
    
    /// Returns width excluding border
    public var clientWidth: Double {
        domElement.object?["clientWidth"].number ?? 0
    }
    
    // MARK: - height
    
    /// Returns height including border
    public var offsetHeight: Double {
        domElement.object?["offsetHeight"].number ?? 0
    }
    
    /// Returns height excluding border
    public var clientHeight: Double {
        domElement.object?["clientHeight"].number ?? 0
    }
}

// MARK: CustomStringConvertible

extension BaseElement: @MainActor Equatable, @MainActor Hashable, @MainActor CustomStringConvertible {}

@MainActor
extension Array where Element == BaseElement {
    public var description: String {
        "[\(self.map { $0.description }.joined(separator: ", "))]"
    }
}
