import JavaScriptKit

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
}
