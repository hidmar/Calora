import Foundation

struct UserProfile: Codable, Identifiable {
    var id: UUID
    var userName: String?
    var userHeight: Double?
    var userWeight: Double?
    var targetWeight: Double?
    var userAge: Int?
    var activityLevel: String?
    var weeklyGoal: String?
    var macroSplit: String?
    var hasLifetimePremium: Bool?
    var freeScans: Int?
    var dailyCalorieGoal: Int?
    var baseProtein: Int?
    var baseCarbs: Int?
    var baseFat: Int?
    
    enum CodingKeys: String, CodingKey {
        case id = "user_id"
        case userName = "user_name"
        case userHeight = "height"
        case userWeight = "weight"
        case targetWeight = "target_weight"
        case userAge = "age"
        case activityLevel = "activity_level"
        case weeklyGoal = "weekly_goal"
        case macroSplit = "macro_split"
        case hasLifetimePremium = "has_lifetime_premium"
        case freeScans = "free_scans"
        case dailyCalorieGoal = "daily_calorie_goal"
        case baseProtein = "base_protein"
        case baseCarbs = "base_carbs"
        case baseFat = "base_fat"
    }
}
