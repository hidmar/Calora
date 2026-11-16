import Foundation

struct FoodIngredient: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var amount: Double
    var unit: String
    var calories: Int
    
    enum CodingKeys: String, CodingKey {
        case id, name, amount, unit, calories
    }
    
    init(id: UUID = UUID(), name: String, amount: Double, unit: String, calories: Int) {
        self.id = id
        self.name = name
        self.amount = amount
        self.unit = unit
        self.calories = calories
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
    
    init(id: UUID = UUID(), userId: UUID? = nil, name: String, calories: Int, protein: Int, carbs: Int, fat: Int, totalWeightGrams: Int? = nil, date: Date, imageUrl: String? = nil, healthScore: Int? = nil, ingredients: [FoodIngredient]? = nil, sugar: Int? = nil, fiber: Int? = nil, sodium: Int? = nil, isFavorite: Bool? = false) {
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
