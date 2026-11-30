import XCTest
@testable import Web
import Events
import WebFoundation
import XMLHttpRequest
import DOM
import DOMEvents
import WorkersAPI
import JavaScriptKit

private final class NativeEventTarget: EventTarget {
    var didReadJSValue = false
    private let rawValue: JSValue
    var jsValue: JSValue { didReadJSValue = true; return rawValue }
    var storage = Storage()
    let eventListenerOwner: EventListenerOwner

    init(owner: EventListenerOwner = EventListenerOwner(), rawValue: JSValue = .undefined) {
        eventListenerOwner = owner
        self.rawValue = rawValue
    }

    deinit { eventListenerOwner.close() }
}

private enum OwnerShutdownKey: StorageKey {
    typealias Value = OwnerShutdownProbe
}

private final class OwnerShutdownProbe: AnyStorageValue {
    private let action: () -> Void
    init(_ action: @escaping () -> Void) { self.action = action }
    func shutdown() { action() }
}

private final class OwnerCaptureSentinel {
    private let action: () -> Void
    init(_ action: @escaping () -> Void) { self.action = action }
    deinit { action() }
}

final class EventLifetimeTests: XCTestCase {
    #if !arch(wasm32)
    func testLegacyRegistrationRemainsInertAndCheckedRegistrationReportsUnavailableRuntime() throws {
        let target = NativeEventTarget()
        let handler: (AnyEvent) -> Void = { _ in }

        let legacy: (EventName, EventListenerAddOptions, @escaping (AnyEvent) -> Void) -> NativeEventTarget = target.addEventListener
        XCTAssertTrue(legacy("click", .init(), handler) === target)
        XCTAssertTrue(target.addEventListener("click", useCapture: false, handler) === target)

        XCTAssertThrowsError(try target.listen("click", handler)) { error in
            guard case EventListenerRegistrationError.runtimeUnavailable = error else {
                return XCTFail("Expected runtimeUnavailable, got \(error)")
            }
        }
        XCTAssertFalse(target.didReadJSValue, "native checked listen must fail before reading the raw receiver")
        XCTAssertThrowsError(try target.listen("click", handler)) { error in
            guard case EventListenerRegistrationError.runtimeUnavailable = error else {
                return XCTFail("Expected runtimeUnavailable on every native call, got \(error)")
            }
        }
        XCTAssertFalse(target.didReadJSValue)
    }
    #endif

    func testOptionsPreservePassiveOmissionAndLegacyInitializer() {
        let omitted = EventListenerAddOptions()
        XCTAssertNil(omitted.passiveOverride)
        XCTAssertFalse(omitted.passive)

        let explicitFalse = EventListenerAddOptions(capture: false, once: false, passive: false)
        XCTAssertEqual(explicitFalse.passiveOverride, false)

        let optional: Bool? = nil
        let optionalOmission = EventListenerAddOptions(passive: optional)
        XCTAssertNil(optionalOmission.passiveOverride)

        let legacyReference: (Bool, Bool, Bool, AbortSignal?, Bool?) -> EventListenerAddOptions = EventListenerAddOptions.init(capture:once:passive:signal:mozSystemGroup:)
        XCTAssertEqual(legacyReference(false, false, true, nil, nil).passiveOverride, true)
    }

    #if !arch(wasm32)
    func testAbortControllerSignalWrapperIsStableAndNativeInert() {
        let controller = AbortController()
        let signal = controller.signal
        XCTAssertTrue(controller.signal === signal)
        XCTAssertFalse(signal.aborted)
        XCTAssertTrue(signal.reason.isUndefined)
        XCTAssertFalse(AbortSignal.supportsAny)

        var notified = false
        signal.onAbort { notified = true }
        controller.abort()
        controller.abort(reason: .null)
        XCTAssertFalse(notified)
    }
    #endif

    func testOwnerSlotIsStableAndCannotBindToMultipleWrappers() {
        let owner = EventListenerOwner()
        let first = NativeEventTarget(owner: owner)
        let second = NativeEventTarget()
        XCTAssertTrue(first.eventListenerOwner === first.eventListenerOwner)
        XCTAssertFalse(first.eventListenerOwner === second.eventListenerOwner)
        XCTAssertFalse(first.eventListenerOwner === NativeEventTarget().eventListenerOwner)

        XCTAssertNoThrow(try owner.bindForTesting(first))
        XCTAssertThrowsError(try owner.bindForTesting(second))
        let deadOwnerSlot = EventListenerOwner()
        weak var witness: NativeEventTarget?
        do {
            let original = NativeEventTarget()
            witness = original
            XCTAssertNoThrow(try deadOwnerSlot.bindForTesting(original))
        }
        XCTAssertNil(witness)
        XCTAssertThrowsError(try deadOwnerSlot.bindForTesting(NativeEventTarget()))
    }

    func testKnownBridgeContractDiagnosticsPreserveStageAndReason() {
        let errors: [EventListenerRegistrationError] = [
            .runtimeUnavailable, .invalidTarget, .invalidAbortSignal,
            .unsupportedAbortSignal, .ownerUnavailable, .registrationCancelled
        ]
        for error in errors {
            let snapshot = JavaScriptError.snapshot(error, stage: "legacy add")
            XCTAssertEqual(snapshot.description, "legacy add: " + error.description)
            XCTAssertNil(snapshot.message)
            XCTAssertNil(snapshot.stack)
        }
        let observationErrors: [AbortObservationError] = [
            .runtimeUnavailable, .invalidSignal, .unsupported, .alreadyAborted, .operationInProgress
        ]
        for error in observationErrors {
            let snapshot = JavaScriptError.snapshot(error, stage: "abort observation")
            XCTAssertEqual(snapshot.description, "abort observation: " + error.description)
            XCTAssertNil(snapshot.message)
            XCTAssertNil(snapshot.stack)
        }
        enum UnrecognizedError: Error { case failure }
        XCTAssertEqual(JavaScriptError.snapshot(UnrecognizedError.failure, stage: "unknown").description,
                       "unknown failed; details unavailable")
    }

    func testTeardownBarrierJoinsNestedRequestsAndReopensAfterLeaderCompletion() {
        let barrier = EventOwnerTeardownBarrier()
        XCTAssertTrue(barrier.admit())
        XCTAssertTrue(barrier.begin())
        XCTAssertFalse(barrier.begin())
        XCTAssertFalse(barrier.admit())
        barrier.complete()
        XCTAssertTrue(barrier.admit())
    }

