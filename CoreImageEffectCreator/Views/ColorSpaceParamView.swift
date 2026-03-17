import Foundation
import CoreImage
import SwiftUI

struct ColorSpaceParamView: View {
    @Bindable var param: ColorSpaceParam

    var body: some View {
        VStack(alignment: .leading) {
            Text(param.label)
                .font(.headline)

            Picker("Color Space", selection: $param.selectedName) {
                ForEach(ColorSpaceParam.colorSpaces.keys.sorted(), id: \.self) { key in
                    Text(key).tag(key)
                }
            }
            .pickerStyle(PopUpButtonPickerStyle())
        }
        .padding(.vertical, 4)
    }
}
