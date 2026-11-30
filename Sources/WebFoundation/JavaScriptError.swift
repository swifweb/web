import JavaScriptKit

/// Opt-in for known local bridge contract errors with safe, explicit text.
/// Arbitrary Swift errors and JavaScript values are not formatted through this path.
package protocol BridgeContractDiagnostic: Error, CustomStringConvertible {}

/// A Swift error that snapshots transferable details from a rejected JavaScript
/// value or a JavaScript-backed bridge failure.
///
/// JavaScript values are bound to their owning execution context and are not
/// retained by this error. Textual failure details are captured while the
/// JavaScript value is still being accessed in that context.
public struct JavaScriptError: Error, CustomStringConvertible {
    public let description: String
    public let message: String?
    public let stack: String?

    package init(_ jsValue: JSValue) {
        if let error = JSError(from: jsValue) {
            self.description = error.description
            self.message = error.message
            self.stack = error.stack
        } else {
            self.description = String(describing: jsValue)
            self.message = nil
            self.stack = nil
        }
    }

    package init(message: String) {
        self.init(JSError(message: message).jsValue)
    }

    package init(description: String, message: String?, stack: String?) {
        self.description = description
        self.message = message
        self.stack = stack
    }

    /// Captures a bridge failure without retaining or interpolating its thrown JavaScript value.
    package static func snapshot(_ error: Error, stage: String) -> JavaScriptError {
        if let existing = error as? JavaScriptError {
            return JavaScriptError(
                description: "\(stage): \(existing.description)",
                message: existing.message,
                stack: existing.stack
            )
        }
        if let contract = error as? any BridgeContractDiagnostic {
            return JavaScriptError(description: "\(stage): \(contract.description)", message: nil, stack: nil)
        }
        guard let exception = error as? JSException else {
            return JavaScriptError(description: "\(stage) failed; details unavailable", message: nil, stack: nil)
        }
        #if arch(wasm32)
        let value = exception.thrownValue
        var message: String?
        var stack: String?
        if let receiver = value.object ?? value.function.map({ $0 as JSObject }),
           let reflect = JSObject.global["Reflect"].object,
           let get = reflect["get"].function {
            if let raw = try? get.throws.callAsFunction(this: reflect, receiver, "message", receiver) {
                message = Self.optionalMetadataString(raw)
            }
            if let raw = try? get.throws.callAsFunction(this: reflect, receiver, "stack", receiver) {
                stack = Self.optionalMetadataString(raw)
            }
        }
        let fallback: String?
        if value.object != nil || value.function != nil {
            fallback = "JavaScript object thrown; details unavailable"
        } else {
            fallback = Self.safeString(value)
        }
        let detail = message ?? fallback ?? "details unavailable"
        return JavaScriptError(description: "\(stage) failed: \(detail)", message: message, stack: stack)
        #else
        return JavaScriptError(description: "\(stage) failed; JavaScript details unavailable", message: nil, stack: nil)
        #endif
    }

    #if arch(wasm32)
    private static func optionalMetadataString(_ value: JSValue) -> String? {
        guard !value.isUndefined, !value.isNull else { return nil }
        return safeString(value)
    }

    private static func safeString(_ value: JSValue) -> String? {
        guard let stringify = JSObject.global["String"].function else { return nil }
        return try? stringify.throws.callAsFunction(value).string
    }
    #endif
}
