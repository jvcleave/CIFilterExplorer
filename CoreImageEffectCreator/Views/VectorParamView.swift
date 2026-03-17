import Foundation
import CoreImage
import SwiftUI

struct VectorParamView: View
{
    @Bindable var param: VectorParam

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
                        .frame(width: 32, alignment: .leading)

                    Slider(
                        value: $param.values[index],
                        in: param.sliderMins[index] ... param.sliderMaxs[index]
                    )

                    TextField(
                        "Value",
                        value: $param.values[index],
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
        if param.isRectangle {
            switch index {
            case 0: return "X:"
            case 1: return "Y:"
            case 2: return "W:"
            case 3: return "H:"
            default: return "Component \(index + 1):"
            }
        }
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
