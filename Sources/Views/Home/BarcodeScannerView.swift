import SwiftUI
import AVFoundation

struct BarcodeScannerView: View {
    @Environment(\.dismiss) var dismiss
    @State private var isScanning = true
    @State private var isFetching = false
    @State private var isTorchOn = false
    @State private var resultLog: FoodLog?
    @State private var showNotFoundAlert = false
    @State private var showResults = false
    
    @AppStorage("freeScans") private var freeScans: Int = 3
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false
    @State private var showPaywall = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // Camera Feed
            if isScanning {
                ScannerView(isTorchOn: isTorchOn) { code in
                    fetchProduct(barcode: code)
                }
                .ignoresSafeArea()
            }
            
            // Viewfinder HUD
            VStack {
                // Top Header Bar
                HStack {
                    Button(action: {
                        HapticManager.shared.soft()
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text("Scan Barcode")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.6), radius: 8)
                    
                    Spacer()
                    
                    Button(action: {
                        HapticManager.shared.action()
                        isTorchOn.toggle()
                    }) {
                        Image(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(isTorchOn ? Color(hex: "F5C842") : .white)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                
                Spacer()
                
                // Center Reticle
                VStack(spacing: 18) {
                    BarcodeReticleView()
                    
                    Text("Align barcode within frame")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
                }
                
                Spacer()

                // Quick switch back to AI Food Camera
                HStack(spacing: 6) {
                    Button(action: {
                        HapticManager.shared.selectionChange()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            NavigationCoordinator.shared.showCameraScanner = true
                        }
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: "viewfinder")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Scan Food")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                    }

                    HStack(spacing: 5) {
                        Image(systemName: "barcode.viewfinder")
                            .font(.system(size: 12, weight: .bold))
                        Text("Barcode")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(Color(hex: "111113"))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Color.white)
                    .clipShape(Capsule())
                }
                .padding(4)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                .padding(.bottom, 34)
            }
            
            // Loading Overlay
            if isFetching {
                ZStack {
                    Color.black.opacity(0.7).ignoresSafeArea()
                    PulsingLogoView(text: "Searching Database...")
                }
                .transition(.opacity)
            }
        }
        .sheet(isPresented: $showResults, onDismiss: {
            isScanning = true
        }) {
            if let result = resultLog {
                ResultsView(foodLog: result)
            }
        }
        .sheet(isPresented: $showPaywall, onDismiss: {
            isScanning = true
        }) {
            PaywallMockView()
        }
        .alert("Product Not Found", isPresented: $showNotFoundAlert) {
            Button("Use AI Camera", role: .cancel) {
                dismiss()
            }
            Button("Try Again") {
                isScanning = true
            }
        } message: {
            Text("We couldn't find this barcode in the database. You can try snapping a photo of the food instead.")
        }
    }
    
    private static let barcodeSession: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 10
        cfg.timeoutIntervalForResource = 15
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg)
    }()

    private func fetchProduct(barcode: String) {
        if !hasLifetimePremium && freeScans <= 0 {
            isScanning = false
            showPaywall = true
            SuperwallManager.shared.showPaywall()
            return
        }
        
        isScanning = false
        isFetching = true
        HapticManager.shared.confirm()
        
        if !hasLifetimePremium { freeScans -= 1 }
        
        Task {
            // 1. Check persistent local barcode cache first for 0ms repeat scans
            if let cached = await BarcodeCache.shared.get(barcode: barcode) {
                let freshLog = FoodLog(
                    id: UUID(),
                    userId: AuthManager.shared.currentUser?.id,
                    name: cached.name,
                    calories: cached.calories,
                    protein: cached.protein,
                    carbs: cached.carbs,
                    fat: cached.fat,
                    totalWeightGrams: cached.totalWeightGrams,
                    date: Date(),
                    imageUrl: cached.imageUrl,
                    healthScore: cached.healthScore,
                    ingredients: cached.ingredients,
                    sugar: cached.sugar,
                    fiber: cached.fiber,
                    sodium: cached.sodium
                )
                await MainActor.run {
                    self.isFetching = false
                    HapticManager.shared.mealLogged()
                    self.resultLog = freshLog
                    self.showResults = true
                }
                return
            }

            // 2. OpenFoodFacts v2 with strict field projection (~2KB vs ~100KB payload)
            let fields = "product_name,product_name_en,generic_name,image_front_url,image_url,image_front_small_url,quantity,serving_size,serving_quantity,nutriscore_grade,ingredients_text,nutriments"
            let urlString = "https://world.openfoodfacts.org/api/v2/product/\(barcode).json?fields=\(fields)"
            guard let url = URL(string: urlString) else {
                await MainActor.run {
                    self.isFetching = false
                    self.showNotFoundAlert = true
                }
                return
            }
            
            var request = URLRequest(url: url)
            request.setValue("Calora-iOS/1.0", forHTTPHeaderField: "User-Agent")
            
            do {
                let (data, _) = try await Self.barcodeSession.data(for: request)
                let decodedResponse = try JSONDecoder().decode(OpenFoodFactsResponse.self, from: data)
                
                if decodedResponse.status == 1, let product = decodedResponse.product {
                    let log = buildFoodLog(from: product, userId: AuthManager.shared.currentUser?.id)
                    await BarcodeCache.shared.set(log, for: barcode)
                    
                    await MainActor.run {
                        self.isFetching = false
                        HapticManager.shared.mealLogged()
                        self.resultLog = log
                        self.showResults = true
                    }
                } else {
                    await MainActor.run {
                        self.isFetching = false
                        self.showNotFoundAlert = true
                    }
                }
            } catch {
                print("Barcode fetch failed: \(error)")
                await MainActor.run {
                    self.isFetching = false
                    self.showNotFoundAlert = true
                }
            }
        }
    }

    private func buildFoodLog(from product: OFFProduct, userId: UUID?) -> FoodLog {
        let nutriments = product.nutriments
        let parsedServingFromString = Self.parseGrams(from: product.servingSize)
        let explicitServingGrams: Double? = {
            if let sq = product.servingQuantity, sq >= 1, sq <= 2000 {
                return sq
            }
            if let parsed = parsedServingFromString, parsed >= 1, parsed <= 2000 {
                return parsed
            }
            return nil
        }()

        let energy: Double
        let protein: Double
        let carbs: Double
        let fat: Double
        let sugar: Double
        let fiber: Double
        let sodium: Double
        let resolvedWeight: Int

        if let kcalServing = nutriments?.energyKcalServing {
            energy = kcalServing
            protein = nutriments?.proteinsServing ?? 0
            carbs = nutriments?.carbohydratesServing ?? 0
            fat = nutriments?.fatServing ?? 0
            sugar = nutriments?.sugarsServing ?? 0
            fiber = nutriments?.fiberServing ?? 0
            sodium = nutriments?.sodiumServing ?? 0
            resolvedWeight = Int(round(explicitServingGrams ?? 100))
        } else if let servingGrams = explicitServingGrams {
            let factor = servingGrams / 100.0
            energy = (nutriments?.energyKcal ?? 0) * factor
            protein = (nutriments?.proteins ?? 0) * factor
            carbs = (nutriments?.carbohydrates ?? 0) * factor
            fat = (nutriments?.fat ?? 0) * factor
            sugar = (nutriments?.sugars ?? 0) * factor
            fiber = (nutriments?.fiber ?? 0) * factor
            sodium = (nutriments?.sodium ?? 0) * factor
            resolvedWeight = Int(round(servingGrams))
        } else {
            energy = nutriments?.energyKcal ?? 0
            protein = nutriments?.proteins ?? 0
            carbs = nutriments?.carbohydrates ?? 0
            fat = nutriments?.fat ?? 0
            sugar = nutriments?.sugars ?? 0
            fiber = nutriments?.fiber ?? 0
            sodium = nutriments?.sodium ?? 0
            resolvedWeight = 100
        }

        // Parse name
        let resolvedName = [product.productName, product.productNameEn, product.genericName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? "Scanned Food"

        let resolvedImage = product.imageFrontUrl ?? product.imageUrl ?? product.imageFrontSmallUrl

        // Parse health score (Nutri-Score A-E or calculated fallback)
        let parsedHealthScore: Int
        switch product.nutriscoreGrade?.lowercased() {
        case "a": parsedHealthScore = 9
        case "b": parsedHealthScore = 8
        case "c": parsedHealthScore = 6
        case "d": parsedHealthScore = 4
        case "e": parsedHealthScore = 2
        default:  parsedHealthScore = protein > 10 ? 8 : 5
        }

        // Parse ingredients list
        var parsedIngredients: [FoodIngredient]? = nil
        if let text = product.ingredientsText, !text.isEmpty {
            let items = text.split(separator: ",").prefix(5).map { sub -> FoodIngredient in
                let cleaned = sub.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "[_*\\[\\]()]", with: "", options: .regularExpression)
                return FoodIngredient(name: cleaned.capitalized, amount: 0, unit: "g", calories: 0)
            }.filter { !$0.name.isEmpty }
            if !items.isEmpty {
                parsedIngredients = items
            }
        }

        return FoodLog(
            userId: userId,
            name: resolvedName,
            calories: Int(round(energy)),
            protein: Int(round(protein)),
            carbs: Int(round(carbs)),
            fat: Int(round(fat)),
            totalWeightGrams: resolvedWeight,
            date: Date(),
            imageUrl: resolvedImage,
            healthScore: parsedHealthScore,
            ingredients: parsedIngredients,
            sugar: Int(round(sugar)),
            fiber: Int(round(fiber)),
            sodium: Int(round(sodium * 1000))
        )
    }

    private static func parseGrams(from text: String?) -> Double? {
        guard let text = text?.lowercased(), !text.isEmpty else { return nil }
        let pattern = #"(\d+(?:[.,]\d+)?)\s*(?:g|ml)\b"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            let numStr = String(text[range]).replacingOccurrences(of: ",", with: ".")
            return Double(numStr)
        }
        let digits = text.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        if let num = Double(digits), num > 0 {
            return num
        }
        return nil
    }
}

