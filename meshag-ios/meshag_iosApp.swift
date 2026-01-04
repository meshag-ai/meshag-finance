import BackgroundTasks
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
    
    init() {
        // Register background task for daily research refresh
        ResearchManager.registerBackgroundTask()
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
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
        .onOpenURL { url in
            // Handle deep link callback from Zerodha OAuth
            // ASWebAuthenticationSession handles this automatically,
            // but this is here for any additional deep link handling
            handleDeepLink(url)
        }
    }
    
    private func handleDeepLink(_ url: URL) {
        // The ASWebAuthenticationSession handles the OAuth callback automatically
        // This method is available for handling other deep links if needed
        #if DEBUG
        print("Received deep link: \(url)")
        #endif
    }
}
