//
//  Container.swift
//  DOMEvents
//
//  Created by Mihael Isaev on 24.02.2021.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Events
import WebFoundation
import JavaScriptKit

@MainActor
class Container<Event: AnyEvent>: GenericContainer {
    typealias E = Event
    var isAddedToDOM = false
    var handlers: [(E) -> Void]
    var dispatchBarrier: EventOwnerTeardownBarrier?
    var dispatchCheck: (@MainActor () -> Bool)?
    fileprivate var closureStorage: JSClosure?
    fileprivate var closureReleased = false
    var closure: JSClosure {
        if let closureStorage { return closureStorage }
        let callback = JSClosure { [weak self] args -> JSValue in
            MainActor.assumeIsolated { () -> Void in
                guard let self, self.dispatchBarrier?.admit() != false, self.isAddedToDOM,
                      self.dispatchCheck?() != false, let event = args.first else { return }
                let snapshot = self.handlers
                for handler in snapshot {
                    guard self.isAddedToDOM, self.dispatchBarrier?.admit() != false,
                          self.dispatchCheck?() != false else { break }
                    handler(.init(event))
                }
            }
            // Only Void crosses the synchronous actor assertion boundary.
            // The JavaScript return value remains in its original callback realm.
            return .undefined
        }
        closureStorage = callback
        return callback
    }
    var allocatedClosure: JSClosure? { closureStorage }

    required init(_ handler: @escaping (Event) -> Void) { handlers = [handler] }

    @discardableResult func releaseAfterProof() -> Bool {
        guard !closureReleased else { return false }
        closureReleased = true
        let allocated = closureStorage != nil
        #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
        closureStorage?.release()
        #endif
        closureStorage = nil
        dispatchCheck = nil
        dispatchBarrier = nil
        return allocated
    }

    isolated deinit {
        // Native ownership must be proven by DOMEventOwner before manual release.
    }
}

@MainActor
protocol AnyContainer: AnyObject {
    var isAddedToDOM: Bool { get set }
    var closure: JSClosure { get }
    var allocatedClosure: JSClosure? { get }
    var dispatchBarrier: EventOwnerTeardownBarrier? { get set }
    var dispatchCheck: (@MainActor () -> Bool)? { get set }
    func appendHandlers(from other: AnyContainer)
    func shutdown()
    func releaseAfterProof() -> Bool
}

@MainActor
protocol GenericContainer: AnyContainer {
    associatedtype E: AnyEvent
    var handlers: [(E) -> Void] { get set }
    init(_ handler: @escaping (E) -> Void)
}

extension GenericContainer {
    func appendHandlers(from other: AnyContainer) {
        guard let other = other as? Self else { return }
        handlers.append(contentsOf: other.handlers)
    }
    func shutdown() {
        isAddedToDOM = false
        handlers.removeAll()
    }
}

@MainActor
extension DOMEventable {
    func createOrUpdate<GC>(_ type: GC.Type, _ handler: @escaping (GC.Value.E) -> Void) -> GC.Value
    where GC: StorageKey, GC.Value: GenericContainer {
        #if arch(wasm32)
        do { try domEventOwner.checkAdmission(owner: self) }
        catch { preconditionFailure(JavaScriptError.snapshot(error, stage: "DOM property registration").description) }
        #endif
        return GC.Value(handler)
    }
}