// MARK: - Persistent Barcode Cache

private actor BarcodeCache {
    static let shared = BarcodeCache()
    private let maxEntries = 100
    private var entries: [String: FoodLog] = [:]
    private var order: [String] = []
    private var isLoaded = false

    private struct DiskPayload: Codable {
        var order: [String]
        var entries: [String: FoodLog]
    }

    private let cacheURL: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("barcode_cache.json")
    }()

    private func loadIfNeeded() {
        guard !isLoaded else { return }
        isLoaded = true
        guard let data = try? Data(contentsOf: cacheURL),
              let payload = try? JSONDecoder().decode(DiskPayload.self, from: data) else {
            return
        }
        entries = payload.entries
        order = payload.order
    }

    func get(barcode: String) -> FoodLog? {
        loadIfNeeded()
        return entries[barcode]
    }

    func set(_ log: FoodLog, for barcode: String) {
        loadIfNeeded()
        entries[barcode] = log
        order.removeAll { $0 == barcode }
        order.append(barcode)
        while order.count > maxEntries {
            let oldest = order.removeFirst()
            entries.removeValue(forKey: oldest)
        }
        let payload = DiskPayload(order: order, entries: entries)
        if let encoded = try? JSONEncoder().encode(payload) {
            try? encoded.write(to: cacheURL, options: .atomic)
        }
    }
}

