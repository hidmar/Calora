import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

public struct WidgetSnapshotData: Codable {
    public let caloriesConsumed: Int
    public let calorieGoal: Int
    public let protein: Int
    public let proteinGoal: Int
    public let carbs: Int
    public let carbsGoal: Int
    public let fat: Int
    public let fatGoal: Int
    public let timestamp: TimeInterval

    public init(
        caloriesConsumed: Int,
        calorieGoal: Int,
        protein: Int,
        proteinGoal: Int,
        carbs: Int,
        carbsGoal: Int,
        fat: Int,
        fatGoal: Int,
        timestamp: TimeInterval = Date().timeIntervalSince1970
    ) {
        self.caloriesConsumed = caloriesConsumed
        self.calorieGoal = calorieGoal
        self.protein = protein
        self.proteinGoal = proteinGoal
        self.carbs = carbs
        self.carbsGoal = carbsGoal
        self.fat = fat
        self.fatGoal = fatGoal
        self.timestamp = timestamp
    }
}

public enum WidgetDataManager {
    public static let appGroupId = "group.com.hidegmark.Calora"
    public static let widgetKind = "com.hidegmark.Calora.HomeWidget"
    public static let fileName = "calora_widget_data.json"

    public static var sharedUserDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupId) ?? UserDefaults.standard
    }

    public static var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId)
    }

    public static var sharedFileURL: URL? {
        sharedContainerURL?.appendingPathComponent(fileName)
    }

    /// Writes snapshot data to both the App Group shared container file and shared UserDefaults, then reloads WidgetKit timelines.
    public static func writeSnapshot(_ data: WidgetSnapshotData) {
        if sharedContainerURL == nil {
            print("[WidgetDataManager] Warning: App Group container unavailable for '\(appGroupId)'. Check signing & App Groups capability.")
        }

        // 1. Write to App Group container file
        if let fileURL = sharedFileURL {
            do {
                let encoded = try JSONEncoder().encode(data)
                try encoded.write(to: fileURL, options: .atomic)
            } catch {
                print("[WidgetDataManager] Failed to write shared file: \(error)")
            }
        }

        // 2. Write to shared UserDefaults
        let defaults = sharedUserDefaults
        defaults.set(data.caloriesConsumed, forKey: "widget_today_calories")
        defaults.set(data.calorieGoal, forKey: "widget_calorie_goal")
        defaults.set(data.protein, forKey: "widget_today_protein")
        defaults.set(data.proteinGoal, forKey: "widget_protein_goal")
        defaults.set(data.carbs, forKey: "widget_today_carbs")
        defaults.set(data.carbsGoal, forKey: "widget_carbs_goal")
        defaults.set(data.fat, forKey: "widget_today_fat")
        defaults.set(data.fatGoal, forKey: "widget_fat_goal")
        defaults.set(data.timestamp, forKey: "widget_last_updated")
        defaults.synchronize()

        // 3. Request WidgetKit timeline reload
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    /// Reads latest snapshot data, trying the shared file first, then shared UserDefaults, with safe fallbacks and daily rollover.
    public static func readSnapshot() -> WidgetSnapshotData {
        let now = Date()
        let calendar = Calendar.current
        var rawSnapshot: WidgetSnapshotData?

        // 1. Try shared file
        if let fileURL = sharedFileURL,
           let data = try? Data(contentsOf: fileURL),
           let snapshot = try? JSONDecoder().decode(WidgetSnapshotData.self, from: data) {
            rawSnapshot = snapshot
        } else {
            // 2. Try shared UserDefaults
            let defaults = sharedUserDefaults
            let calories = defaults.integer(forKey: "widget_today_calories")
            let goalRaw = defaults.integer(forKey: "widget_calorie_goal")
            let goal = goalRaw > 0 ? goalRaw : 2000

            let p = defaults.integer(forKey: "widget_today_protein")
            let pGoalRaw = defaults.integer(forKey: "widget_protein_goal")
            let pGoal = pGoalRaw > 0 ? pGoalRaw : 150

            let c = defaults.integer(forKey: "widget_today_carbs")
            let cGoalRaw = defaults.integer(forKey: "widget_carbs_goal")
            let cGoal = cGoalRaw > 0 ? cGoalRaw : 200

            let f = defaults.integer(forKey: "widget_today_fat")
            let fGoalRaw = defaults.integer(forKey: "widget_fat_goal")
            let fGoal = fGoalRaw > 0 ? fGoalRaw : 65

            let timestamp = defaults.double(forKey: "widget_last_updated")
            if timestamp > 0 {
                rawSnapshot = WidgetSnapshotData(
                    caloriesConsumed: calories,
                    calorieGoal: goal,
                    protein: p,
                    proteinGoal: pGoal,
                    carbs: c,
                    carbsGoal: cGoal,
                    fat: f,
                    fatGoal: fGoal,
                    timestamp: timestamp
                )
            }
        }

        guard let s = rawSnapshot else {
            return WidgetSnapshotData(
                caloriesConsumed: 0,
                calorieGoal: 2000,
                protein: 0,
                proteinGoal: 150,
                carbs: 0,
                carbsGoal: 200,
                fat: 0,
                fatGoal: 65,
                timestamp: now.timeIntervalSince1970
            )
        }

        // Check if snapshot is from today
        let snapshotDate = Date(timeIntervalSince1970: s.timestamp)
        if calendar.isDateInToday(snapshotDate) {
            return s
        } else {
            // New day: keep the targets, reset consumed to 0
            return WidgetSnapshotData(
                caloriesConsumed: 0,
                calorieGoal: s.calorieGoal,
                protein: 0,
                proteinGoal: s.proteinGoal,
                carbs: 0,
                carbsGoal: s.carbsGoal,
                fat: 0,
                fatGoal: s.fatGoal,
                timestamp: now.timeIntervalSince1970
            )
        }
    }
}
