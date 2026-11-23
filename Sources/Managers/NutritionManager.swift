import Foundation
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

@MainActor
@Observable
class NutritionManager {
    static let shared = NutritionManager()
    
    // Base goals
    var baseCalorieTarget: Int {
        get { UserDefaults.standard.integer(forKey: "dailyCalorieGoal") == 0 ? 2000 : UserDefaults.standard.integer(forKey: "dailyCalorieGoal") }
        set { UserDefaults.standard.set(newValue, forKey: "dailyCalorieGoal") }
    }
    
    /// Dynamic calorie target adding back calories burned from HealthKit workouts & steps
    var dynamicCalorieTarget: Int {
        let activeBurn = Int(HealthKitManager.shared.activeEnergyBurnedToday)
        let rollInActiveBurn = UserDefaults.standard.bool(forKey: "enableActiveBurnInBudget")
        return rollInActiveBurn ? (baseCalorieTarget + activeBurn) : baseCalorieTarget
    }
    
    // MARK: - Macro targets — backed by UserDefaults to sync with @AppStorage in views
    var baseProtein: Int {
        get { UserDefaults.standard.integer(forKey: "baseProtein") == 0 ? 150 : UserDefaults.standard.integer(forKey: "baseProtein") }
        set { UserDefaults.standard.set(newValue, forKey: "baseProtein") }
    }
    var baseCarbs: Int {
        get { UserDefaults.standard.integer(forKey: "baseCarbs") == 0 ? 200 : UserDefaults.standard.integer(forKey: "baseCarbs") }
        set { UserDefaults.standard.set(newValue, forKey: "baseCarbs") }
    }
    var baseFat: Int {
        get { UserDefaults.standard.integer(forKey: "baseFat") == 0 ? 65 : UserDefaults.standard.integer(forKey: "baseFat") }
        set { UserDefaults.standard.set(newValue, forKey: "baseFat") }
    }
    
    var waterIntakeMl: Double = 0
    
    init() {
        self.waterIntakeMl = UserDefaults.standard.double(forKey: "waterIntakeMl_\(dateString(for: Date()))")
        Task {
            await HealthKitManager.shared.refreshTodayActivity()
        }
    }
    
    func addWater(amount: Double) {
        waterIntakeMl += amount
        UserDefaults.standard.set(waterIntakeMl, forKey: "waterIntakeMl_\(dateString(for: Date()))")
    }
    
    func removeWater(amount: Double) {
        waterIntakeMl = max(0, waterIntakeMl - amount)
        UserDefaults.standard.set(waterIntakeMl, forKey: "waterIntakeMl_\(dateString(for: Date()))")
    }

    /// Returns water intake for any calendar day.
    /// For today this returns the live @Observable `waterIntakeMl` so SwiftUI
    /// re-renders when the user taps +/−. For past days it reads UserDefaults
    /// directly (no reactivity needed since those values are immutable in the UI).
    func waterIntake(for date: Date) -> Double {
        if Calendar.current.isDateInToday(date) {
            return waterIntakeMl
        }
        return UserDefaults.standard.double(forKey: "waterIntakeMl_\(dateString(for: date))")
    }

    private func dateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
    
    func dailyHealthScore(for date: Date, logs: [FoodLog]) -> Double {
        let dayLogs = logs.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
        guard !dayLogs.isEmpty else { return 0.0 }
        
        var score = 5.0 // Baseline for actively logging
        
        // Calorie adherence (up to 3.0 points)
        let totalCals = dayLogs.reduce(0) { $0 + $1.calories }
        let targetCals = baseCalorieTarget
        let calorieDiff = abs(Double(totalCals) - Double(targetCals)) / Double(targetCals)
        if calorieDiff <= 0.15 {
            score += 3.0
        } else if calorieDiff <= 0.30 {
            score += 1.5
        }
        
        // Protein goal (up to 1.0 point)
        let totalProtein = dayLogs.reduce(0) { $0 + $1.protein }
        if totalProtein >= baseProtein {
            score += 1.0
        } else if totalProtein >= (baseProtein / 2) {
            score += 0.5
        }
        
        // Water goal (up to 1.0 point)
        let water = waterIntake(for: date)
        // assuming water goal is 2000
        if water >= 2000 {
            score += 1.0
        } else if water >= 1000 {
            score += 0.5
        }
        
        return min(10.0, score)
    }
    
    func dailyHealthScore(logs: [FoodLog]) -> Double {
        return dailyHealthScore(for: Date(), logs: logs)
    }
    
