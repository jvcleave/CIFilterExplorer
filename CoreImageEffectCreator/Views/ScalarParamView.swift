import Foundation
import SwiftUI

struct ScalarParamView: View
{
    @Bindable var param: ScalarParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            HStack
            {
                Text(param.label)
                Spacer()
                Text(String(format: "%.2f", param.value))
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Slider(value: $param.value, in: param.sliderMin ... param.sliderMax)

            HStack
            {
                TextField(
                    "Value",
                    value: $param.value,
                    format: FloatingPointFormatStyle<Float>().precision(.fractionLength(2))
                )
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 120)

                Stepper("", value: $param.value, step: 0.1)
                    .labelsHidden()

                Button("Reset") {
                    param.value = param.defaultValue
                }
                .font(.caption)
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
}
