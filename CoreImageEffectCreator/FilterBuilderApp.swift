//
//  CoreImageEffectCreatorApp.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import SwiftUI

@main
struct FilterBuilderApp: App {
    @StateObject private var compositionPlayer = CICompositionPlayer()
    
    init() {
        BookmarkManager.restoreScopedBookmarks()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(compositionPlayer: compositionPlayer)
                .task {
                    if let lastURL = BookmarkManager.getLastUsedVideoURL() {
                        await compositionPlayer.loadVideo(from: lastURL)
                    }
                }
        }
    }
}