// MARK: - Barcode Reticle View

struct BarcodeReticleView: View {
    var body: some View {
        RoundedCornerArcs(armLength: 24, cornerRadius: 22)
            .stroke(
                Color.white.opacity(0.92),
                style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
            )
            .frame(width: 284, height: 176)
            .shadow(color: Color.black.opacity(0.35), radius: 8)
    }
}

private struct RoundedCornerArcs: Shape {
    let armLength: CGFloat
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = min(cornerRadius, rect.width / 2, rect.height / 2)
        let arm = armLength
        var p = Path()

        // Top Left
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + r + arm))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX + r + arm, y: rect.minY))

        // Top Right
        p.move(to: CGPoint(x: rect.maxX - r - arm, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(270), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + r + arm))

        // Bottom Right
        p.move(to: CGPoint(x: rect.maxX, y: rect.maxY - r - arm))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
                 radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX - r - arm, y: rect.maxY))

        // Bottom Left
        p.move(to: CGPoint(x: rect.minX + r + arm, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
                 radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - r - arm))

        return p
    }
}

// MARK: - Open Food Facts Codable Models

struct OpenFoodFactsResponse: Codable {
    let status: Int
    let product: OFFProduct?
}

struct OFFProduct: Codable {
    let productName: String?
    let productNameEn: String?
    let genericName: String?
    let imageUrl: String?
    let imageFrontUrl: String?
    let imageFrontSmallUrl: String?
    let quantity: String?
    let servingSize: String?
    let servingQuantity: Double?
    let nutriscoreGrade: String?
    let ingredientsText: String?
    let nutriments: OFFNutriments?
    
    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case productNameEn = "product_name_en"
        case genericName = "generic_name"
        case imageUrl = "image_url"
        case imageFrontUrl = "image_front_url"
        case imageFrontSmallUrl = "image_front_small_url"
        case quantity
        case servingSize = "serving_size"
        case servingQuantity = "serving_quantity"
        case nutriscoreGrade = "nutriscore_grade"
        case ingredientsText = "ingredients_text"
        case nutriments
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        productName = try container.decodeIfPresent(String.self, forKey: .productName)
        productNameEn = try container.decodeIfPresent(String.self, forKey: .productNameEn)
        genericName = try container.decodeIfPresent(String.self, forKey: .genericName)
        imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        imageFrontUrl = try container.decodeIfPresent(String.self, forKey: .imageFrontUrl)
        imageFrontSmallUrl = try container.decodeIfPresent(String.self, forKey: .imageFrontSmallUrl)
        quantity = try container.decodeIfPresent(String.self, forKey: .quantity)
        servingSize = try container.decodeIfPresent(String.self, forKey: .servingSize)
        nutriscoreGrade = try container.decodeIfPresent(String.self, forKey: .nutriscoreGrade)
        ingredientsText = try container.decodeIfPresent(String.self, forKey: .ingredientsText)
        nutriments = try container.decodeIfPresent(OFFNutriments.self, forKey: .nutriments)

