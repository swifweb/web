//
//  BaseActiveElement.swift
//  DOM
//
//  Created by Mihael Isaev on 18.12.2020.
//

import FoundationEssentials
import JavaScriptKit

open class BaseActiveElement: BaseContentElement, @MainActor DOMEventsActiveScope {}
