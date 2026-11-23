import Foundation
import CoreGraphics

struct FoodIngredient: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var amount: Double
    var unit: String
    var calories: Int
    var protein: Int?
    var carbs: Int?
    var fat: Int?
    var box2d: [Double]? // [ymin, xmin, ymax, xmax], 0..1000 or 0..1
    
    enum CodingKeys: String, CodingKey {
        case id, name, amount, unit, calories, protein, carbs, fat, box2d
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        amount: Double,
        unit: String,
        calories: Int,
        protein: Int? = nil,
        carbs: Int? = nil,
        fat: Int? = nil,
        box2d: [Double]? = nil
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.unit = unit
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.box2d = box2d
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? container.decodeIfPresent(UUID.self, forKey: .id)) ?? UUID()
        self.name = (try? container.decode(String.self, forKey: .name)) ?? "Ingredient"
        
        if let dbl = try? container.decode(Double.self, forKey: .amount) {
            self.amount = dbl
        } else if let intVal = try? container.decode(Int.self, forKey: .amount) {
            self.amount = Double(intVal)
        } else if let str = try? container.decode(String.self, forKey: .amount), let dbl = Double(str) {
            self.amount = dbl
        } else {
            self.amount = 1.0
        }
        
        self.unit = (try? container.decode(String.self, forKey: .unit)) ?? "g"
        
        if let cal = try? container.decode(Int.self, forKey: .calories) {
            self.calories = cal
        } else if let dbl = try? container.decode(Double.self, forKey: .calories) {
            self.calories = Int(dbl)
        } else if let str = try? container.decode(String.self, forKey: .calories), let cal = Int(str) {
            self.calories = cal
        } else {
            self.calories = 0
        }
        
        self.protein = try? container.decodeIfPresent(Int.self, forKey: .protein)
        self.carbs = try? container.decodeIfPresent(Int.self, forKey: .carbs)
        self.fat = try? container.decodeIfPresent(Int.self, forKey: .fat)
        self.box2d = try? container.decodeIfPresent([Double].self, forKey: .box2d)
    }
    
    /// Estimated gram weight for standard display
    var displayGrams: Int {
        let u = unit.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if u == "g" || u == "gram" || u == "grams" {
            return Int(round(amount))
        } else if u == "kg" {
            return Int(round(amount * 1000))
        } else if u == "oz" {
            return Int(round(amount * 28.35))
        } else if u == "ml" || u == "milliliter" || u == "milliliters" {
            return Int(round(amount))
        } else if u == "cup" || u == "cups" {
            return Int(round(amount * 240))
        } else if u == "tbsp" || u == "tablespoon" {
            return Int(round(amount * 15))
        } else if u == "tsp" || u == "teaspoon" {
            return Int(round(amount * 5))
        }
        return Int(round(amount))
    }
    
    /// Normalized bounding box (0.0...1.0) for plate segmentation overlay
    var normalizedRect: CGRect? {
        guard let box = box2d, box.count == 4 else { return nil }
        var ymin = box[0]
        var xmin = box[1]
        var ymax = box[2]
        var xmax = box[3]
        
        // If values are 0...1000 scale, normalize to 0.0...1.0
        if ymin > 1.0 || xmin > 1.0 || ymax > 1.0 || xmax > 1.0 {
            ymin /= 1000.0
            xmin /= 1000.0
            ymax /= 1000.0
            xmax /= 1000.0
        }
        
        let w = max(0.01, min(1.0, xmax - xmin))
        let h = max(0.01, min(1.0, ymax - ymin))
        let x = max(0.0, min(1.0, xmin))
        let y = max(0.0, min(1.0, ymin))
        return CGRect(x: x, y: y, width: w, height: h)
    }
}

