import Foundation
import CoreImage
import SwiftUI

struct ColorParamView: View {
    @Bindable var param: ColorParam

    var body: some View {
        VStack(alignment: .leading) {
            Text(param.label)
                .font(.headline)
            ColorPicker("", selection: $param.color)
                .labelsHidden()
        }
        .padding(.vertical, 4)
    }
}
