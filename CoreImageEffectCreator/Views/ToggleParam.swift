//
//  ToggleParam.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import Foundation
import SwiftUICore
import SwiftUI


class ToggleParam: ObservableObject, Identifiable
{
    let id: String
    let key: String
    let label: String
    let description: String?

    @Published var isOn: Bool
    {
        didSet
        {
            update(isOn)
        }
    }

    private let update: (Bool) -> Void

    init(key: String, attribute: [String: Any], currentValue: Bool, update: @escaping (Bool) -> Void)
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        isOn = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}

struct ToggleParamView: View
{
    @ObservedObject var toggle: ToggleParam
    
    var body: some View
    {
        Toggle(toggle.label, isOn: $toggle.isOn)
    }
}
