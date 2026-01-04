import AuthenticationServices
import Combine
import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var isAuthenticated: Bool
    @Published var isSplashFinished: Bool
    @Published var isLoggingIn: Bool = false
    @Published var loginError: String?
    @Published var currentSession: BrokerSession?
    
    let authService = BrokerAuthService()
    
    init(isAuthenticated: Bool = false, isSplashFinished: Bool = false) {
        self.isAuthenticated = isAuthenticated
        self.isSplashFinished = isSplashFinished
        
        // Check for existing valid session on launch
        checkExistingSession()
    }
    
    /// Checks if user has a valid stored session
    private func checkExistingSession() {
        if let session = authService.getStoredSession() {
            if !session.isExpired {
                self.currentSession = session
                self.isAuthenticated = true
            } else {
                // Session expired, try to refresh
                Task {
                    await refreshSessionIfNeeded()
                }
            }
        }
    }
    
    /// Refreshes the session if expired
    private func refreshSessionIfNeeded() async {
        do {
            if let session = try await authService.refreshSessionIfNeeded() {
                currentSession = session
                isAuthenticated = true
            }
        } catch {
            // Refresh failed, user needs to login again
            try? await authService.logout()
        }
    }
    
    /// Initiates broker OAuth login
    func signIn(broker: Broker, presentationAnchor: ASPresentationAnchor) async {
        isLoggingIn = true
        loginError = nil
        
        do {
            let session = try await authService.login(broker: broker, presentationAnchor: presentationAnchor)
            currentSession = session
            isAuthenticated = true
        } catch let error as BrokerAuthError {
            if case .userCancelled = error {
                // User cancelled, don't show error
            } else {
                loginError = error.localizedDescription
            }
        } catch {
            loginError = error.localizedDescription
        }
        
        isLoggingIn = false
    }
    
    /// Demo sign in for testing (bypasses OAuth)
    func signInDemo() {
        currentSession = BrokerSession(
            broker: .zerodha,
            userId: "demo_user",
            userName: "Demo User",
            email: "demo@example.com",
            accessToken: "demo_token",
            publicToken: nil,
            enctoken: nil,
            refreshToken: nil,
            expiresAt: nil,
            createdAt: Date(),
            apiKey: nil
        )
        isAuthenticated = true
    }
    
    /// Signs out and clears credentials
    func signOut() {
        Task {
            try? await authService.logout()
            currentSession = nil
            isAuthenticated = false
        }
    }
    
    func finishSplash() {
        isSplashFinished = true
    }
}