    var enableRollover: Bool {
        get { UserDefaults.standard.object(forKey: "enableRollover") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "enableRollover") }
    }
    
    // Rollover Engine
    func adjustedCalorieTarget(logs: [FoodLog]) -> Int {
        if !enableRollover { return baseCalorieTarget }
        
        // Calculate yesterday's consumption
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        let yesterdayLogs = logs.filter { Calendar.current.isDate($0.date, inSameDayAs: yesterday) }
        
        guard !yesterdayLogs.isEmpty else {
            return baseCalorieTarget // No rollover if nothing logged yesterday
        }
        
        let yesterdayCalories = yesterdayLogs.reduce(0) { $0 + $1.calories }
        let difference = baseCalorieTarget - yesterdayCalories
        
        // Cap positive rollover (under-ate) to +500 to prevent binge cycles
        // Cap negative rollover (over-ate) to -500 to prevent starvation cycles
        let carryOver = max(-500, min(500, difference))
        
        return baseCalorieTarget + carryOver
    }
    
    func todayMacros(logs: [FoodLog]) -> (protein: Int, carbs: Int, fat: Int) {
        let todayLogs = logs.filter { Calendar.current.isDateInToday($0.date) }
        let p = todayLogs.reduce(0) { $0 + $1.protein }
        let c = todayLogs.reduce(0) { $0 + $1.carbs }
        let f = todayLogs.reduce(0) { $0 + $1.fat }
        return (p, c, f)
    }
    
    // MARK: - Widget Synchronization
    func syncToWidget(logs: [FoodLog]) {
        let todayLogs = logs.filter { Calendar.current.isDateInToday($0.date) }
        let cal = todayLogs.reduce(0) { $0 + $1.calories }
        let p = todayLogs.reduce(0) { $0 + $1.protein }
        let c = todayLogs.reduce(0) { $0 + $1.carbs }
        let f = todayLogs.reduce(0) { $0 + $1.fat }
        let activeBurn = Int(HealthKitManager.shared.activeEnergyBurnedToday)
        let rollInActiveBurn = UserDefaults.standard.bool(forKey: "enableActiveBurnInBudget")
        let baseTarget = adjustedCalorieTarget(logs: logs)
        let goal = rollInActiveBurn ? (baseTarget + activeBurn) : baseTarget
        let pGoal = baseProtein > 0 ? baseProtein : 150
        let cGoal = baseCarbs > 0 ? baseCarbs : 200
        let fGoal = baseFat > 0 ? baseFat : 65

        let snapshot = WidgetSnapshotData(
            caloriesConsumed: cal,
            calorieGoal: goal,
            protein: p,
            proteinGoal: pGoal,
            carbs: c,
            carbsGoal: cGoal,
            fat: f,
            fatGoal: fGoal,
            timestamp: Date().timeIntervalSince1970
        )
        WidgetDataManager.writeSnapshot(snapshot)
    }
    
    // Streak Engine
    func currentStreak(logs: [FoodLog]) -> Int {
        let calendar = Calendar.current
        // Get unique dates where a log exists (ignoring time)
        let datesWithLogs = Set(logs.map { calendar.startOfDay(for: $0.date) }).sorted(by: >)
        
        guard !datesWithLogs.isEmpty else { return 0 }
        
        let today = calendar.startOfDay(for: Date())
        var currentCheckDate = datesWithLogs.first!
        
        // If the latest log is older than yesterday, streak is broken
        if calendar.dateComponents([.day], from: currentCheckDate, to: today).day! > 1 {
            return 0
        }
        
        var streak = 0
        for date in datesWithLogs {
            if date == currentCheckDate {
                streak += 1
                currentCheckDate = calendar.date(byAdding: .day, value: -1, to: currentCheckDate)!
            } else {
                break
            }
        }
        
        return streak
    }
    
    // Automated Target Calculation Engine
    func recalculateTargets() {
        let weight = UserDefaults.standard.double(forKey: "userWeight")
        let height = UserDefaults.standard.double(forKey: "userHeight") // in cm
        let age = UserDefaults.standard.integer(forKey: "userAge")
        let activityLevel = UserDefaults.standard.string(forKey: "activityLevel") ?? "Lightly Active"
        let weeklyGoal = UserDefaults.standard.string(forKey: "weeklyGoal") ?? "Maintenance"
        let macroSplit = UserDefaults.standard.string(forKey: "macroSplit") ?? "Balanced"
        
        let w = weight > 0 ? weight : 85.0
        let h = height > 0 ? height : 180.0
        let a = age > 0 ? age : 25
        
        // Mifflin-St Jeor Equation — gender-aware
        // Male constant: +5, Female constant: -161
        let isFemale = UserDefaults.standard.string(forKey: "userSex") == "Female"
        let sexConstant: Double = isFemale ? -161.0 : 5.0
        let bmr = (10.0 * w) + (6.25 * h) - (5.0 * Double(a)) + sexConstant
        
        let multiplier: Double
        switch activityLevel {
        case "Sedentary": multiplier = 1.2
        case "Lightly Active": multiplier = 1.375
        case "Highly Active": multiplier = 1.55
        default: multiplier = 1.375
        }
        
        var tdee = bmr * multiplier
        
        // Weekly Goal Adjustment (-0.5 kg = -550 kcal/day, +0.2 kg = +220 kcal/day)
        switch weeklyGoal {
        case "-0.5 kg/week": tdee -= 550
        case "+0.2 kg/week": tdee += 220
        case "Maintenance": break
        default: break
        }
        
        let newCalorieTarget = max(1200, Int(round(tdee))) // 1200 is bare minimum for safety
        
        // Macro Distribution (Protein 4kcal/g, Carbs 4kcal/g, Fat 9kcal/g)
        var pPct = 0.30
        var cPct = 0.40
        var fPct = 0.30
        
        switch macroSplit {
        case "Balanced":
            pPct = 0.30; cPct = 0.40; fPct = 0.30
        case "High Protein":
            pPct = 0.40; cPct = 0.30; fPct = 0.30
        case "Keto/Low Carb":
            pPct = 0.25; cPct = 0.05; fPct = 0.70
        default:
            break
        }
        
        let newProtein = Int(round((Double(newCalorieTarget) * pPct) / 4.0))
        let newCarbs = Int(round((Double(newCalorieTarget) * cPct) / 4.0))
        let newFat = Int(round((Double(newCalorieTarget) * fPct) / 9.0))
        
        UserDefaults.standard.set(newCalorieTarget, forKey: "dailyCalorieGoal")
        UserDefaults.standard.set(newProtein, forKey: "baseProtein")
        UserDefaults.standard.set(newCarbs, forKey: "baseCarbs")
        UserDefaults.standard.set(newFat, forKey: "baseFat")
        
        syncToWidget(logs: SupabaseManager.shared.savedLogs)
        
        Task.detached {
            await SupabaseManager.shared.saveProfile()
        }
    }
}
