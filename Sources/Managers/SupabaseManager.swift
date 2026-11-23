import Foundation
import Supabase
import SwiftUI

@Observable
final class SupabaseManager: @unchecked Sendable {
    static let shared = SupabaseManager()
    
    let client: SupabaseClient
    
    var savedLogs: [FoodLog] = []
    
    private let cacheURL: URL = {
        let paths = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent("cachedFoodLogs.json")
    }()
    
    private init() {
        self.client = SupabaseClient(
            supabaseURL: Secrets.supabaseURL,
            supabaseKey: Secrets.supabaseKey,
            options: SupabaseClientOptions(
                auth: .init(emitLocalSessionAsInitialSession: true)
            )
        )
        loadCachedLogs()
    }
    
    private func loadCachedLogs() {
        if let data = try? Data(contentsOf: cacheURL),
           let logs = try? JSONDecoder().decode([FoodLog].self, from: data) {
            self.savedLogs = logs
            Task { @MainActor in
                NutritionManager.shared.syncToWidget(logs: logs)
            }
        }
    }
    
    private func saveCachedLogs(_ logs: [FoodLog]) {
        if let data = try? JSONEncoder().encode(logs) {
            try? data.write(to: cacheURL)
        }
    }
    
    func handleAuthCallback(url: URL) async throws {
        try await client.auth.session(from: url)
    }

    func saveLog(_ log: FoodLog) {
        var logToSave = log
        
        // Ensure user_id is assigned if already known on AuthManager
        if logToSave.userId == nil {
            if let currentUser = AuthManager.shared.currentUser {
                logToSave.userId = currentUser.id
            }
        }
        
        let finalLog = logToSave
        
        // 1. Synchronously update in-memory savedLogs and local cache for 0ms UI delay!
        let applyLocal = {
            if let index = self.savedLogs.firstIndex(where: { $0.id == finalLog.id }) {
                self.savedLogs[index] = finalLog
            } else {
                self.savedLogs.insert(finalLog, at: 0)
            }
            let logsToCache = self.savedLogs
            Task.detached(priority: .utility) {
                self.saveCachedLogs(logsToCache)
            }
            if Thread.isMainThread {
                MainActor.assumeIsolated {
                    NutritionManager.shared.syncToWidget(logs: logsToCache)
                }
            } else {
                Task { @MainActor in
                    NutritionManager.shared.syncToWidget(logs: logsToCache)
                }
            }
        }
        
        if Thread.isMainThread {
            applyLocal()
        } else {
            DispatchQueue.main.async { applyLocal() }
        }
        
        // 2. Perform network upsert in the background without blocking the UI
        Task.detached(priority: .background) {
            var remoteLog = finalLog
            if remoteLog.userId == nil {
                if let session = try? await self.client.auth.session {
                    remoteLog.userId = session.user.id
                }
            }
            
            do {
                let payload = RemoteFoodLogPayload(from: remoteLog)
                try await self.client.from("food_logs").upsert(payload).execute()
                print("[SupabaseManager] Successfully saved food log [\(remoteLog.name)] to Supabase.")
            } catch {
                print("[SupabaseManager] Initial save to Supabase failed: \(error)")
                let errString = "\(error)"
                if errString.contains("PGRST204") || errString.contains("total_weight_grams") {
                    var fallbackLog = remoteLog
                    fallbackLog.totalWeightGrams = nil
                    do {
                        let payload = RemoteFoodLogPayload(from: fallbackLog)
                        try await self.client.from("food_logs").upsert(payload).execute()
                        print("[SupabaseManager] Successfully saved food log [\(fallbackLog.name)] to Supabase without total_weight_grams.")
                    } catch {
                        print("[SupabaseManager] Fallback save also failed: \(error)")
                    }
                }
            }
        }
    }
    
    /// Syncs any pending local food logs to Supabase for the current authenticated user
    func syncPendingLogs() async {
        guard let session = try? await client.auth.session else { return }
        let currentUserId = session.user.id
        
        let pending = savedLogs.filter { $0.userId == nil || $0.userId == currentUserId }
        for var item in pending {
            if item.userId == nil {
                item.userId = currentUserId
            }
            do {
                let payload = RemoteFoodLogPayload(from: item)
                try await client.from("food_logs").upsert(payload).execute()
            } catch {
                let errString = "\(error)"
                if errString.contains("PGRST204") || errString.contains("total_weight_grams") {
                    var fallback = item
                    fallback.totalWeightGrams = nil
                    do {
                        let payload = RemoteFoodLogPayload(from: fallback)
                        try await client.from("food_logs").upsert(payload).execute()
                    } catch {
                        print("[SupabaseManager] Failed to sync pending log [\(item.name)]: \(error)")
                    }
                } else {
                    print("[SupabaseManager] Failed to sync pending log [\(item.name)]: \(error)")
                }
            }
        }
        await fetchLogs()
    }
    
