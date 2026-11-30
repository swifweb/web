//
//  AbstractWorker.swift
//  WorkersAPI
//
//  Created by Mihael Isaev on 27.02.2021.
//

import WebFoundation

/// [Learn more](https://developer.mozilla.org/en-US/docs/Web/API/AbstractWorker)
public protocol AbstractWorker: Storageable {
    var jsValue: JSValue { get set }
    var workerErrorOwner: WorkerErrorOwner { get }

    /// Invoked when an `ErrorEvent` bubbles through this worker.
    @discardableResult
    func onError(_ handler: @escaping () -> Void) -> Self
}

extension AbstractWorker {
    @discardableResult
    public func onError(_ handler: @escaping () -> Void) -> Self {
        #if arch(wasm32)
        workerErrorOwner.set(owner: self, jsValue, handler: handler)
        #endif
        return self
    }
}
