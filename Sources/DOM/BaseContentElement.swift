//
//  BaseContentElement.swift
//  DOM
//
//  Created by Mihael Isaev on 19.12.2020.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import JavaScriptKit

open class BaseContentElement: BaseElement, @MainActor _BaseContentElementable {
    required public init() {
        super.init()
    }
    
    public convenience init (in document: Document) {
        self.init(document.createElement(Self.name))
    }
    
    public override init(_ domElement: JSValue?) {
        super.init(domElement)
    }
    
    open override func postInit() {
        super.postInit()
        buildUI()
        postBuildUI()
    }
    
    @DOM open var body: DOM.Content { DOM.none }
    
    open func buildUI() {}
    
    var __innerText: String = ""
}
