import AuthenticationServices
import Foundation
import Combine

/// Supported brokers
enum Broker: String, Codable, CaseIterable, Sendable {
    case zerodha
    // case groww
    // case angelone
    // case upstox
    // case dhan
    
    var displayName: String {
        switch self {
        case .zerodha: return "Zerodha"
        // case .groww: return "Groww"
        // case .angelone: return "Angel One"
        // case .upstox: return "Upstox"
        // case .dhan: return "Dhan"
        }
    }
}

/// Broker authentication service that communicates with backend
/// 
/// Flow:
/// 1. iOS gets login URL from backend
/// 2. iOS opens login URL in browser
/// 3. User logs in on Zerodha
/// 4. Zerodha redirects to backend with request_token
/// 5. Backend exchanges token and redirects to meshag://auth/success?data=...
/// 6. iOS receives the session data
@MainActor
final class BrokerAuthService: NSObject, ObservableObject {
    
    // MARK: - Configuration
    // #if DEBUG
    // private let baseURL = "http://localhost:3000"
    // #else
    private let baseURL = "https://be.meshag.sh"
    // #endif
    
    private let redirectScheme = "meshag"
    
    // MARK: - Published State
    @Published var isAuthenticating = false
    @Published var authError: String?
    
    // MARK: - Private
    private var webAuthSession: ASWebAuthenticationSession?
    private weak var presentationAnchor: ASPresentationAnchor?
    
    // MARK: - Public Methods
    
    /// Initiates the OAuth login flow for a specific broker
    func login(broker: Broker, presentationAnchor: ASPresentationAnchor) async throws -> BrokerSession {
        self.presentationAnchor = presentationAnchor
        isAuthenticating = true
        authError = nil
        
        defer { isAuthenticating = false }
        
        // Step 1: Get the login URL from backend
        let loginURL = try await getLoginURL(for: broker)
        
        // Step 2: Open browser - backend will handle token exchange and redirect back
        let callbackURL = try await openBrowserLogin(url: loginURL)
        
        // Step 3: Parse the session data from callback URL
        let session = try parseSessionFromCallback(callbackURL: callbackURL)
        
        // Step 4: Save session to keychain
        try KeychainHelper.save(session: session)
        
        return session
    }
    
    /// Logs out and clears stored credentials
    func logout() async throws {
        try KeychainHelper.deleteSession()
    }
    
    /// Retrieves existing session from keychain
    func getStoredSession() -> BrokerSession? {
        return try? KeychainHelper.getSession()
    }
    
    /// Checks if session needs refresh
    func refreshSessionIfNeeded() async throws -> BrokerSession? {
        guard let session = getStoredSession() else { return nil }
        
        if session.isExpired {
            // Session expired, user needs to login again
            try KeychainHelper.deleteSession()
            return nil
        }
        
        return session
    }
    
    // MARK: - Private Methods
    
    /// Gets the OAuth login URL from backend
    private func getLoginURL(for broker: Broker) async throws -> URL {
        let endpoint = "\(baseURL)/auth/\(broker.rawValue)/login"
        guard let url = URL(string: endpoint) else {
            throw BrokerAuthError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BrokerAuthError.serverError("Failed to get login URL")
        }
        
        let loginResponse = try JSONDecoder().decode(LoginURLResponse.self, from: data)
        
        guard let loginURL = URL(string: loginResponse.loginURL) else {
            throw BrokerAuthError.invalidURL
        }
        
        return loginURL
    }
    
    /// Opens browser for OAuth login
    /// The browser will redirect to backend, which exchanges tokens and redirects to meshag://
    private func openBrowserLogin(url: URL) async throws -> URL {
        return try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: redirectScheme
            ) { callbackURL, error in
                if let error = error {
                    if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
                        continuation.resume(throwing: BrokerAuthError.userCancelled)
                    } else {
                        continuation.resume(throwing: BrokerAuthError.browserError(error.localizedDescription))
                    }
                    return
                }
                
                guard let callbackURL = callbackURL else {
                    continuation.resume(throwing: BrokerAuthError.missingCallback)
                    return
                }
                
                continuation.resume(returning: callbackURL)
            }
            
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            
            self.webAuthSession = session
            
            if !session.start() {
                continuation.resume(throwing: BrokerAuthError.failedToStartSession)
            }
        }
    }
    
    /// Parses session data from callback URL
    /// Expected format: meshag://auth/success?data=base64encodedJSON
    /// Or error: meshag://auth/error?message=...
    private func parseSessionFromCallback(callbackURL: URL) throws -> BrokerSession {
        guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false) else {
            throw BrokerAuthError.invalidCallback
        }
        
        // Check if it's an error callback
        if callbackURL.path.contains("error") {
            let message = components.queryItems?.first(where: { $0.name == "message" })?.value
            throw BrokerAuthError.serverError(message ?? "Authentication failed")
        }
        
        // Get the data parameter (base64 encoded JSON)
        guard let dataParam = components.queryItems?.first(where: { $0.name == "data" })?.value else {
            throw BrokerAuthError.invalidCallback
        }
        
        // URL decode the base64 string (in case it was encoded)
        let base64String = dataParam.removingPercentEncoding ?? dataParam
        
        // Decode base64 to JSON data
        guard let jsonData = Data(base64Encoded: base64String) else {
            throw BrokerAuthError.invalidCallback
        }
        
        // Parse JSON to BrokerSession
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        do {
            return try decoder.decode(BrokerSession.self, from: jsonData)
        } catch {
            #if DEBUG
            print("Failed to decode session: \(error)")
            #endif
            throw BrokerAuthError.invalidCallback
        }
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding

extension BrokerAuthService: ASWebAuthenticationPresentationContextProviding {
    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return MainActor.assumeIsolated {
            if let anchor = self.presentationAnchor {
                return anchor
            }
            // Fallback: get the first window from the first connected scene
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first {
                return window
            }
            // Last resort: create window with windowScene
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                return UIWindow(windowScene: windowScene)
            }
            fatalError("No window scene available for authentication")
        }
    }
}

// MARK: - Response Models

private struct LoginURLResponse: Codable {
    let loginURL: String
}

// MARK: - Errors

enum BrokerAuthError: LocalizedError, Sendable {
    case invalidURL
    case userCancelled
    case browserError(String)
    case missingCallback
    case invalidCallback
    case failedToStartSession
    case invalidResponse
    case httpError(Int)
    case serverError(String)
    case sessionExpired
    case keychainError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .userCancelled:
            return "Login was cancelled"
        case .browserError(let message):
            return "Browser error: \(message)"
        case .missingCallback:
            return "Failed to get response from broker"
        case .invalidCallback:
            return "Invalid response from server"
        case .failedToStartSession:
            return "Failed to start authentication"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let code):
            return "Server error (HTTP \(code))"
        case .serverError(let message):
            return message
        case .sessionExpired:
            return "Session expired. Please login again."
        case .keychainError(let message):
            return "Storage error: \(message)"
        }
    }
}
