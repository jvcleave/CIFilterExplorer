//
//  FilterVector.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import Foundation
import CoreImage
import SwiftUI

public struct CIFilterVector {
    public var key: String         // actual input key (e.g. "inputCenter")
    public var name: String        // display name (e.g. "Center")
    public var vector: CIVector
    public var filter: CIFilter
}
