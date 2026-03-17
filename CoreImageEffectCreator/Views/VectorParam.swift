//
//  VectorParam.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import Foundation
import CoreImage
import SwiftUI


class VectorParam: ObservableObject, Identifiable
{
    let id: String
    let key: String
    let label: String
    let componentCount: Int
    let description: String?

    @Published var values: [CGFloat]
    {
        didSet
        {
            update(CIVector(values: values, count: values.count))
        }
    }

    private let update: (CIVector) -> Void

    init(key: String, attribute: [String: Any], currentVector: CIVector, update: @escaping (CIVector) -> Void)
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        componentCount = currentVector.count
        values = (0 ..< currentVector.count).map { currentVector.value(at: $0) }
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }

    func binding(for index: Int) -> Binding<CGFloat>
    {
        Binding<CGFloat>(
            get: {
                self.values[index]
            },
            set: { newValue in
                self.values[index] = newValue
            }
        )
    }
}

struct VectorParamView: View
{
    @ObservedObject var param: VectorParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            Text(param.label)
                .font(.headline)

            ForEach(0 ..< param.componentCount, id: \.self)
            { index in
                HStack
                {
                    Text(axisLabel(for: index))
                        .font(.caption)

                    TextField(
                        "Value",
                        value: param.binding(for: index),
                        format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                    )
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 100)
                }
            }

            if let description = param.description
            {
                Text(description)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func axisLabel(for index: Int) -> String
    {
        switch index
        {
        case 0: return "X:"
        case 1: return "Y:"
        case 2: return "Z:"
        case 3: return "W:"
        default: return "Component \(index + 1):"
        }
    }
}