    func testPendingOperationIsCancelledByDrainAndGateWaitsForLastTicket() {
        let barrier = EventOwnerTeardownBarrier()
        let first = barrier.enterOperation()
        let second = barrier.enterOperation()
        XCTAssertTrue(barrier.canCommit(first))
        XCTAssertTrue(barrier.canCommit(second))
        XCTAssertTrue(barrier.begin())
        barrier.complete()
        XCTAssertFalse(barrier.canCommit(first))
        XCTAssertFalse(barrier.admit())
        barrier.leaveOperation(first)
        XCTAssertFalse(barrier.admit())
        let lateJoin = barrier.enterOperation()
        XCTAssertFalse(barrier.canCommit(lateJoin), "a late ticket cannot join a drain after its leader completed")
        barrier.leaveOperation(second)
        barrier.leaveOperation(lateJoin)
        XCTAssertTrue(barrier.admit())
    }

    func testTerminalUpgradeIsStickyAndRunsCompletionOnceAfterLastTicket() {
        let barrier = EventOwnerTeardownBarrier()
        let ticket = barrier.enterOperation()
        var completionCount = 0
        XCTAssertTrue(barrier.begin())
        XCTAssertFalse(barrier.begin(terminal: true))
        barrier.setTerminalAction { completionCount += 1 }
        barrier.complete()
        XCTAssertEqual(completionCount, 0)
        barrier.leaveOperation(ticket)
        XCTAssertEqual(completionCount, 1)
        XCTAssertFalse(barrier.admit())
        XCTAssertFalse(barrier.begin())
        XCTAssertEqual(completionCount, 1)
        XCTAssertFalse(barrier.admit())
    }

    func testFirstTerminalRequestLeadsDrainAndActionRunsOnce() {
        let barrier = EventOwnerTeardownBarrier()
        var completionCount = 0
        XCTAssertTrue(barrier.begin(terminal: true), "the first terminal request must lead the drain")
        barrier.setTerminalAction { completionCount += 1 }
        barrier.complete()
        XCTAssertEqual(completionCount, 1)
        XCTAssertFalse(barrier.admit())
        XCTAssertFalse(barrier.begin(terminal: true), "a closed terminal gate has no second leader")
        XCTAssertEqual(completionCount, 1)
    }

    func testFirstTerminalRequestWaitsForPendingOperations() {
        let barrier = EventOwnerTeardownBarrier()
        let ticket = barrier.enterOperation()
        var completionCount = 0
        XCTAssertTrue(barrier.begin(terminal: true))
        barrier.setTerminalAction { completionCount += 1 }
        barrier.complete()
        XCTAssertEqual(completionCount, 0)
        XCTAssertFalse(barrier.canCommit(ticket))
        XCTAssertFalse(barrier.admit())
        barrier.leaveOperation(ticket)
        XCTAssertEqual(completionCount, 1)
        XCTAssertFalse(barrier.admit())
    }

    func testRequiredParticipantsJoinOneEpochAndHoldUntilLastOperation() {
        let barrier = EventOwnerTeardownBarrier(participants: [.listeners, .storage])
        let ticket = barrier.enterOperation()
        XCTAssertTrue(barrier.begin())
        let firstEpoch = barrier.epoch
        var drained: [String] = []
        barrier.drainParticipant(.listeners) {
            drained.append("listeners")
            XCTAssertFalse(barrier.begin())
        }
        barrier.drainParticipant(.storage) {
            drained.append("storage")
            XCTAssertFalse(barrier.begin())
        }
        barrier.complete()
        XCTAssertTrue(barrier.isDraining)
        XCTAssertFalse(barrier.begin())
        XCTAssertEqual(barrier.epoch, firstEpoch)
        XCTAssertEqual(drained, ["listeners", "storage"])
        barrier.leaveOperation(ticket)
        XCTAssertTrue(barrier.admit())
        XCTAssertTrue(barrier.begin())
        XCTAssertNotEqual(barrier.epoch, firstEpoch)
        barrier.drainParticipant(.listeners) {}
        barrier.drainParticipant(.storage) {}
        barrier.complete()
        XCTAssertTrue(barrier.admit())
    }

    @MainActor func testActualBaseElementStorageJoinAndSynchronousNotificationFIFO() async throws {
        #if arch(wasm32)
        let element = BaseElement()
        #else
        let element = BaseElement(.undefined)
        #endif
        var forwarded = 0
        var notifications: [String] = []
        element.onShutdown { _ in notifications.append("first") }
        element.storage[OwnerShutdownKey.self] = OwnerShutdownProbe { [weak element] in
            guard let element else { return }
            forwarded += 1
            do {
                try element.domEventOwner.checkAdmission(owner: element)
                XCTFail("DOM property admission must remain closed during Storage forwarding")
            } catch {
                XCTAssertEqual(error as? EventListenerRegistrationError, .ownerUnavailable)
            }
            if forwarded == 1 {
                element.onShutdown { _ in notifications.append("second") }
                element.shutdown()
                XCTAssertTrue(notifications.isEmpty, "joined request must wait for the leader")
            }
        }
        element.shutdown()
        XCTAssertEqual(forwarded, 1)
        XCTAssertEqual(notifications, ["first", "first", "second"])
        XCTAssertNoThrow(try element.domEventOwner.checkAdmission(owner: element))
        element.storage.clear()
    }

    @MainActor func testShutdownInsideNotificationDeliversBeforeNestedReturn() async {
        #if arch(wasm32)
        let element = BaseElement()
        #else
        let element = BaseElement(.undefined)
        #endif
        var nested = false
        var nestedDelivered = false
        element.onShutdown { element in
            if !nested {
                nested = true
                element.shutdown()
                XCTAssertTrue(nestedDelivered, "a completed nested epoch must notify before returning")
            } else {
                nestedDelivered = true
            }
        }
        element.shutdown()
        XCTAssertTrue(nestedDelivered)
    }

    @MainActor func testReentrantShutdownNotificationCursorPreservesFIFO() async {
        #if arch(wasm32)
        let element = BaseElement()
        #else
        let element = BaseElement(.undefined)
        #endif
        var starts: [String] = []
        var nested = false
        element.onShutdown { element in
            if !nested {
                starts.append("outer-first")
                nested = true
                element.onShutdown { _ in starts.append("nested-third") }
                element.shutdown()
                XCTAssertEqual(starts, ["outer-first", "second", "nested-first", "second", "nested-third"])
                starts.append("nested-returned")
            } else {
                starts.append("nested-first")
            }
        }
        element.onShutdown { _ in starts.append("second") }
        element.shutdown()
        XCTAssertEqual(starts, ["outer-first", "second", "nested-first", "second", "nested-third", "nested-returned"])
    }

