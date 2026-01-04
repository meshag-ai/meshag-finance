import Foundation
import Security

/// Helper for secure storage of broker session in iOS Keychain
enum KeychainHelper {
    
    private static let serviceName = "com.meshag.broker"
    private static let sessionKey = "broker_session"
    
    // MARK: - Public Methods
    
    /// Saves broker session to keychain
    static func save(session: BrokerSession) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(session)
        
        // Delete any existing item first
        try? deleteSession()
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: sessionKey,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        
        guard status == errSecSuccess else {
            throw BrokerAuthError.keychainError("Failed to save session (OSStatus: \(status))")
        }
    }
    
    /// Retrieves broker session from keychain
    static func getSession() throws -> BrokerSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: sessionKey,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        switch status {
        case errSecSuccess:
            guard let data = result as? Data else {
                return nil
            }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(BrokerSession.self, from: data)
            
        case errSecItemNotFound:
            return nil
            
        default:
            throw BrokerAuthError.keychainError("Failed to read session (OSStatus: \(status))")
        }
    }
    
    /// Deletes broker session from keychain
    static func deleteSession() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: sessionKey
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw BrokerAuthError.keychainError("Failed to delete session (OSStatus: \(status))")
        }
    }
    
    /// Checks if a valid (non-expired) session exists
    static func hasValidSession() -> Bool {
        guard let session = try? getSession() else {
            return false
        }
        return !session.isExpired
    }
}