        if let num = try? container.decodeIfPresent(Double.self, forKey: .servingQuantity) {
            servingQuantity = num
        } else if let str = try? container.decodeIfPresent(String.self, forKey: .servingQuantity) {
            servingQuantity = Double(str.replacingOccurrences(of: ",", with: "."))
        } else {
            servingQuantity = nil
        }
    }
}

struct OFFNutriments: Codable {
    let energyKcal: Double?
    let proteins: Double?
    let carbohydrates: Double?
    let fat: Double?
    let sugars: Double?
    let fiber: Double?
    let sodium: Double?
    let energyKcalServing: Double?
    let proteinsServing: Double?
    let carbohydratesServing: Double?
    let fatServing: Double?
    let sugarsServing: Double?
    let fiberServing: Double?
    let sodiumServing: Double?
    
    enum CodingKeys: String, CodingKey {
        case energyKcal = "energy-kcal_100g"
        case proteins = "proteins_100g"
        case carbohydrates = "carbohydrates_100g"
        case fat = "fat_100g"
        case sugars = "sugars_100g"
        case fiber = "fiber_100g"
        case sodium = "sodium_100g"
        case energyKcalServing = "energy-kcal_serving"
        case proteinsServing = "proteins_serving"
        case carbohydratesServing = "carbohydrates_serving"
        case fatServing = "fat_serving"
        case sugarsServing = "sugars_serving"
        case fiberServing = "fiber_serving"
        case sodiumServing = "sodium_serving"
    }
}