    @MainActor func testActualOwnerSlotsAreDistinctAndClosedSlotDoesNotCascade() async {
        #if arch(wasm32)
        let first = BaseElement()
        let second = BaseElement()
        #else
        let first = BaseElement(.undefined)
        let second = BaseElement(.undefined)
        #endif
        XCTAssertTrue(first.eventListenerOwner === first.eventListenerOwner)
        XCTAssertTrue(first.domEventOwner === first.domEventOwner)
        XCTAssertFalse(first.eventListenerOwner === second.eventListenerOwner)
        XCTAssertFalse(first.domEventOwner === second.domEventOwner)
        XCTAssertNoThrow(try first.domEventOwner.checkAdmission(owner: first))
        XCTAssertThrowsError(try first.domEventOwner.checkAdmission(owner: second))
        first.domEventOwner.close()
        first.shutdown()
        XCTAssertThrowsError(try first.domEventOwner.checkAdmission(owner: first))
        #if arch(wasm32)
        let handle = try? first.listen("still-open") {}
        XCTAssertNotNil(handle)
        handle?.remove()
        #endif
    }

    #if !arch(wasm32)
    func testNativeXHRUploadWrapperIsCached() {
        let request = XMLHttpRequest()
        XCTAssertTrue(request.upload === request.upload)
        XCTAssertEqual(request.readyState, .unknown)

        let placeholder = request.upload
        request.jsValue = .undefined
        XCTAssertFalse(request.upload === placeholder)

        let requestObservingUpload = XMLHttpRequest(uploading: true)
        XCTAssertTrue(requestObservingUpload.upload === requestObservingUpload)
        XCTAssertEqual(requestObservingUpload.readyState, .unknown)
    }
    #endif

    #if arch(wasm32)
    func testAbortObservationPassesOneArrayArgumentAndObservesActualSourceAbort() throws {
        let controller = AbortController()
        let source = controller.signal.jsValue
        var calls = 0
        let observation = try AbortObservation(source: source) { calls += 1 }
        XCTAssertFalse(try observation.checkedDependentAborted())
        try observation.attach()
        XCTAssertEqual(calls, 0)
        controller.abort()
        XCTAssertTrue(try observation.checkedDependentAborted())
        XCTAssertEqual(calls, 1)
        controller.abort()
        XCTAssertEqual(calls, 1)
        observation.shutdown()
        observation.shutdown()
    }

    func testRepeatedPendingCancellationDefersCleanupUntilAttachmentReturns() throws {
        let rawTarget = JSObject.global["EventTarget"].function!.new().jsValue
        let target = NativeEventTarget(rawValue: rawTarget)
        let controller = AbortController()
        var targetRemoves = 0
        var calls = 0
        target.eventListenerOwner.setNativeOperationHook { boundary in
            switch boundary {
            case .afterTargetAdd:
                target.eventListenerOwner.removeMatching(owner: target, name: "pending-repeat", capture: false, group: false)
                target.eventListenerOwner.shutdown()
                target.eventListenerOwner.shutdown()
                XCTAssertEqual(targetRemoves, 0, "detach must wait until attachment has returned")
            case .afterTargetRemove:
                targetRemoves += 1
            default: break
            }
        }
        XCTAssertThrowsError(try target.listen("pending-repeat", options: .init(signal: controller.signal)) { calls += 1 }) { error in
            XCTAssertEqual(error as? EventListenerRegistrationError, .registrationCancelled)
        }
        target.eventListenerOwner.setNativeOperationHook(nil)
        XCTAssertEqual(targetRemoves, 1)
        let event = JSObject.global["Event"].function!.new("pending-repeat")
        _ = rawTarget.object!["dispatchEvent"].function!.callAsFunction(this: rawTarget.object!, event)
        XCTAssertEqual(calls, 0)
        let next = try target.listen("pending-repeat") { calls += 1 }
        _ = rawTarget.object!["dispatchEvent"].function!.callAsFunction(this: rawTarget.object!, event)
        XCTAssertEqual(calls, 1)
        next.remove()
    }

    func testReadystatechangeUsesCapturedRequestAfterWrapperMutation() throws {
        for uploading in [false, true] {
            let request = XMLHttpRequest(uploading: uploading)
            let original = request.jsValue.object!
            let replacement = JSObject.global["XMLHttpRequest"].function!.new()
            // Real native OPENED vs UNSENT; no request is sent. Register after
            // open() so its own readystatechange is not part of the oracle.
            try original["open"].function!.throws.callAsFunction(this: original, "GET", "/swifweb-lifetime-oracle", true)
            XCTAssertEqual(request.readyState, .opened)
            var observed: [ReadyState] = []
            request.onReadyStateChange { observed.append($0) }
            request.jsValue = replacement.jsValue
            XCTAssertEqual(request.readyState, .unsent)
            let event = JSObject.global["Event"].function!.new("readystatechange")
            _ = replacement["dispatchEvent"].function!.callAsFunction(this: replacement, event)
            XCTAssertTrue(observed.isEmpty)
            _ = original["dispatchEvent"].function!.callAsFunction(this: original, event)
            XCTAssertEqual(observed, [.opened])
        }

        let parent = XMLHttpRequest()
        let upload = parent.upload
        let originalUpload = upload.jsValue.object!
        var childStates: [ReadyState] = []
        upload.onReadyStateChange { childStates.append($0) }
        let event = JSObject.global["Event"].function!.new("readystatechange")
        _ = originalUpload["dispatchEvent"].function!.callAsFunction(this: originalUpload, event)
        XCTAssertEqual(childStates, [.unknown])
    }

