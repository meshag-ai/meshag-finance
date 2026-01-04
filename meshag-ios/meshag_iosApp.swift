import Combine
import SwiftUI

//
//  meshag_iosApp.swift
//  meshag-ios
//
//  Created by Abhishek Raj on 04/01/26.
//

@main
struct meshag_iosApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(AppState())
        }
    }
}
struct RootView: View {
    @StateObject private var appState = AppState()

    var body: some View {
        Group {
            if !appState.isSplashFinished {
                SplashView()
                    .environmentObject(appState)
            } else if !appState.isAuthenticated {
                LoginView()
                    .environmentObject(appState)
            } else {
                PortfolioView()
                    .environmentObject(appState)
            }
        }
    }
}

