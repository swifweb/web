//
//  SharedWorker.swift
//  WorkersAPI
//
//  Created by Mihael Isaev on 27.02.2021.
//

import WebFoundation
import Events
import ChannelMessagingAPI

/// The SharedWorker interface represents a specific kind of worker that can be accessed
/// from several browsing contexts, such as several windows, iframes or even workers.
/// They implement an interface different than dedicated workers
/// and have a different global scope, [SharedWorkerGlobalScope](https://developer.mozilla.org/en-US/docs/Web/API/SharedWorkerGlobalScope).
///
/// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/SharedWorker)
public class SharedWorker: AbstractWorker, EventTarget {
    public lazy var storage: Storage = .init()
    private let ownerTeardownBarrier = EventOwnerTeardownBarrier(participants: [.listeners, .workerError])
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
    public var jsValue: JSValue
    
    // TODO: implement options
    /// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/SharedWorker/SharedWorker)
    public init? (_ name: String) {
        let path = name.lowercased() + ".js"
        #if arch(wasm32)
        guard let constructor = JSObject.global["SharedWorker"].function,
              let value = try? constructor.throws.new(path) else {
            return nil
        }
        jsValue = value.jsValue
        #else
        return nil
        #endif
    }
    
    /// Object used to communicate with and control the shared worker.
    public var port: MessagePort {
        .init(jsValue.port)
    }

    deinit {
        let isLeader = ownerTeardownBarrier.begin(terminal: true)
        if isLeader {
            ownerTeardownBarrier.drainParticipant(.listeners) { eventListenerOwnerStorage?.close() }
            ownerTeardownBarrier.drainParticipant(.workerError) { workerErrorOwnerStorage?.close() }
            ownerTeardownBarrier.complete()
        } else {
            eventListenerOwnerStorage?.close()
            workerErrorOwnerStorage?.close()
        }
    }
    
}
