//
//  SliderParam.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import Foundation
import SwiftUICore
import SwiftUI


class SliderParam: ObservableObject, Identifiable
{
    let id: String
    let key: String
    let min: Float
    let max: Float
    let defaultValue: Float
    let label: String
    let description: String?

    @Published var value: Float
    {
        didSet
        {
            update(value)
        }
    }

    private let update: (Float) -> Void

    init(key: String, attribute: [String: Any], currentValue: Float, update: @escaping (Float) -> Void)
    {
        self.key = key
        id = key

        // Prefer slider range, fallback to hard min/max
        self.min = (attribute[kCIAttributeSliderMin] as? NSNumber)?.floatValue
            ?? (attribute[kCIAttributeMin] as? NSNumber)?.floatValue
            ?? 0

        self.max = (attribute[kCIAttributeSliderMax] as? NSNumber)?.floatValue
            ?? (attribute[kCIAttributeMax] as? NSNumber)?.floatValue
            ?? 1

        defaultValue = (attribute[kCIAttributeDefault] as? NSNumber)?.floatValue ?? 0
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        value = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}

struct SliderParamView: View
{
    @ObservedObject var slider: SliderParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            HStack
            {
                Text(slider.label)
                Spacer()
                Text(String(format: "%.2f", slider.value))
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Slider(value: $slider.value, in: slider.min ... slider.max)

            if let description = slider.description
            {
                Text(description)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
