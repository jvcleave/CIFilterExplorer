import Foundation
import SwiftUI

struct SliderParamView: View
{
    @Bindable var slider: SliderParam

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