    func testJavaScriptSnapshotDistinguishesAbsentMetadataFromThrownPrimitives() throws {
        let evaluate = JSObject.global["eval"].function!
        for (source, expected) in [("throw undefined", "undefined"), ("throw null", "null"), ("throw 'primitive'", "primitive")] {
            XCTAssertThrowsError(try evaluate.throws.callAsFunction(source)) { error in
                XCTAssertTrue(error is JSException)
                let snapshot = JavaScriptError.snapshot(error, stage: "fixture")
                XCTAssertEqual(snapshot.description, "fixture failed: " + expected)
                XCTAssertNil(snapshot.message)
                XCTAssertNil(snapshot.stack)
            }
        }
        for source in [
            "throw {}",
            "throw {message: null, stack: undefined}",
            "throw {get message() { throw 'getter' }, stack: {toString() { throw 'conversion' }}}"
        ] {
            XCTAssertThrowsError(try evaluate.throws.callAsFunction(source)) { error in
                XCTAssertTrue(error is JSException)
                let snapshot = JavaScriptError.snapshot(error, stage: "fixture")
                XCTAssertEqual(snapshot.description, "fixture failed: JavaScript object thrown; details unavailable")
                XCTAssertNil(snapshot.message)
                XCTAssertNil(snapshot.stack)
            }
        }
    }

    func testRetainedPoisonHoldsSharedDrainUntilActualRecovery() throws {
        // Both native slots, both proof boundaries and both epoch kinds.
        for terminal in [false, true] {
            for boundary in 0..<4 {
                let barrier = EventOwnerTeardownBarrier()
                let owner = EventListenerOwner(barrier: barrier)
                let rawTarget = JSObject.global["EventTarget"].function!.new().jsValue
                let target = NativeEventTarget(owner: owner, rawValue: rawTarget)
                let controller = AbortController()
                let handle = try target.listen("retained-drain", options: .init(signal: controller.signal)) {}
                var didBegin = false
                var terminalActions = 0
                var failureCount = 0
                owner.setNativeOperationHook { actual in
                    let matches: Bool
                    switch (boundary, actual) {
                    case (0, .beforeTargetRemove), (1, .afterTargetRemove),
                         (2, .beforeObserverRemove), (3, .afterObserverRemove): matches = true
                    default: matches = false
                    }
                    guard matches else { return }
                    if !didBegin {
                        didBegin = true
                        XCTAssertTrue(barrier.begin(terminal: terminal))
                        if terminal {
                            owner.close()
                            barrier.setTerminalAction { terminalActions += 1 }
                        } else {
                            owner.shutdown()
                        }
                        barrier.complete()
                    }
                    failureCount += 1
                    throw JavaScriptError(description: "retained drain fixture", message: nil, stack: nil)
                }
                guard case .retained = owner.attemptCleanupForTesting(handle) else {
                    return XCTFail("first failure must retain the entry")
                }
                XCTAssertTrue(barrier.isDraining)
                XCTAssertFalse(barrier.admit())
                XCTAssertEqual(terminalActions, 0)
                // A before-remove failure leaves an uncertain native slot. Retry
                // it once while still failing; it must not accumulate a new hold.
                if boundary == 0 || boundary == 2 {
                    guard case .retained = owner.attemptCleanupForTesting(handle) else {
                        return XCTFail("repeated native failure must retain the same hold")
                    }
                    XCTAssertEqual(failureCount, 2)
                    XCTAssertTrue(barrier.isDraining)
                    XCTAssertEqual(terminalActions, 0)
                }
                owner.setNativeOperationHook(nil)
                guard case .complete = owner.attemptCleanupForTesting(handle) else {
                    return XCTFail("recovery must use the actual cleanup transition")
                }
                XCTAssertFalse(barrier.isDraining)
                XCTAssertEqual(terminalActions, terminal ? 1 : 0)
                XCTAssertEqual(barrier.admit(), !terminal)
                if terminal {
                    XCTAssertThrowsError(try target.listen("closed") {}) { error in
                        XCTAssertEqual(error as? EventListenerRegistrationError, .ownerUnavailable)
                    }
                } else {
                    let next = try target.listen("reopened") {}
                    next.remove()
                }
                handle.remove()
                XCTAssertEqual(terminalActions, terminal ? 1 : 0)
            }
        }
    }

    func testFailedAddRollbackRetainsBothResourcesAndOriginalFailure() throws {
        for observerFailure in [false, true] {
            let raw = JSObject.global["EventTarget"].function!.new().jsValue
            let target = NativeEventTarget(rawValue: raw)
            let owner = target.eventListenerOwner
            let controller = AbortController()
            let receipt = EventListenerOwner.LifecycleReceipt()
            owner.setLifecycleReceipt(receipt)
            owner.setNativeOperationHook { boundary in
                switch boundary {
                case .afterObserverAdd:
                    target.removeEventListener("failed-add")
                    throw JavaScriptError(description: "original attachment failure", message: nil, stack: nil)
                case .beforeTargetRemove where !observerFailure, .beforeObserverRemove where observerFailure:
                    throw JavaScriptError(description: "controlled rollback failure", message: nil, stack: nil)
                default: break
                }
            }
            let result = try owner.addForTesting(owner: target, receiver: raw, name: "failed-add",
                                                 options: .init(signal: controller.signal)) { _ in XCTFail("pending registration dispatched") }
            guard case let .retained(handle, diagnostic) = result else {
                return XCTFail("actual failed-add rollback must retain its exact transaction")
            }
            XCTAssertTrue(diagnostic.contains("original attachment failure"))
            XCTAssertTrue(diagnostic.contains("controlled rollback failure"))
            XCTAssertEqual(receipt.targetAllocations, 1)
            XCTAssertEqual(receipt.observerAllocations, 1)
            XCTAssertEqual(receipt.targetReleases, 0)
            XCTAssertEqual(receipt.observerReleases, 0)
            owner.setNativeOperationHook(nil)
            guard case .complete = owner.attemptCleanupForTesting(handle) else {
                return XCTFail("exact retained registration must recover through production cleanup")
            }
            handle.remove()
            XCTAssertEqual(receipt.targetReleases, 1)
            XCTAssertEqual(receipt.observerReleases, 1)
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            XCTAssertEqual(receipt.manualTargetReleases, 1)
            XCTAssertEqual(receipt.manualObserverReleases, 1)
            #else
            XCTAssertEqual(receipt.manualTargetReleases, 0)
            XCTAssertEqual(receipt.manualObserverReleases, 0)
            #endif
        }
    }

