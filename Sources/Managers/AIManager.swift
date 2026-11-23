import Foundation
import SwiftUI
import CryptoKit

// MARK: - Custom Error Types

enum AIError: Error, LocalizedError {
    case rateLimitExceeded(statusCode: Int, body: String)
    case apiError(statusCode: Int, body: String)
    case parseFailure
    case networkTimeout
    case networkLost
    
    var errorDescription: String? {
        switch self {
        case .rateLimitExceeded(let code, _):
            return "The AI is currently experiencing high demand (Code \(code)). Please wait a moment and try again."
        case .apiError(let code, _):
            return "The AI server returned an error (Code \(code)). Please check your connection or try again later."
        case .parseFailure:
            return "Failed to understand the AI's response. Please try describing your meal differently."
        case .networkTimeout:
            return "The AI request timed out. Please check your internet connection and try again."
        case .networkLost:
            return "The network connection was lost during analysis. Please check your connection and try again."
        }
    }
}

// MARK: - Response Cache Entry

/// Thin wrapper so NSCache can hold value-type FoodLog instances.
private final class CachedFoodLog {
    let value: FoodLog
    init(_ value: FoodLog) { self.value = value }
}

// MARK: - AIManager

@Observable
final class AIManager: @unchecked Sendable {
    static let shared = AIManager()

    var isAnalyzing = false
    var currentResult: FoodLog?
    var analysisError: String?

    // Model cascade: primary → fallback
    // gemini-3.5-flash-lite: Sub-second response time with MINIMAL thinking, optimized for vision & nutrition extraction.
    // gemini-3.5-flash: High-precision fallback if lite is overloaded or unavailable.
    private let primaryModel  = "gemini-3.5-flash-lite"
    private let fallbackModel = "gemini-3.5-flash"

    // Keyed by SHA-256 of the prompt string (covers voice transcripts, text queries,
    // and correction queries). Capacity: 50 entries; no disk persistence.
    private let responseCache = NSCache<NSString, CachedFoodLog>()

