import Foundation
import CoreImage
import SwiftUI

struct ToggleParamView: View
{
    @Bindable var toggle: ToggleParam

    var body: some View
    {
        Toggle(toggle.label, isOn: $toggle.isOn)
    }
}