    func testMultiplePoisonedEntriesKeepIndependentHoldsAndExactReleaseCounts() throws {
        let barrier = EventOwnerTeardownBarrier()
        let owner = EventListenerOwner(barrier: barrier)
        let target = NativeEventTarget(owner: owner, rawValue: JSObject.global["EventTarget"].function!.new().jsValue)
        let controller = AbortController()
        let receipt = EventListenerOwner.LifecycleReceipt()
        owner.setLifecycleReceipt(receipt)
        let first = try target.listen("poison-one", options: .init(signal: controller.signal)) {}
        let second = try target.listen("poison-two", options: .init(signal: controller.signal)) {}
        owner.setNativeOperationHook { boundary in
            if case .beforeTargetRemove = boundary {
                throw JavaScriptError(description: "controlled target detach failure", message: nil, stack: nil)
            }
        }
        guard case .retained = owner.attemptCleanupForTesting(first),
              case .retained = owner.attemptCleanupForTesting(second) else {
            return XCTFail("each fixture transaction must keep its own hold")
        }
        XCTAssertTrue(barrier.begin())
        barrier.complete()
        XCTAssertTrue(barrier.isDraining)
        XCTAssertEqual(receipt.targetAllocations, 2)
        XCTAssertEqual(receipt.observerAllocations, 2)
        XCTAssertEqual(receipt.targetReleases, 0)
        XCTAssertEqual(receipt.observerReleases, 0)
        owner.setNativeOperationHook(nil)
        guard case .complete = owner.attemptCleanupForTesting(first) else { return XCTFail("first recovery") }
        XCTAssertTrue(barrier.isDraining)
        XCTAssertEqual(receipt.targetReleases, 1)
        XCTAssertEqual(receipt.observerReleases, 1)
        guard case .complete = owner.attemptCleanupForTesting(second) else { return XCTFail("second recovery") }
        XCTAssertTrue(barrier.admit())
        XCTAssertEqual(receipt.targetReleases, 2)
        XCTAssertEqual(receipt.observerReleases, 2)
        #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
        XCTAssertEqual(receipt.manualTargetReleases, 2)
        XCTAssertEqual(receipt.manualObserverReleases, 2)
        #else
        XCTAssertEqual(receipt.manualTargetReleases, 0)
        XCTAssertEqual(receipt.manualObserverReleases, 0)
        #endif
    }

    func testOriginalSourceRemovesTargetBeforeSourceAbortDispatch() throws {
        let target = NativeEventTarget(rawValue: JSObject.global["EventTarget"].function!.new().jsValue)
        let controller = AbortController()
        let source = NativeEventTarget(rawValue: controller.signal.jsValue)
        var targetCalls = 0
        var sourceCalls = 0
        let sourceHandle = try source.listen("abort") {
            sourceCalls += 1
            let event = JSObject.global["Event"].function!.new("source-order")
            let receiver = target.jsValue.object!
            _ = receiver["dispatchEvent"].function!.callAsFunction(this: receiver, event)
        }
        let receipt = EventListenerOwner.LifecycleReceipt()
        target.eventListenerOwner.setLifecycleReceipt(receipt)
        let handle = try target.listen("source-order", options: .init(signal: controller.signal)) { targetCalls += 1 }
        controller.abort()
        XCTAssertEqual(sourceCalls, 1)
        XCTAssertEqual(targetCalls, 0)
        XCTAssertEqual(receipt.targetReleases, 1)
        XCTAssertEqual(receipt.observerReleases, 1)
        handle.remove()
        sourceHandle.remove()
    }

    func testPendingNativeOnceIsConsumedWithoutPrematureUserDispatch() throws {
        let target = NativeEventTarget(rawValue: JSObject.global["EventTarget"].function!.new().jsValue)
        let owner = target.eventListenerOwner
        let receipt = EventListenerOwner.LifecycleReceipt()
        owner.setLifecycleReceipt(receipt)
        var calls = 0
        owner.setNativeOperationHook { boundary in
            if case .afterTargetAdd = boundary {
                let receiver = target.jsValue.object!
                let event = JSObject.global["Event"].function!.new("pending-once")
                _ = receiver["dispatchEvent"].function!.callAsFunction(this: receiver, event)
                XCTAssertEqual(calls, 0)
            }
        }
        let handle = try target.listen("pending-once", options: .init(once: true)) { calls += 1 }
        owner.setNativeOperationHook(nil)
        XCTAssertEqual(receipt.targetReleases, 1)
        XCTAssertEqual(calls, 0)
        handle.remove()
        XCTAssertEqual(receipt.targetReleases, 1)
    }

    @MainActor func testActualElementCrossSlotARCRejectsBothAdmissions() async throws {
        let element = Div()
        var sentinelCalls = 0
        func makeSentinel() -> OwnerCaptureSentinel {
            OwnerCaptureSentinel { [weak element] in
                guard let element else { return }
                sentinelCalls += 1
                do {
                    let unexpected = try element.listen("blocked-generic") {}
                    unexpected.remove()
                    XCTFail("generic admission during ARC cleanup must fail")
                } catch {
                    XCTAssertEqual(error as? EventListenerRegistrationError, .ownerUnavailable)
                }
                do {
                    try element.domEventOwner.checkAdmission(owner: element)
                    XCTFail("property admission during ARC cleanup must fail")
                } catch {
                    XCTAssertEqual(error as? EventListenerRegistrationError, .ownerUnavailable)
                }
            }
        }
        var typed: OwnerCaptureSentinel? = makeSentinel()
        element.onClick { [held = typed!] in _ = held }
        typed = nil
        var generic: OwnerCaptureSentinel? = makeSentinel()
        let handle = try element.listen("click") { [held = generic!] in _ = held }
        generic = nil
        element.shutdown()
        XCTAssertEqual(sentinelCalls, 2)
        handle.remove()
        var newCalls = 0
        element.onClick { newCalls += 1 }
        let newHandle = try element.listen("click") { newCalls += 1 }
        let receiver = element.domElement.object!
        let event = JSObject.global["MouseEvent"].function!.new("click")
        _ = receiver["dispatchEvent"].function!.callAsFunction(this: receiver, event)
        XCTAssertEqual(newCalls, 2)
        newHandle.remove()
        element.shutdown()
    }

