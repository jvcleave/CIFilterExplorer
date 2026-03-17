import Foundation
import SwiftUI

struct StringParamView: View
{
    @Bindable var param: StringParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            Text(param.label)
                .font(.headline)

            TextField("Value", text: $param.value)
                .textFieldStyle(RoundedBorderTextFieldStyle())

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
