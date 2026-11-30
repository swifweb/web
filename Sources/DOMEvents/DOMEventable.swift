import JavaScriptKit

@MainActor public protocol DOMEventable: Storageable {
    /// A stable, unique property-listener slot for this wrapper. Custom conformers keep it for
    /// the wrapper's lifetime and tear it down on the owning JavaScript realm.
    var domEventOwner: DOMEventOwner { get }
    #if arch(wasm32)
    var domElement: JSValue { get set }
    #endif
}

extension DOMEventable {
    @discardableResult
    func setDOMHandlerIfNeeded(_ key: String, _ container: AnyContainer) -> Self {
        #if arch(wasm32)
        domEventOwner.install(owner: self, key: key, candidate: container, receiver: domElementForEvents)
        #endif
        return self
    }

    #if arch(wasm32)
    private var domElementForEvents: JSValue { domElement }
    #else
    private var domElementForEvents: JSValue { .undefined }
    #endif

    func callFunction(_ name: String, this: Bool = true, args: WebJSValue...) {
        #if arch(wasm32)
        if this {
            domElement[dynamicMember: name].function?.callAsFunction(optionalThis: domElement.object, arguments: args.map { $0.webValue })
        }
        #endif
    }
}
