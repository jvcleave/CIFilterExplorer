import SwiftUI

struct CIImageParamView: View {
    @Bindable var param: CIImageParam

    var body: some View {
        VStack(alignment: .leading) {
            Text(param.label)
                .font(.headline)

            if let cgImage = param.image.toCGImage() {
                Image(decorative: cgImage, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: 200, maxHeight: 200)
                    .border(Color.gray)
            }

            Button("Use Last Frame") {
                param.image = FrameStore.shared.lastFrame
            }
        }
        .padding(.vertical, 4)
    }
}
