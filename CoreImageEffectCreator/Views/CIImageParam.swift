//
//  CIImageParam.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import Foundation
import CoreImage
import SwiftUICore
import SwiftUI


class CIImageParam: ObservableObject, Identifiable {
    let id: String
    let key: String
    let label: String
    @Published var image: CIImage {
        didSet {
            update(image)
        }
    }
    
    private let update: (CIImage) -> Void
    
    init(key: String, attribute: [String: Any], image: CIImage, update: @escaping (CIImage) -> Void) {
        self.key = key
        self.id = key
        self.label = attribute[kCIAttributeDisplayName] as? String ?? key
        self.image = image
        self.update = update
    }
}

struct CIImageParamView: View {
    @ObservedObject var param: CIImageParam
    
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
            
            // Add more sources (e.g. file importer) if needed
        }
        .padding(.vertical, 4)
    }
}
