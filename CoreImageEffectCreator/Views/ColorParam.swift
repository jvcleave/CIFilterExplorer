//
//  ColorParam.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//


import SwiftUI
import CoreImage
import AppKit


class ColorParam: ObservableObject, Identifiable {
    let id: String
    let key: String
    let label: String
    
    @Published var color: Color {
        willSet {
            let nsColor = NSColor(newValue)
            let ciColor = CIColor(color: nsColor)!
            update(ciColor)
        }
    }
    
    private let update: (CIColor) -> Void
    
    init(key: String, attribute: [String: Any], currentColor: CIColor, update: @escaping (CIColor) -> Void) {
        self.key = key
        self.id = key
        self.label = attribute[kCIAttributeDisplayName] as? String ?? key
        
        let nsColor = NSColor(ciColor: currentColor)
        self.color = Color(nsColor)
        self.update = update
    }
}






struct ColorParamView: View {
    @ObservedObject var param: ColorParam
    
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