    // Dedicated URLSession with production-tuned timeouts:
    // 45s request timeout gives ample time over cellular without cutting off active processing.
    // waitsForConnectivity = false ensures immediate feedback if offline instead of a frozen hang.
    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest  = 45
        cfg.timeoutIntervalForResource = 60
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg)
    }()

    private init() {
        responseCache.countLimit = 50
    }

    // MARK: - Cache helpers

    private func cacheKey(for prompt: String) -> NSString {
        let digest = SHA256.hash(data: Data(prompt.utf8))
        return digest.map { String(format: "%02x", $0) }.joined() as NSString
    }

    private func cachedLog(for prompt: String) -> FoodLog? {
        responseCache.object(forKey: cacheKey(for: prompt))?.value
    }

    private func cacheLog(_ log: FoodLog, for prompt: String) {
        responseCache.setObject(CachedFoodLog(log), forKey: cacheKey(for: prompt))
    }

    private struct AIResponse: Codable {
        let name: String
        let calories: Int
        let protein: Int
        let carbs: Int
        let fat: Int
        let totalWeightGrams: Int?
        let healthScore: Int?
        let ingredients: [FoodIngredient]?
        let sugar: Int?
        let fiber: Int?
        let sodium: Int?
        let coachTip: String?
        let satietyScore: Int?
        let energyDuration: String?
        let glycemicImpact: String?
        let scaleReference: String?
    }

    // Meal suggestion structure returned by the suggestions API
    struct MealSuggestion: Identifiable {
        let id = UUID()
        let log: FoodLog
        let reason: String
    }

    private struct AISuggestion: Codable {
        let name: String
        let calories: Int
        let protein: Int
        let carbs: Int
        let fat: Int
        let totalWeightGrams: Int?
        let healthScore: Int?
        let reason: String?
        let ingredients: [FoodIngredient]?
        let sugar: Int?
        let fiber: Int?
        let sodium: Int?
    }

    private struct AISuggestionsResponse: Codable {
        let suggestions: [AISuggestion]
    }

    // MARK: - Core network call (model-aware & low-latency configured)

    private func fetchFromGemini(
        prompt: String,
        imageData: Data? = nil,
        model: String
    ) async throws -> AIResponse {
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"
        guard let url = URL(string: urlString) else {
            throw AIError.parseFailure
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue(Secrets.geminiAPIKey, forHTTPHeaderField: "X-goog-api-key")

        var parts: [[String: Any]] = [["text": prompt]]

        if let data = imageData, !data.isEmpty {
            parts.append([
                "inlineData": [
                    "mimeType": "image/jpeg",
                    "data": data.base64EncodedString()
                ]
            ])
        }

        // CRITICAL: thinkingConfig with thinkingLevel = "MINIMAL" bypasses multi-minute reasoning
        // and produces immediate JSON response in ~1.5s instead of timing out.
        let body: [String: Any] = [
            "contents": [["parts": parts]],
            "generationConfig": [
                "responseMimeType": "application/json",
                "thinkingConfig": [
                    "thinkingLevel": "MINIMAL"
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let responseData: Data
        let response: URLResponse
        do {
            (responseData, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            print("[AIManager] Network error on \(model): \(urlError.localizedDescription) (code: \(urlError.code.rawValue))")
            if urlError.code == .timedOut {
                throw AIError.networkTimeout
            } else if urlError.code == .networkConnectionLost || urlError.code == .notConnectedToInternet {
                throw AIError.networkLost
            }
            throw urlError
        }

        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            let responseBody = String(data: responseData, encoding: .utf8) ?? ""
            let code = httpResponse.statusCode

            print("[AIManager] API error HTTP \(code) on model '\(model)'. Body: \(responseBody)")

            // 429 = rate limit / quota exceeded
            if code == 429 {
                throw AIError.rateLimitExceeded(statusCode: code, body: responseBody)
            }

            // Catch quota/overload signals
            let bodyLower = responseBody.lowercased()
            if code == 503 || bodyLower.contains("quota") || bodyLower.contains("rate limit") || bodyLower.contains("resource_exhausted") || bodyLower.contains("high demand") || bodyLower.contains("overloaded") {
                throw AIError.rateLimitExceeded(statusCode: code, body: responseBody)
            }

            throw AIError.apiError(statusCode: code, body: responseBody)
        }

        // Parse response
        if let json = try JSONSerialization.jsonObject(with: responseData) as? [String: Any],
           let candidates = json["candidates"] as? [[String: Any]],
           let first = candidates.first,
           let content = first["content"] as? [String: Any],
           let contentParts = content["parts"] as? [[String: Any]],
           let text = contentParts.first?["text"] as? String {

            // Extract pure JSON substring if surrounded by markdown or commentary
            let cleanText = extractJSON(from: text)

            guard let jsonData = cleanText.data(using: .utf8) else {
                throw AIError.parseFailure
            }

            return try JSONDecoder().decode(AIResponse.self, from: jsonData)
        }

        throw AIError.parseFailure
    }

    /// Robust JSON extractor to handle any markdown codeblocks or leading/trailing text.
    private func extractJSON(from raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if let startIndex = text.firstIndex(of: "{"),
           let endIndex = text.lastIndex(of: "}") {
            text = String(text[startIndex...endIndex])
        }
        return text
    }

    // MARK: - Reliable Fallback & Retry Cascade

    /// Fast cascade: Tries primary model first. If it fails for ANY reason (network, timeout,
    /// 429 rate limit, or model error), it immediately cascades to fallbackModel.
    /// Performs 1 quick retry if both fail.
    private func fetchWithFallback(prompt: String, imageData: Data? = nil) async throws -> AIResponse {
        let maxRetries = 2
        var lastError: Error = AIError.parseFailure

        for attempt in 0..<maxRetries {
            if attempt > 0 {
                print("[AIManager] Retrying cascade in 1s (attempt \(attempt + 1)/\(maxRetries))…")
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }

            // 1. Try Primary Model (Ultra-fast flash-lite)
            do {
                return try await fetchFromGemini(prompt: prompt, imageData: imageData, model: primaryModel)
            } catch {
                print("[AIManager] Primary model '\(primaryModel)' failed: \(error.localizedDescription). Cascading to '\(fallbackModel)'…")
                lastError = error
            }

            // 2. Cascade immediately to Fallback Model
            do {
                return try await fetchFromGemini(prompt: prompt, imageData: imageData, model: fallbackModel)
            } catch {
                print("[AIManager] Fallback model '\(fallbackModel)' failed: \(error.localizedDescription)")
                lastError = error
            }
        }

        print("[AIManager] All retries exhausted – propagating error.")
        throw lastError
    }

    // MARK: - Shared prompt builder

    private var nutritionPrompt: String {
        """
        Return ONLY a raw JSON object (no markdown, no backticks) with keys:
        - name: String (Meal title)
        - calories: Int (Total calories)
        - protein: Int (Total protein grams)
        - carbs: Int (Total carbs grams)
        - fat: Int (Total fat grams)
        - totalWeightGrams: Int (Estimated total meal weight in grams)
        - healthScore: Int (1-10 rating)
        - scaleReference: String (Reference calibration cue used, e.g. "Calibrated via standard plate rim (~26cm)" or "Calibrated via utensil perspective")
        - satietyScore: Int (1-10 fullness index based on protein, fiber, and energy density)
        - energyDuration: String (e.g. "Sustained ~3.5 - 4.5 hrs" or "Steady ~3 hrs")
        - glycemicImpact: String (e.g. "Low Glucose Spike", "Steady", "Moderate Rise")
        - coachTip: String (A warm, casual 1-2 sentence iMessage from a personal trainer/nutritionist praising a strong nutritional point and suggesting one positive, friendly tip, e.g. "Solid protein hit here! Next time toss in a spoonful of chia seeds for extra fiber and you're golden. 💪". Sound like a supportive coach texting their client, never clinical or robotic)
        - ingredients: Array of objects with keys:
            - name: String
            - amount: Double (weight or quantity)
            - unit: String (e.g. "g", "ml", "tbsp", "piece")
            - calories: Int
            - protein: Int (grams)
            - carbs: Int (grams)
            - fat: Int (grams)
            - box2d: Array of 4 numbers [ymin, xmin, ymax, xmax] on a 0 to 1000 scale identifying the item's location on the plate
        - sugar: Int (grams)
        - fiber: Int (grams)
        - sodium: Int (milligrams)

        Rules:
        - Volumetric scale calibration: Detect reference objects in view (standard 10-inch plate rim, utensils ~18-20cm, cup, or hands) to accurately estimate volume, density, and gram weight of each ingredient.
        - Segment every distinct food item on the plate and provide realistic bounding boxes and exact gram amounts for each.
        - Coach tip must be encouraging, positive, and suggest an actionable healthy improvement.
        """
    }

    // MARK: - Public API

    func analyzeImage(_ data: Data) async {
        await MainActor.run {
            self.isAnalyzing = true
            self.analysisError = nil
            self.currentResult = nil
        }

        let compressedData = compressImage(data)
        let prompt = "Analyze this food image. \(nutritionPrompt)"

        // Cache image analysis by prompt + image hash
        let cachePrompt = prompt + (SHA256.hash(data: compressedData).map { String(format: "%02x", $0) }.joined())
        if let cached = cachedLog(for: cachePrompt) {
            print("[AIManager] Cache hit for image – skipping API call.")
            await MainActor.run {
                self.isAnalyzing = false
                self.currentResult = cached
            }
            return
        }

        do {
            let decoded = try await fetchWithFallback(prompt: prompt, imageData: compressedData)

            let log = FoodLog(
                userId: AuthManager.shared.currentUser?.id,
                name: decoded.name,
                calories: decoded.calories,
                protein: decoded.protein,
                carbs: decoded.carbs,
                fat: decoded.fat,
                totalWeightGrams: decoded.totalWeightGrams,
                date: Date(),
                imageUrl: compressedData.isEmpty ? nil : compressedData.base64EncodedString(),
                healthScore: decoded.healthScore,
                ingredients: decoded.ingredients,
                sugar: decoded.sugar,
                fiber: decoded.fiber,
                sodium: decoded.sodium,
                coachTip: decoded.coachTip,
                satietyScore: decoded.satietyScore,
                energyDuration: decoded.energyDuration,
                glycemicImpact: decoded.glycemicImpact,
                scaleReference: decoded.scaleReference
            )

            cacheLog(log, for: cachePrompt)

            await MainActor.run {
                self.isAnalyzing = false
                self.currentResult = log
            }

        } catch {
            print("[AIManager] Image analysis failed: \(error)")
            await MainActor.run {
                self.isAnalyzing = false
                self.analysisError = error.localizedDescription
                self.currentResult = nil
            }
        }
    }

    func analyzeText(_ mealDescription: String) async {
        await MainActor.run {
            self.isAnalyzing = true
            self.analysisError = nil
            self.currentResult = nil
        }

        let prompt = "Analyze this food description: \"\(mealDescription)\". \(nutritionPrompt)"

        if let cached = cachedLog(for: prompt) {
            print("[AIManager] Cache hit for text – skipping API call.")
            await MainActor.run {
                self.isAnalyzing = false
                self.currentResult = cached
            }
            return
        }

        do {
            let decoded = try await fetchWithFallback(prompt: prompt)

            let log = FoodLog(
                userId: AuthManager.shared.currentUser?.id,
                name: decoded.name,
                calories: decoded.calories,
                protein: decoded.protein,
                carbs: decoded.carbs,
                fat: decoded.fat,
                totalWeightGrams: decoded.totalWeightGrams,
                date: Date(),
                imageUrl: nil,
                healthScore: decoded.healthScore,
                ingredients: decoded.ingredients,
                sugar: decoded.sugar,
                fiber: decoded.fiber,
                sodium: decoded.sodium,
                coachTip: decoded.coachTip,
                satietyScore: decoded.satietyScore,
                energyDuration: decoded.energyDuration,
                glycemicImpact: decoded.glycemicImpact,
                scaleReference: decoded.scaleReference
            )

            cacheLog(log, for: prompt)

            await MainActor.run {
                self.isAnalyzing = false
                self.currentResult = log
            }

        } catch {
            print("[AIManager] Text analysis failed: \(error)")
            await MainActor.run {
                self.isAnalyzing = false
                self.analysisError = error.localizedDescription
                self.currentResult = nil
            }
        }
    }

    /// Rapid 1-tap voice / text micro-turn refinement (e.g. "ate half", "cooked with 1 tbsp butter", "added 2 eggs")
    func refineFoodLog(currentLog: FoodLog, note: String) async -> FoodLog? {
        let ingredientSummary = currentLog.ingredients?.map { ing in
            "\(ing.name): \(Int(ing.amount))\(ing.unit) (\(ing.calories) kcal, P:\(ing.protein ?? 0)g C:\(ing.carbs ?? 0)g F:\(ing.fat ?? 0)g)"
        }.joined(separator: "; ") ?? "None itemized"

        let prompt = """
        The user wants to refine an already logged meal.
        Existing meal:
        - Title: "\(currentLog.name)"
        - Calories: \(currentLog.calories) kcal | Protein: \(currentLog.protein)g | Carbs: \(currentLog.carbs)g | Fat: \(currentLog.fat)g
        - Total Weight: \(currentLog.totalWeight)g
        - Current ingredients: \(ingredientSummary)

        User's refinement adjustment:
        "\(note)"

        Update all values accurately according to this adjustment (recalculate totals, ingredients with exact grams, calories, protein, carbs, fat, satiety score, energy duration, glycemic impact, and coach tip).
        \(nutritionPrompt)
        """

        do {
            let decoded = try await fetchWithFallback(prompt: prompt)
            return FoodLog(
                id: currentLog.id,
                userId: currentLog.userId,
                name: decoded.name,
                calories: decoded.calories,
                protein: decoded.protein,
                carbs: decoded.carbs,
                fat: decoded.fat,
                totalWeightGrams: decoded.totalWeightGrams ?? currentLog.totalWeightGrams,
                date: currentLog.date,
                imageUrl: currentLog.imageUrl,
                healthScore: decoded.healthScore ?? currentLog.healthScore,
                ingredients: decoded.ingredients ?? currentLog.ingredients,
                sugar: decoded.sugar ?? currentLog.sugar,
                fiber: decoded.fiber ?? currentLog.fiber,
                sodium: decoded.sodium ?? currentLog.sodium,
                isFavorite: currentLog.isFavorite,
                coachTip: decoded.coachTip ?? currentLog.coachTip,
                satietyScore: decoded.satietyScore ?? currentLog.satietyScore,
                energyDuration: decoded.energyDuration ?? currentLog.energyDuration,
                glycemicImpact: decoded.glycemicImpact ?? currentLog.glycemicImpact,
                scaleReference: decoded.scaleReference ?? currentLog.scaleReference
            )
        } catch {
            print("[AIManager] refineFoodLog failed: \(error)")
            return nil
        }
    }

    /// Re-analyzes a food log using a user-provided correction (e.g. "it was crispy chicken, not fish")
    func analyzeCorrection(correction: String, existingLog: FoodLog) async -> FoodLog? {
        let ingredientList = existingLog.ingredients?.map { "\($0.name) (\($0.amount)\($0.unit))" }.joined(separator: ", ") ?? "unknown"

        let prompt = """
        The user originally logged a meal called "\(existingLog.name)" with these ingredients: \(ingredientList).
        The user says: "\(correction)".
        Please re-analyze the corrected meal and return updated nutrition data.
        \(nutritionPrompt)
        """

        if let cached = cachedLog(for: prompt) {
            print("[AIManager] Cache hit for meal correction – skipping API call.")
            return FoodLog(
                id: existingLog.id,
                userId: existingLog.userId,
                name: cached.name,
                calories: cached.calories,
                protein: cached.protein,
                carbs: cached.carbs,
                fat: cached.fat,
                totalWeightGrams: cached.totalWeightGrams ?? existingLog.totalWeightGrams,
                date: existingLog.date,
                imageUrl: existingLog.imageUrl,
                healthScore: cached.healthScore,
                ingredients: cached.ingredients,
                sugar: cached.sugar,
                fiber: cached.fiber,
                sodium: cached.sodium,
                coachTip: cached.coachTip ?? existingLog.coachTip,
                satietyScore: cached.satietyScore ?? existingLog.satietyScore,
                energyDuration: cached.energyDuration ?? existingLog.energyDuration,
                glycemicImpact: cached.glycemicImpact ?? existingLog.glycemicImpact,
                scaleReference: cached.scaleReference ?? existingLog.scaleReference
            )
        }

        do {
            let decoded = try await fetchWithFallback(prompt: prompt)
            let correctedLog = FoodLog(
                id: existingLog.id,
                userId: existingLog.userId,
                name: decoded.name,
                calories: decoded.calories,
                protein: decoded.protein,
                carbs: decoded.carbs,
                fat: decoded.fat,
                totalWeightGrams: decoded.totalWeightGrams ?? existingLog.totalWeightGrams,
                date: existingLog.date,
                imageUrl: existingLog.imageUrl,
                healthScore: decoded.healthScore,
                ingredients: decoded.ingredients,
                sugar: decoded.sugar,
                fiber: decoded.fiber,
                sodium: decoded.sodium,
                coachTip: decoded.coachTip ?? existingLog.coachTip,
                satietyScore: decoded.satietyScore ?? existingLog.satietyScore,
                energyDuration: decoded.energyDuration ?? existingLog.energyDuration,
                glycemicImpact: decoded.glycemicImpact ?? existingLog.glycemicImpact,
                scaleReference: decoded.scaleReference ?? existingLog.scaleReference
            )
            cacheLog(correctedLog, for: prompt)
            return correctedLog
        } catch {
            print("[AIManager] Correction analysis failed: \(error)")
            return nil
        }
    }

    // MARK: - Image Compression Helper

    private func compressImage(_ data: Data) -> Data {
        #if canImport(UIKit)
        guard let image = UIImage(data: data) else { return data }

        // 768 px cap + 50 % JPEG quality: plenty of visual detail for Gemini vision,
        // producing a compact ~70KB payload for near-instant upload even on LTE.
        let maxSize: CGFloat = 768
        let size = image.size
        let ratio = max(size.width, size.height) / maxSize

        let targetImage: UIImage
        if ratio <= 1.0 {
            targetImage = image
        } else {
            let newSize = CGSize(width: (size.width / ratio).rounded(), height: (size.height / ratio).rounded())
            let renderer = UIGraphicsImageRenderer(size: newSize)
            targetImage = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: newSize))
            }
        }

        return targetImage.jpegData(compressionQuality: 0.50) ?? data
        #else
        return data
        #endif
    }

    // MARK: - Meal Suggestions

    /// Asks Gemini to suggest 3 meals that fit the user's remaining macro budget for the day.
    /// Returns an array of `MealSuggestion` — each is a fully populated `FoodLog` ready to log.
    func analyzeMealSuggestions(
        remainingCalories: Int,
        remainingProtein: Int,
        remainingCarbs: Int,
        remainingFat: Int
    ) async -> [MealSuggestion] {
        let prompt = """
        A user is tracking nutrition today. Their remaining budget for the day is:
        - Calories: \(remainingCalories) kcal
        - Protein: \(remainingProtein)g
        - Carbs: \(remainingCarbs)g
        - Fat: \(remainingFat)g

        Suggest exactly 3 realistic, delicious meal ideas that together would fit reasonably within this budget.
        Return a JSON object with a "suggestions" array. Each suggestion must have:
        - 'name' (String: meal name)
        - 'calories' (Int)
        - 'protein' (Int: grams)
        - 'carbs' (Int: grams)
        - 'fat' (Int: grams)
        - 'healthScore' (Int: 1-10)
        - 'totalWeightGrams' (Int: estimated total weight in grams)
        - 'reason' (String: one-sentence why it fits well, e.g. "High protein, low calorie option")
        - 'ingredients' (Array of objects, each with 'name', 'amount', 'unit', 'calories')
        - 'sugar' (Int: grams)
        - 'fiber' (Int: grams)
        - 'sodium' (Int: milligrams)
        Return only raw JSON. No markdown, no explanation.
        """

        let modelsToTry = [primaryModel, fallbackModel]

        for model in modelsToTry {
            let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"
            guard let url = URL(string: urlString) else { continue }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")
            request.addValue(Secrets.geminiAPIKey, forHTTPHeaderField: "X-goog-api-key")

            let body: [String: Any] = [
                "contents": [["parts": [["text": prompt]]]],
                "generationConfig": [
                    "responseMimeType": "application/json",
                    "thinkingConfig": [
                        "thinkingLevel": "MINIMAL"
                    ]
                ]
            ]

            guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else { continue }
            request.httpBody = httpBody

            do {
                let (responseData, response) = try await session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    continue
                }

                if let json = try JSONSerialization.jsonObject(with: responseData) as? [String: Any],
                   let candidates = json["candidates"] as? [[String: Any]],
                   let first = candidates.first,
                   let content = first["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let text = parts.first?["text"] as? String {

                    let clean = extractJSON(from: text)

                    if let jsonData = clean.data(using: .utf8),
                       let parsed = try? JSONDecoder().decode(AISuggestionsResponse.self, from: jsonData) {
                        return parsed.suggestions.map { s in
                            let log = FoodLog(
                                userId: AuthManager.shared.currentUser?.id,
                                name: s.name,
                                calories: s.calories,
                                protein: s.protein,
                                carbs: s.carbs,
                                fat: s.fat,
                                totalWeightGrams: s.totalWeightGrams,
                                date: Date(),
                                healthScore: s.healthScore,
                                ingredients: s.ingredients,
                                sugar: s.sugar,
                                fiber: s.fiber,
                                sodium: s.sodium
                            )
                            return MealSuggestion(log: log, reason: s.reason ?? "Fits your macro budget")
                        }
                    }
                }
            } catch {
                print("[AIManager] Meal suggestions failed on \(model): \(error)")
            }
        }
        return []
    }
}