struct FoodLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var userId: UUID?
    var name: String
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var totalWeightGrams: Int?
    var date: Date
    var imageUrl: String? // Base64 or URL
    var healthScore: Int?
    var ingredients: [FoodIngredient]?
    
    // Micronutrients
    var sugar: Int?
    var fiber: Int?
    var sodium: Int?
    
    // Social / Favorites
    var isFavorite: Bool? = false
    
    // Extended Intelligence Features
    var coachTip: String?
    var satietyScore: Int?       // 1-10
    var energyDuration: String? // e.g. "Sustained ~4 hours"
    var glycemicImpact: String? // e.g. "Low Glucose Spike"
    var scaleReference: String? // e.g. "Calibrated via standard plate rim (~26cm)"
    
    /// Total weight of the meal in grams.
    var totalWeight: Int {
        if let explicit = totalWeightGrams, explicit > 0 {
            return explicit
        }
        if let ingredients = ingredients, !ingredients.isEmpty {
            let sum = ingredients.reduce(0.0) { acc, ing in
                let u = ing.unit.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                if u == "g" || u == "gram" || u == "grams" {
                    return acc + ing.amount
                } else if u == "kg" {
                    return acc + ing.amount * 1000.0
                } else if u == "oz" {
                    return acc + ing.amount * 28.35
                } else if u == "ml" || u == "milliliter" || u == "milliliters" {
                    return acc + ing.amount
                } else if u == "cup" || u == "cups" {
                    return acc + ing.amount * 240.0
                } else if u == "tbsp" || u == "tablespoon" {
                    return acc + ing.amount * 15.0
                } else if u == "tsp" || u == "teaspoon" {
                    return acc + ing.amount * 5.0
                }
                return acc
            }
            if sum > 0 {
                return Int(round(sum))
            }
        }
        let macroSum = protein + carbs + fat
        if macroSum > 0 {
            return max(30, Int(round(Double(macroSum) * 2.5)))
        } else if calories > 0 {
            return max(30, Int(round(Double(calories) / 1.5)))
        }
        return 0
    }
    
    var resolvedCoachTip: String {
        if let tip = coachTip, !tip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return tip
        }
        if protein >= 35 {
            return "Excellent protein density to fuel muscle recovery and satiety. You could sprinkle 1 tbsp of chia seeds or pumpkin seeds for extra dietary fiber and healthy omega-3s!"
        } else if (fiber ?? 0) >= 8 {
            return "Incredible fiber intake! This promotes steady gut microbiome health and prevents glucose spikes. Remember to drink plenty of water to optimize digestion."
        } else if calories > 700 {
            return "Substantial energy meal! Pairing with a light 10-minute post-meal walk can help blunt the postprandial glucose curve and boost metabolic uptake."
        } else {
            return "Great balance of macros! For a quick micronutrient upgrade, try topping with a pinch of hemp seeds or a handful of fresh spinach."
        }
    }
    
    var resolvedSatietyScore: Int {
        if let score = satietyScore, score >= 1 && score <= 10 {
            return score
        }
        let pBonus = min(5, Double(protein) / 8.0)
        let fBonus = min(3, Double(fiber ?? 2) / 2.5)
        let total = 2.5 + pBonus + fBonus
        return min(10, max(3, Int(round(total))))
    }
    
    var resolvedEnergyDuration: String {
        if let d = energyDuration, !d.isEmpty { return d }
        if protein >= 25 && fat >= 10 {
            return "Sustained ~3.5 – 4.5 hrs"
        } else if carbs > 60 && protein < 15 {
            return "Quick surge ~1.5 – 2 hrs"
        } else {
            return "Steady ~2.5 – 3.5 hrs"
        }
    }
    
    var resolvedGlycemicImpact: String {
        if let g = glycemicImpact, !g.isEmpty { return g }
        if (fiber ?? 0) >= 5 || (carbs > 0 && Double(protein) / Double(carbs) >= 0.5) {
            return "Low Spike (Steady)"
        } else if carbs > 50 && (fiber ?? 0) < 3 {
            return "Moderate Rise"
        } else {
            return "Stable Glycemic Curve"
        }
    }
    
    var resolvedScaleReference: String {
        if let r = scaleReference, !r.isEmpty { return r }
        return "Calibrated via standard plate rim (~26cm)"
    }
    
    init(
        id: UUID = UUID(),
        userId: UUID? = nil,
        name: String,
        calories: Int,
        protein: Int,
        carbs: Int,
        fat: Int,
        totalWeightGrams: Int? = nil,
        date: Date,
        imageUrl: String? = nil,
        healthScore: Int? = nil,
        ingredients: [FoodIngredient]? = nil,
        sugar: Int? = nil,
        fiber: Int? = nil,
        sodium: Int? = nil,
        isFavorite: Bool? = false,
        coachTip: String? = nil,
        satietyScore: Int? = nil,
        energyDuration: String? = nil,
        glycemicImpact: String? = nil,
        scaleReference: String? = nil
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.totalWeightGrams = totalWeightGrams
        self.date = date
        self.imageUrl = imageUrl
        self.healthScore = healthScore
        self.ingredients = ingredients
        self.sugar = sugar
        self.fiber = fiber
        self.sodium = sodium
        self.isFavorite = isFavorite
        self.coachTip = coachTip
        self.satietyScore = satietyScore
        self.energyDuration = energyDuration
        self.glycemicImpact = glycemicImpact
        self.scaleReference = scaleReference
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name, calories, protein, carbs, fat, date
        case totalWeightGrams = "total_weight_grams"
        case imageUrl = "image_url"
        case healthScore = "health_score"
        case ingredients, sugar, fiber, sodium
        case isFavorite = "is_favorite"
        case coachTip = "coach_tip"
        case satietyScore = "satiety_score"
        case energyDuration = "energy_duration"
        case glycemicImpact = "glycemic_impact"
        case scaleReference = "scale_reference"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? container.decodeIfPresent(UUID.self, forKey: .id)) ?? UUID()
        userId = try? container.decodeIfPresent(UUID.self, forKey: .userId)
        name = (try? container.decodeIfPresent(String.self, forKey: .name)) ?? "Unknown"
        calories = (try? container.decodeIfPresent(Int.self, forKey: .calories)) ?? 0
        protein = (try? container.decodeIfPresent(Int.self, forKey: .protein)) ?? 0
        carbs = (try? container.decodeIfPresent(Int.self, forKey: .carbs)) ?? 0
        fat = (try? container.decodeIfPresent(Int.self, forKey: .fat)) ?? 0
        totalWeightGrams = try? container.decodeIfPresent(Int.self, forKey: .totalWeightGrams)
        
        if let dateString = try? container.decode(String.self, forKey: .date) {
            date = FoodLog.parseDate(dateString) ?? Date()
        } else if let dateDouble = try? container.decode(Double.self, forKey: .date) {
            date = Date(timeIntervalSinceReferenceDate: dateDouble)
        } else {
            date = Date()
        }
        
        imageUrl = try? container.decodeIfPresent(String.self, forKey: .imageUrl)
        healthScore = try? container.decodeIfPresent(Int.self, forKey: .healthScore)
        ingredients = try? container.decodeIfPresent([FoodIngredient].self, forKey: .ingredients)
        sugar = try? container.decodeIfPresent(Int.self, forKey: .sugar)
        fiber = try? container.decodeIfPresent(Int.self, forKey: .fiber)
        sodium = try? container.decodeIfPresent(Int.self, forKey: .sodium)
        isFavorite = try? container.decodeIfPresent(Bool.self, forKey: .isFavorite)
        coachTip = try? container.decodeIfPresent(String.self, forKey: .coachTip)
        satietyScore = try? container.decodeIfPresent(Int.self, forKey: .satietyScore)
        energyDuration = try? container.decodeIfPresent(String.self, forKey: .energyDuration)
        glycemicImpact = try? container.decodeIfPresent(String.self, forKey: .glycemicImpact)
        scaleReference = try? container.decodeIfPresent(String.self, forKey: .scaleReference)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(userId, forKey: .userId)
        try container.encode(name, forKey: .name)
        try container.encode(calories, forKey: .calories)
        try container.encode(protein, forKey: .protein)
        try container.encode(carbs, forKey: .carbs)
        try container.encode(fat, forKey: .fat)
        try container.encodeIfPresent(totalWeightGrams, forKey: .totalWeightGrams)
        
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        try container.encode(formatter.string(from: date), forKey: .date)
        
        try container.encodeIfPresent(imageUrl, forKey: .imageUrl)
        try container.encodeIfPresent(healthScore, forKey: .healthScore)
        try container.encodeIfPresent(ingredients, forKey: .ingredients)
        try container.encodeIfPresent(sugar, forKey: .sugar)
        try container.encodeIfPresent(fiber, forKey: .fiber)
        try container.encodeIfPresent(sodium, forKey: .sodium)
        try container.encodeIfPresent(isFavorite, forKey: .isFavorite)
        try container.encodeIfPresent(coachTip, forKey: .coachTip)
        try container.encodeIfPresent(satietyScore, forKey: .satietyScore)
        try container.encodeIfPresent(energyDuration, forKey: .energyDuration)
        try container.encodeIfPresent(glycemicImpact, forKey: .glycemicImpact)
        try container.encodeIfPresent(scaleReference, forKey: .scaleReference)
    }
    
    static func parseDate(_ string: String) -> Date? {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = isoFormatter.date(from: string) { return d }
        
        isoFormatter.formatOptions = [.withInternetDateTime]
        if let d = isoFormatter.date(from: string) { return d }
        
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSSZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ssZZZZZ",
            "yyyy-MM-dd HH:mm:ssZZZZZ",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd"
        ]
        for f in formats {
            df.dateFormat = f
            if let d = df.date(from: string) { return d }
        }
        return nil
    }
}