    func fetchLogs() async {
        do {
            var query = client.from("food_logs").select()
            if let session = try? await client.auth.session {
                query = query.eq("user_id", value: session.user.id.uuidString)
            }
            let response = try await query.order("date", ascending: false).execute()
            
            let decoder = JSONDecoder()
            let logs = try decoder.decode([FoodLog].self, from: response.data)
            
            await MainActor.run {
                // Merge remote database logs with local logs so newly added local logs are NEVER erased
                var merged = logs
                for local in self.savedLogs {
                    if !merged.contains(where: { $0.id == local.id }) {
                        merged.append(local)
                    }
                }
                merged.sort { $0.date > $1.date }
                self.savedLogs = merged
                let logsToCache = self.savedLogs
                Task.detached {
                    self.saveCachedLogs(logsToCache)
                }
                Task { @MainActor in
                    NutritionManager.shared.syncToWidget(logs: self.savedLogs)
                }
            }
        } catch {
            print("Failed to fetch from Supabase: \(error)")
            // Fallback mock data only if completely empty
            if self.savedLogs.isEmpty {
                await MainActor.run {
                    self.savedLogs = [
                        FoodLog(name: "Avocado Toast", calories: 350, protein: 12, carbs: 30, fat: 22, date: Date().addingTimeInterval(-86400)),
                        FoodLog(name: "Grilled Chicken Salad", calories: 420, protein: 45, carbs: 15, fat: 18, date: Date().addingTimeInterval(-172800))
                    ]
                }
            }
        }
    }
    
    func fetchProfile() async {
        do {
            let session = try await client.auth.session
            let response = try await client.from("profiles")
                .select()
                .eq("user_id", value: session.user.id.uuidString)
                .single()
                .execute()
            
            let profile = try JSONDecoder().decode(UserProfile.self, from: response.data)
            
            DispatchQueue.main.async {
                if let name = profile.userName { UserDefaults.standard.set(name, forKey: "userName") }
                if let hw = profile.userHeight, hw > 0 { UserDefaults.standard.set(hw, forKey: "userHeight") }
                if let uw = profile.userWeight, uw > 0 { UserDefaults.standard.set(uw, forKey: "userWeight") }
                if let tw = profile.targetWeight, tw > 0 { UserDefaults.standard.set(tw, forKey: "targetWeight") }
                if let a = profile.userAge, a > 0 { UserDefaults.standard.set(a, forKey: "userAge") }
                if let al = profile.activityLevel { UserDefaults.standard.set(al, forKey: "activityLevel") }
                if let wg = profile.weeklyGoal { UserDefaults.standard.set(wg, forKey: "weeklyGoal") }
                if let ms = profile.macroSplit { UserDefaults.standard.set(ms, forKey: "macroSplit") }
                if let p = profile.hasLifetimePremium { UserDefaults.standard.set(p, forKey: "hasLifetimePremium") }
                if let fs = profile.freeScans { UserDefaults.standard.set(fs, forKey: "freeScans") }
                if let dg = profile.dailyCalorieGoal, dg > 0 { UserDefaults.standard.set(dg, forKey: "dailyCalorieGoal") }
                if let bp = profile.baseProtein, bp > 0 { UserDefaults.standard.set(bp, forKey: "baseProtein") }
                if let bc = profile.baseCarbs, bc > 0 { UserDefaults.standard.set(bc, forKey: "baseCarbs") }
                if let bf = profile.baseFat, bf > 0 { UserDefaults.standard.set(bf, forKey: "baseFat") }
            }
        } catch {
            print("Failed to fetch profile from Supabase: \(error)")
        }
    }
    
    func saveProfile() async {
        guard let session = try? await client.auth.session else { return }
        
        let profile = UserProfile(
            id: session.user.id,
            userName: UserDefaults.standard.string(forKey: "userName"),
            userHeight: UserDefaults.standard.double(forKey: "userHeight"),
            userWeight: UserDefaults.standard.double(forKey: "userWeight"),
            targetWeight: UserDefaults.standard.double(forKey: "targetWeight"),
            userAge: UserDefaults.standard.integer(forKey: "userAge"),
            activityLevel: UserDefaults.standard.string(forKey: "activityLevel"),
            weeklyGoal: UserDefaults.standard.string(forKey: "weeklyGoal"),
            macroSplit: UserDefaults.standard.string(forKey: "macroSplit"),
            hasLifetimePremium: UserDefaults.standard.bool(forKey: "hasLifetimePremium"),
            freeScans: UserDefaults.standard.integer(forKey: "freeScans"),
            dailyCalorieGoal: UserDefaults.standard.integer(forKey: "dailyCalorieGoal"),
            baseProtein: UserDefaults.standard.integer(forKey: "baseProtein"),
            baseCarbs: UserDefaults.standard.integer(forKey: "baseCarbs"),
            baseFat: UserDefaults.standard.integer(forKey: "baseFat")
        )
        
        do {
            try await client.from("profiles").upsert(profile).execute()
        } catch {
            print("Failed to save profile to Supabase: \(error)")
        }
    }
}

private struct RemoteFoodLogPayload: Encodable {
    let id: UUID
    let user_id: UUID?
    let name: String
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    let total_weight_grams: Int?
    let date: String
    let image_url: String?
    let health_score: Int?
    let ingredients: [FoodIngredient]?
    let sugar: Int?
    let fiber: Int?
    let sodium: Int?
    let is_favorite: Bool?

    init(from log: FoodLog) {
        self.id = log.id
        self.user_id = log.userId
        self.name = log.name
        self.calories = log.calories
        self.protein = log.protein
        self.carbs = log.carbs
        self.fat = log.fat
        self.total_weight_grams = log.totalWeightGrams
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        self.date = formatter.string(from: log.date)
        self.image_url = log.imageUrl
        self.health_score = log.healthScore
        self.ingredients = log.ingredients
        self.sugar = log.sugar
        self.fiber = log.fiber
        self.sodium = log.sodium
        self.is_favorite = log.isFavorite
    }
}
