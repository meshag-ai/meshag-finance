import Foundation
import Combine
import BackgroundTasks

/// Manages portfolio research scheduling, caching, and state
@MainActor
class ResearchManager: ObservableObject {
    static let shared = ResearchManager()
    
    // MARK: - Published State
    @Published var currentResearch: PortfolioResearch?
    @Published var status: ResearchStatus = .idle
    @Published var errorMessage: String?
    @Published var lastUpdated: Date?
    
    // MARK: - Private
    private let researchService = AIResearchService()
    private let storageKey = "portfolio_research"
    private let lastUpdatedKey = "research_last_updated"
    
    // Background task identifier
    static let backgroundTaskIdentifier = "sh.meshag.meshag-ios.portfolio-research"
    
    init() {
        loadCachedResearch()
    }
    
    // MARK: - Public Methods
    
    /// Starts research on the given holdings
    func startResearch(holdings: [Holding], aiConfig: AIConfiguration, apiKey: String) async {
        guard !holdings.isEmpty else {
            errorMessage = "No holdings to research"
            return
        }
        
        status = .researching
        errorMessage = nil
        
        // Create placeholder research
        currentResearch = PortfolioResearch(
            status: .researching,
            aiProvider: aiConfig.provider.rawValue,
            aiModel: aiConfig.model.id
        )
        
        do {
            let research = try await researchService.conductResearch(
                holdings: holdings,
                provider: aiConfig.provider,
                model: aiConfig.model,
                apiKey: apiKey
            )
            
            currentResearch = research
            status = .completed
            lastUpdated = Date()
            saveResearch(research)
            
        } catch {
            status = .failed
            errorMessage = error.localizedDescription
            #if DEBUG
            print("Research failed: \(error)")
            #endif
        }
    }
    
    /// Checks if research is needed (expired or missing)
    var needsResearch: Bool {
        guard let research = currentResearch else { return true }
        return research.isExpired || research.status != .completed
    }
    
    /// Clears cached research
    func clearCache() {
        currentResearch = nil
        lastUpdated = nil
        status = .idle
        UserDefaults.standard.removeObject(forKey: storageKey)
        UserDefaults.standard.removeObject(forKey: lastUpdatedKey)
    }
    
    // MARK: - Persistence
    
    private func loadCachedResearch() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let research = try? JSONDecoder().decode(PortfolioResearch.self, from: data) {
            // Check if expired
            if !research.isExpired && research.status == .completed {
                currentResearch = research
                status = .completed
            }
        }
        
        if let lastUpdatedInterval = UserDefaults.standard.object(forKey: lastUpdatedKey) as? TimeInterval {
            lastUpdated = Date(timeIntervalSince1970: lastUpdatedInterval)
        }
    }
    
    private func saveResearch(_ research: PortfolioResearch) {
        if let data = try? JSONEncoder().encode(research) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastUpdatedKey)
    }
    
    // MARK: - Background Task Registration
    
    /// Call this in AppDelegate or App init to register background task
    static func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: backgroundTaskIdentifier,
            using: nil
        ) { task in
            Task { @MainActor in
                await ResearchManager.shared.handleBackgroundTask(task as! BGAppRefreshTask)
            }
        }
    }
    
    /// Schedule the next background refresh
    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.backgroundTaskIdentifier)
        
        // Schedule for midnight
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.day! += 1
        components.hour = 0
        components.minute = 0
        
        if let midnight = calendar.date(from: components) {
            request.earliestBeginDate = midnight
        } else {
            // Fallback: 24 hours from now
            request.earliestBeginDate = Date(timeIntervalSinceNow: 24 * 60 * 60)
        }
        
        do {
            try BGTaskScheduler.shared.submit(request)
            #if DEBUG
            print("Background research scheduled for: \(request.earliestBeginDate?.description ?? "unknown")")
            #endif
        } catch {
            #if DEBUG
            print("Failed to schedule background task: \(error)")
            #endif
        }
    }
    
    private func handleBackgroundTask(_ task: BGAppRefreshTask) async {
        // Schedule the next refresh
        scheduleBackgroundRefresh()
        
        // Set expiration handler
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
        
        // TODO: Perform research here if we have cached holdings and AI config
        // For now, just mark complete - actual research will happen when app opens
        task.setTaskCompleted(success: true)
    }
}