    @MainActor func testActualElementPendingPropertyCancellationAndDeferredNotification() async throws {
        let element = BaseElement()
        let slot = element.domEventOwner
        var forwarded = 0
        var notified = 0
        element.storage[OwnerShutdownKey.self] = OwnerShutdownProbe { forwarded += 1 }
        element.onShutdown { _ in notified += 1 }
        var didRequest = false
        slot.setNativeOperationHook { boundary in
            if case .afterPropertySet = boundary, !didRequest {
                didRequest = true
                element.shutdown()
                element.shutdown()
                XCTAssertEqual(forwarded, 1)
                XCTAssertEqual(notified, 0)
                XCTAssertThrowsError(try slot.checkAdmission(owner: element))
                XCTAssertThrowsError(try element.listen("blocked-during-install") {})
            }
        }
        XCTAssertThrowsError(try slot.installForTesting(owner: element, property: "onchange", receiver: element.domElement) { _ in
            XCTFail("pending property dispatched")
        }) { error in
            XCTAssertEqual(error as? EventListenerRegistrationError, .registrationCancelled)
        }
        slot.setNativeOperationHook(nil)
        XCTAssertEqual(forwarded, 1)
        XCTAssertNoThrow(try slot.checkAdmission(owner: element))
        for _ in 0..<32 {
            if notified == 2 { break }
            await Task.yield()
        }
        XCTAssertEqual(notified, 2)
        element.storage.clear()
    }

    @MainActor func testDOMRetirementPreservesExternalReplacementDuringSetBoundary() async throws {
        let element = BaseElement()
        let slot = element.domEventOwner
        let receiver = element.domElement.object!
        let external = JSObject.global["Function"].function!.new("return undefined;")
        try slot.installForTesting(owner: element, property: "onchange", receiver: element.domElement) { _ in }
        var replaced = false
        slot.setNativeOperationHook { boundary in
            if case .beforePropertySet = boundary, !replaced {
                replaced = true
                receiver["onchange"] = external.jsValue
            }
        }
        slot.shutdown()
        slot.setNativeOperationHook(nil)
        let object = JSObject.global["Object"].function!
        XCTAssertTrue(object["is"].function!.callAsFunction(receiver["onchange"], external).boolean == true)
        receiver["onchange"] = .null
    }

    func testActualWorkerPendingErrorInstallTerminatesAndRetiresBothOwners() throws {
        let blob = JSObject.global["Blob"].function!.new([""].jsValue)
        let urlConstructor = JSObject.global["URL"].function!
        let url = urlConstructor["createObjectURL"].function!.callAsFunction(this: urlConstructor, blob)
        defer { _ = urlConstructor["revokeObjectURL"].function!.callAsFunction(this: urlConstructor, url) }
        let native = try JSObject.global["Worker"].function!.throws.new(url)
        let propertyReceipt = Worker.PropertyLifecycleReceipt()
        let worker = Worker(native.jsValue, lifecycleReceipt: propertyReceipt)
        XCTAssertEqual(propertyReceipt.allocations, 2)
        let handle = try worker.listen("message") { XCTFail("closed worker listener dispatched") }
        let errorOwner = worker.workerErrorOwner
        let errorReceipt = WorkerErrorOwner.LifecycleReceipt()
        errorOwner.setLifecycleReceipt(errorReceipt)
        var requested = false
        errorOwner.setNativeOperationHook { boundary in
            if case .afterPropertySet = boundary, !requested {
                requested = true
                worker.terminate()
                XCTAssertTrue(worker.isTerminated)
                XCTAssertThrowsError(try worker.checkMessageAdmission())
                XCTAssertThrowsError(try worker.listen("blocked") {})
            }
        }
        XCTAssertThrowsError(try errorOwner.setChecked(owner: worker, worker.jsValue) { XCTFail("pending error handler dispatched") }) { error in
            XCTAssertEqual(error as? EventListenerRegistrationError, .registrationCancelled)
        }
        errorOwner.setNativeOperationHook(nil)
        worker.terminate()
        handle.remove()
        XCTAssertTrue(worker.isTerminated)
        XCTAssertTrue(native["onerror"].isNull)
        XCTAssertTrue(native["onmessage"].isNull)
        XCTAssertEqual(propertyReceipt.releases, 2)
        XCTAssertEqual(errorReceipt.allocations, 1)
        XCTAssertEqual(errorReceipt.releases, 1)
        #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
        XCTAssertEqual(propertyReceipt.manualReleases, 2)
        XCTAssertEqual(errorReceipt.manualReleases, 1)
        #else
        XCTAssertEqual(propertyReceipt.manualReleases, 0)
        XCTAssertEqual(errorReceipt.manualReleases, 0)
        #endif
        XCTAssertThrowsError(try worker.checkMessageAdmission())
    }

    @MainActor func testDOMPropertyRetainedFailureHoldsActualWrapperUntilSafeRecovery() async throws {
        let element = BaseElement()
        let slot = element.domEventOwner
        let receipt = DOMEventOwner.LifecycleReceipt()
        slot.setLifecycleReceipt(receipt)
        try slot.installForTesting(owner: element, property: "onchange", receiver: element.domElement) { _ in }
        var requested = false
        var notified = 0
        element.onShutdown { _ in notified += 1 }
        slot.setNativeOperationHook { boundary in
            if case .beforePropertySet = boundary {
                if !requested {
                    requested = true
                    element.shutdown()
                }
                throw JavaScriptError(description: "controlled property detach failure", message: nil, stack: nil)
            }
        }
        guard case .retained = slot.attemptCleanupForTesting(property: "onchange") else {
            return XCTFail("property must remain retained")
        }
        XCTAssertEqual(receipt.allocations, 1)
        XCTAssertEqual(receipt.releases, 0)
        XCTAssertEqual(notified, 0)
        XCTAssertThrowsError(try element.listen("held-by-property") {})
        slot.setNativeOperationHook(nil)
        guard case .detached = slot.attemptCleanupForTesting(property: "onchange") else {
            return XCTFail("property fixture must restore proven detach")
        }
        XCTAssertEqual(receipt.releases, 1)
        #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
        XCTAssertEqual(receipt.manualReleases, 1)
        #else
        XCTAssertEqual(receipt.manualReleases, 0)
        #endif
        for _ in 0..<32 {
            if notified == 1 { break }
            await Task.yield()
        }
        XCTAssertEqual(notified, 1)
        let handle = try element.listen("reopened") {}
        handle.remove()
    }

