//
//  URLConformable.swift
//  
//
//  Created by Mihael Isaev on 18.12.2020.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import JavaScriptKit

public protocol URLConformable: ConvertibleToJSValue {
    var stringValue: String { get }
}

extension URLConformable {
	public var jsValue: JSValue { stringValue.jsValue }
}

extension String: URLConformable {
    public var stringValue: String { self }
}

extension URL: URLConformable {
	public var stringValue: String { self.absoluteString }
}

extension Optional: URLConformable where Wrapped: URLConformable {
    public var stringValue: String { self?.stringValue ?? "" }
}
