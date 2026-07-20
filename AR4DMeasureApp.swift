//
//  AR4DMeasureApp.swift
//  AR4D Measure
//

import SwiftUI

@main
struct AR4DMeasureApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    UIApplication.shared.isIdleTimerDisabled = true
                }
                .onDisappear {
                    UIApplication.shared.isIdleTimerDisabled = false
                }
        }
    }
}