    @MainActor func testReentrantDOMDrainPreservesOtherGenerationRetainedHold() async throws {
        for properties in [["onchange", "oninput"], ["oninput", "onchange"]] {
            let element = BaseElement()
            let slot = element.domEventOwner
            let receipt = DOMEventOwner.LifecycleReceipt()
            slot.setLifecycleReceipt(receipt)
            for property in properties {
                try slot.installForTesting(owner: element, property: property, receiver: element.domElement) { _ in }
            }
            var notifications = 0
            element.onShutdown { _ in notifications += 1 }
            var injected = false
            var injecting = false
            var retainedProperty: String?
            slot.setNativeOperationHook { boundary in
                guard case .beforePropertySet = boundary else { return }
                if injecting {
                    throw JavaScriptError(description: "controlled second generation detach failure", message: nil, stack: nil)
                }
                guard !injected else { return }
                injected = true
                injecting = true
                defer { injecting = false }
                // Dictionary traversal order is unspecified. One generation is
                // in its actual cleanup frame; the other must retain its hold.
                for property in properties {
                    switch slot.attemptCleanupForTesting(property: property) {
                    case .deferred: continue
                    case .retained: retainedProperty = property
                    case .detached: XCTFail("second live generation unexpectedly detached")
                    }
                    if retainedProperty != nil { break }
                }
            }
            element.shutdown()
            slot.setNativeOperationHook(nil)
            XCTAssertTrue(injected)
            XCTAssertNotNil(retainedProperty)
            XCTAssertEqual(receipt.allocations, 2)
            XCTAssertEqual(receipt.releases, 1, "outer drain must not retire the retained generation")
            XCTAssertEqual(notifications, 0)
            XCTAssertThrowsError(try slot.checkAdmission(owner: element))
            XCTAssertThrowsError(try element.listen("held-by-second-generation") {})
            // Explicit recovery owns the persistent hold; clean up every
            // remaining property even if the earlier oracle failed.
            for property in properties {
                guard case .detached = slot.attemptCleanupForTesting(property: property) else {
                    return XCTFail("fixture recovery must prove detach")
                }
            }
            XCTAssertEqual(receipt.releases, 2)
            #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
            XCTAssertEqual(receipt.manualReleases, 2)
            #else
            XCTAssertEqual(receipt.manualReleases, 0)
            #endif
            for _ in 0..<32 {
                if notifications == 1 { break }
                await Task.yield()
            }
            XCTAssertEqual(notifications, 1)
            XCTAssertNoThrow(try slot.checkAdmission(owner: element))
            let next = try element.listen("reopened-after-last-hold") {}
            next.remove()
        }
    }

    func testActualWorkerInitialPropertyCancellationAtEverySetBoundary() throws {
        for afterSet in [false, true] {
            for position in 1...4 {
                let blob = JSObject.global["Blob"].function!.new([""].jsValue)
                let urlConstructor = JSObject.global["URL"].function!
                let url = urlConstructor["createObjectURL"].function!.callAsFunction(this: urlConstructor, blob)
                defer { _ = urlConstructor["revokeObjectURL"].function!.callAsFunction(this: urlConstructor, url) }
                let native = try JSObject.global["Worker"].function!.throws.new(url)
                let receipt = Worker.PropertyLifecycleReceipt()
                var boundaries = 0
                var cancelled = false
                let worker = Worker(native.jsValue, lifecycleReceipt: receipt, installationHook: { worker, boundary in
                    guard !cancelled else { return }
                    switch (afterSet, boundary) {
                    case (false, .beforeSet), (true, .afterSet): boundaries += 1
                    default: return
                    }
                    guard boundaries == position else { return }
                    cancelled = true
                    worker.terminate()
                    XCTAssertTrue(worker.isTerminated)
                    XCTAssertEqual(receipt.releases, 0, "installation frame still holds callbacks")
                })
                XCTAssertTrue(cancelled)
                XCTAssertEqual(boundaries, position)
                XCTAssertTrue(worker.isTerminated)
                XCTAssertEqual(receipt.allocations, 2)
                XCTAssertEqual(receipt.releases, 2)
                #if JAVASCRIPTKIT_WITHOUT_WEAKREFS
                XCTAssertEqual(receipt.manualReleases, 2)
                #else
                XCTAssertEqual(receipt.manualReleases, 0)
                #endif
                for property in ["onmessage", "onmessageerror", "onrejectionhandled", "onunhandledrejection"] {
                    let value = native[property]
                    XCTAssertTrue(value.isNull || value.isUndefined, "owned callback survived: \(property)")
                }
                worker.terminate()
                XCTAssertEqual(receipt.releases, 2)
            }
        }
    }

    func testXHRCacheEvictionPublishesCoherentStateBeforeHandlerARC() {
        let parent = XMLHttpRequest()
        let replacement = XMLHttpRequest()
        let newest = XMLHttpRequest()
        var calls = 0
        weak var oldChild: XMLHttpRequest?
        var sentinel: OwnerCaptureSentinel? = OwnerCaptureSentinel { [weak parent] in
            guard let parent else { return }
            calls += 1
            XCTAssertEqual(parent.jsValue, replacement.jsValue)
            _ = parent.upload
            parent.jsValue = newest.jsValue
            _ = parent.upload
        }
        do {
            let child = parent.upload
            oldChild = child
            child.onProgress { [held = sentinel!] _ in _ = held }
        }
        sentinel = nil
        parent.jsValue = replacement.jsValue
        XCTAssertNil(oldChild)
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(parent.jsValue, newest.jsValue)
        XCTAssertTrue(parent.upload === parent.upload)
    }

    func testXHRUploadCacheEvictionAndRetainedChildRemainIndependent() throws {
        var parent: XMLHttpRequest? = XMLHttpRequest()
        weak var parentWitness = parent
        let child = parent!.upload
        let childReceiver = child.jsValue.object!
        XCTAssertTrue(parent!.upload === child)
        parent!.jsValue = parent!.jsValue
        XCTAssertTrue(parent!.upload === child)
        var calls = 0
        child.onProgress { _ in calls += 1 }
        let replacement = XMLHttpRequest()
        parent!.jsValue = replacement.jsValue
        XCTAssertFalse(parent!.upload === child)
        parent = nil
        XCTAssertNil(parentWitness)
        let event = JSObject.global["ProgressEvent"].function!.new("progress")
        _ = childReceiver["dispatchEvent"].function!.callAsFunction(this: childReceiver, event)
        XCTAssertEqual(calls, 1)
        child.eventListenerOwner.close()
        _ = childReceiver["dispatchEvent"].function!.callAsFunction(this: childReceiver, event)
        XCTAssertEqual(calls, 1)
    }

