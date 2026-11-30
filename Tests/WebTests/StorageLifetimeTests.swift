import XCTest
@testable import Web

private enum LifetimeKey: StorageKey {
    typealias Value = LifetimeValue
}

private final class LifetimeValue: AnyStorageValue {
    private let body: () -> Void
    init(_ body: @escaping () -> Void = {}) { self.body = body }
    func shutdown() { body() }
}

final class StorageLifetimeTests: XCTestCase {
    func testNestedValuesForwardFromEveryShutdownSnapshot() {
        var calls: [String] = []
        var storage = Storage()
        storage[LifetimeKey.self] = LifetimeValue { calls.append("nested") }

        storage.shutdown()
        storage.shutdown()

        XCTAssertEqual(calls, ["nested", "nested"])
    }

    func testCopiesRetainOrdinaryShallowReferenceSemantics() {
        var calls = 0
        var first = Storage()
        first[LifetimeKey.self] = LifetimeValue { calls += 1 }
        let second = first

        second.shutdown()
        XCTAssertEqual(calls, 1)
        first.shutdown()
        XCTAssertEqual(calls, 2)
    }

    func testReplacementNilAndClearDoNotShutdownStoredValues() {
        var calls = 0
        var storage = Storage()
        storage[LifetimeKey.self] = LifetimeValue { calls += 1 }
        storage[LifetimeKey.self] = LifetimeValue { calls += 10 }
        XCTAssertEqual(calls, 0)
        storage[LifetimeKey.self] = nil
        XCTAssertEqual(calls, 0)
        storage[LifetimeKey.self] = LifetimeValue { calls += 100 }
        storage.clear()
        XCTAssertEqual(calls, 0)
    }

    func testReentrantMutationDoesNotInvalidateShutdownTraversal() {
        var nestedCalls = 0
        let owner = StorageOwner()
        owner.storage[LifetimeKey.self] = LifetimeValue {
            owner.storage[SecondLifetimeKey.self] = LifetimeValue { nestedCalls += 1 }
        }

        owner.storage.shutdown()

        XCTAssertEqual(nestedCalls, 0)
        XCTAssertTrue(owner.storage.contains(SecondLifetimeKey.self))
    }
}

private enum SecondLifetimeKey: StorageKey {
    typealias Value = LifetimeValue
}

private final class StorageOwner {
    var storage = Storage()
}
