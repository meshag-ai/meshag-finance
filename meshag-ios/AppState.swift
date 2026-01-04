import Combine
import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var isAuthenticated: Bool
    @Published var isSplashFinished: Bool

    init(isAuthenticated: Bool = false, isSplashFinished: Bool = false) {
        self.isAuthenticated = isAuthenticated
        self.isSplashFinished = isSplashFinished
    }

    func signInDemo() {
        // Simulate a sign-in success
        isAuthenticated = true
    }

    func signOut() {
        isAuthenticated = false
    }

    func finishSplash() {
        isSplashFinished = true
    }
}
