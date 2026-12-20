//
//  RadicaApp.swift
//  Radica
//
//  Created by Nick Gracilla on 2026-12-20.
//

import SwiftUI

@main
struct RadicaApp: App {
    init() {
        _ = AppFont.isRegistered
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