    func testXHRAllSevenTypedFamiliesUseNativeRoleReceiver() throws {
        for uploading in [false, true] {
            let request = XMLHttpRequest(uploading: uploading)
            let rawRequest = request.jsValue.object!
            let upload = rawRequest["upload"].object!
            let receiver = uploading ? upload : rawRequest
            let other = uploading ? rawRequest : upload
            var observed: [String] = []
            request.onAbort { (_: JSValue) in observed.append("abort") }
            request.onError { (_: JSValue) in observed.append("error") }
            request.onLoad { (_: ProgressEvent) in observed.append("load") }
            request.onLoadStart { (_: ProgressEvent) in observed.append("loadstart") }
            request.onProgress { _ in observed.append("progress") }
            request.onTimeout { (_: JSValue) in observed.append("timeout") }
            request.onLoadEnd { (_: JSValue) in observed.append("loadend") }
            let names = ["abort", "error", "load", "loadstart", "progress", "timeout", "loadend"]
            for (index, name) in names.enumerated() {
                let event = JSObject.global["ProgressEvent"].function!.new(name)
                _ = other["dispatchEvent"].function!.callAsFunction(this: other, event)
                XCTAssertEqual(observed, Array(names.prefix(index)), "wrong receiver must not dispatch \(name)")
                _ = receiver["dispatchEvent"].function!.callAsFunction(this: receiver, event)
                XCTAssertEqual(observed, Array(names.prefix(index + 1)), "correct receiver must dispatch \(name) once")
            }
            XCTAssertEqual(observed, names)
            var genericCalls = 0
            let handle = try request.listen("progress") { genericCalls += 1 }
            let event = JSObject.global["ProgressEvent"].function!.new("progress")
            _ = upload["dispatchEvent"].function!.callAsFunction(this: upload, event)
            XCTAssertEqual(genericCalls, 0, "generic listener must not use upload receiver")
            _ = rawRequest["dispatchEvent"].function!.callAsFunction(this: rawRequest, event)
            XCTAssertEqual(genericCalls, 1)
            handle.remove()
        }
    }

    func testOriginalAttachFailureWinsOverReentrantExplicitRemoval() {
        let rawTarget = JSObject.global["EventTarget"].function!.new().jsValue
        let target = NativeEventTarget(rawValue: rawTarget)
        target.eventListenerOwner.setNativeOperationHook { boundary in
            if case .afterTargetAdd = boundary {
                target.eventListenerOwner.removeMatching(owner: target, name: "attach-failure", capture: false, group: false)
                throw JavaScriptError(description: "fixture original attach failure", message: nil, stack: nil)
            }
        }

        XCTAssertThrowsError(try target.listen("attach-failure") { _ in }) { error in
            guard let error = error as? JavaScriptError else {
                return XCTFail("Expected the original attach failure, got \(error)")
            }
            XCTAssertTrue(error.description.contains("fixture original attach failure"))
        }
        target.eventListenerOwner.setNativeOperationHook(nil)
    }

    func testAbortDuringObserverAttachDoesNotCommitRegistration() throws {
        let rawTarget = JSObject.global["EventTarget"].function!.new().jsValue
        let target = NativeEventTarget(rawValue: rawTarget)
        let controller = AbortController()
        var calls = 0
        target.eventListenerOwner.setNativeOperationHook { boundary in
            if case .beforeObserverAdd = boundary { controller.abort() }
        }

        let registration = try target.listen("pending-abort", options: .init(signal: controller.signal)) { _ in
            calls += 1
        }
        target.eventListenerOwner.setNativeOperationHook(nil)
        let event = JSObject.global["Event"].function!.new("pending-abort")
        _ = rawTarget.object!["dispatchEvent"].function!.callAsFunction(this: rawTarget.object!, event)
        registration.remove()
        XCTAssertEqual(calls, 0)
    }

    func testPoisonedTargetDetachRetainsTransactionUntilFixtureRecovery() throws {
        let rawTarget = JSObject.global["EventTarget"].function!.new().jsValue
        let target = NativeEventTarget(rawValue: rawTarget)
        let controller = AbortController()
        var calls = 0
        let handle = try target.listen("lifetime", options: .init(signal: controller.signal)) { calls += 1 }

        target.eventListenerOwner.setNativeOperationHook { boundary in
            if case .beforeTargetRemove = boundary { throw JavaScriptError(description: "fixture target detach failure", message: nil, stack: nil) }
        }
        guard case .retained = target.eventListenerOwner.attemptCleanupForTesting(handle) else {
            return XCTFail("expected retained poisoned entry after the controlled detach failure")
        }
        let event = JSObject.global["Event"].function!.new("lifetime")
        _ = rawTarget.object!["dispatchEvent"].function!.callAsFunction(this: rawTarget.object!, event)
        XCTAssertEqual(calls, 0, "poisoned callback must fail closed while its bridge remains retained")

        target.eventListenerOwner.setNativeOperationHook(nil)
        guard case .complete = target.eventListenerOwner.attemptCleanupForTesting(handle) else {
            return XCTFail("fixture recovery must use the production cleanup transition")
        }
        handle.remove()
        XCTAssertEqual(calls, 0)
    }

    func testObserverDetachFailureRetainsBothTransactionCallbacksUntilRecovery() throws {
        let rawTarget = JSObject.global["EventTarget"].function!.new().jsValue
        let target = NativeEventTarget(rawValue: rawTarget)
        let controller = AbortController()
        var calls = 0
        target.eventListenerOwner.setNativeOperationHook { boundary in
            if case .beforeObserverRemove = boundary { throw JavaScriptError(description: "fixture observer detach failure", message: nil, stack: nil) }
        }
        let handle = try target.listen("observer-lifetime", options: .init(signal: controller.signal)) { calls += 1 }
        guard case .retained = target.eventListenerOwner.attemptCleanupForTesting(handle) else {
            return XCTFail("expected retained entry after the observer detach failure")
        }
        let event = JSObject.global["Event"].function!.new("observer-lifetime")
        _ = rawTarget.object!["dispatchEvent"].function!.callAsFunction(this: rawTarget.object!, event)
        XCTAssertEqual(calls, 0)

        target.eventListenerOwner.setNativeOperationHook(nil)
        guard case .complete = target.eventListenerOwner.attemptCleanupForTesting(handle) else {
            return XCTFail("fixture recovery must use the production cleanup transition")
        }
        handle.remove()
        XCTAssertEqual(calls, 0)
    }
    #endif
}
