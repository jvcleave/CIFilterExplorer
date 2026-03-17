import Foundation
import SwiftUI

struct TransformParamView: View
{
    @Bindable var param: TransformParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            Text(param.label)
                .font(.headline)

            HStack
            {
                Text("Scale X:")
                    .font(.caption)
                    .frame(width: 80, alignment: .leading)

                Slider(
                    value: $param.scaleX,
                    in: param.scaleXSliderMin ... param.scaleXSliderMax
                )

                TextField(
                    "Scale X",
                    value: $param.scaleX,
                    format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                )
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 100)
                Stepper("", value: $param.scaleX, step: 0.1)
                    .labelsHidden()
            }

            HStack
            {
                Text("Scale Y:")
                    .font(.caption)
                    .frame(width: 80, alignment: .leading)

                Slider(
                    value: $param.scaleY,
                    in: param.scaleYSliderMin ... param.scaleYSliderMax
                )

                TextField(
                    "Scale Y",
                    value: $param.scaleY,
                    format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                )
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 100)
                Stepper("", value: $param.scaleY, step: 0.1)
                    .labelsHidden()
            }

            HStack
            {
                Text("Rotation:")
                    .font(.caption)
                    .frame(width: 80, alignment: .leading)

                Slider(
                    value: $param.rotation,
                    in: param.rotationSliderMin ... param.rotationSliderMax
                )

                TextField(
                    "Radians",
                    value: $param.rotation,
                    format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                )
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 100)
                Stepper("", value: $param.rotation, step: 0.1)
                    .labelsHidden()
            }

            HStack
            {
                Text("Translate X:")
                    .font(.caption)
                    .frame(width: 80, alignment: .leading)

                Slider(
                    value: $param.translateX,
                    in: param.translateXSliderMin ... param.translateXSliderMax
                )

                TextField(
                    "X",
                    value: $param.translateX,
                    format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                )
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 100)
                Stepper("", value: $param.translateX, step: 10)
                    .labelsHidden()
            }

            HStack
            {
                Text("Translate Y:")
                    .font(.caption)
                    .frame(width: 80, alignment: .leading)

                Slider(
                    value: $param.translateY,
                    in: param.translateYSliderMin ... param.translateYSliderMax
                )

                TextField(
                    "Y",
                    value: $param.translateY,
                    format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                )
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 100)
                Stepper("", value: $param.translateY, step: 10)
                    .labelsHidden()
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
