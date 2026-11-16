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
                            .foregroundColor(isTorchOn ? Color(hex: "00FFD1") : .white)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                
                Spacer()
                
                // Center Reticle
                VStack(spacing: 20) {
                    BarcodeReticleView()
                    
                    Text("Align barcode within frame")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                }
                
                Spacer()
                Spacer()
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
            let urlString = "https://world.openfoodfacts.org/api/v0/product/\(barcode).json"
            guard let url = URL(string: urlString) else {
                await MainActor.run {
                    self.isFetching = false
                    self.showNotFoundAlert = true
                }
                return
            }
            
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let decodedResponse = try JSONDecoder().decode(OpenFoodFactsResponse.self, from: data)
                
                await MainActor.run {
                    self.isFetching = false
                    
                    if decodedResponse.status == 1, let product = decodedResponse.product {
                        let nutriments = product.nutriments
                        let energy = nutriments?.energyKcal ?? 0
                        let protein = nutriments?.proteins ?? 0
                        let carbs = nutriments?.carbohydrates ?? 0
                        let fat = nutriments?.fat ?? 0
                        let sugar = nutriments?.sugars ?? 0
                        let fiber = nutriments?.fiber ?? 0
                        let sodium = nutriments?.sodium ?? 0
                        
                        // Parse name
                        let rawName = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines)
                        let rawEnName = product.productNameEn?.trimmingCharacters(in: .whitespacesAndNewlines)
                        let rawGeneric = product.genericName?.trimmingCharacters(in: .whitespacesAndNewlines)
                        
                        let resolvedName: String
                        if let n = rawName, !n.isEmpty {
                            resolvedName = n
                        } else if let n = rawEnName, !n.isEmpty {
                            resolvedName = n
                        } else if let n = rawGeneric, !n.isEmpty {
                            resolvedName = n
                        } else {
                            resolvedName = "Scanned Food"
                        }
                        
                        // Parse image
                        let resolvedImage = product.imageFrontUrl ?? product.imageUrl ?? product.imageFrontSmallUrl
                        
                        // Parse total weight
                        var parsedWeight = 100
                        if let quantityStr = product.quantity ?? product.servingSize {
                            let digits = quantityStr.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                            if let num = Int(digits), num > 0 && num <= 5000 {
                                parsedWeight = num
                            }
                        }
                        
                        // Parse health score (Nutri-Score A-E or calculated fallback)
                        let parsedHealthScore: Int
                        if let grade = product.nutriscoreGrade?.lowercased() {
                            switch grade {
                            case "a": parsedHealthScore = 9
                            case "b": parsedHealthScore = 8
                            case "c": parsedHealthScore = 6
                            case "d": parsedHealthScore = 4
                            case "e": parsedHealthScore = 2
                            default:  parsedHealthScore = protein > 10 ? 8 : 5
                            }
                        } else {
                            parsedHealthScore = protein > 10 ? 8 : 5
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
                        
                        let log = FoodLog(
                            userId: AuthManager.shared.currentUser?.id,
                            name: resolvedName,
                            calories: Int(energy),
                            protein: Int(protein),
                            carbs: Int(carbs),
                            fat: Int(fat),
                            totalWeightGrams: parsedWeight,
                            date: Date(),
                            imageUrl: resolvedImage,
                            healthScore: parsedHealthScore,
                            ingredients: parsedIngredients,
                            sugar: Int(sugar),
                            fiber: Int(fiber),
                            sodium: Int(sodium * 1000)
                        )
                        
                        HapticManager.shared.mealLogged()
                        self.resultLog = log
                        self.showResults = true
                    } else {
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
}

// MARK: - Barcode Reticle View

struct BarcodeReticleView: View {
    var body: some View {
        ZStack {
            // High-tech corner brackets
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let len: CGFloat = 24
                let stroke: CGFloat = 3.5
                let col = Color(hex: "00FFD1")
                
                // Top Left
                Path { p in
                    p.move(to: CGPoint(x: 0, y: len))
                    p.addLine(to: CGPoint(x: 0, y: 0))
                    p.addLine(to: CGPoint(x: len, y: 0))
                }.stroke(col, style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
                
                // Top Right
                Path { p in
                    p.move(to: CGPoint(x: w - len, y: 0))
                    p.addLine(to: CGPoint(x: w, y: 0))
                    p.addLine(to: CGPoint(x: w, y: len))
                }.stroke(col, style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
                
                // Bottom Left
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h - len))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.addLine(to: CGPoint(x: len, y: h))
                }.stroke(col, style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
                
                // Bottom Right
                Path { p in
                    p.move(to: CGPoint(x: w - len, y: h))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: w, y: h - len))
                }.stroke(col, style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
            }
            .frame(width: 280, height: 180)
            .shadow(color: Color(hex: "00FFD1").opacity(0.6), radius: 8)
            
            // Sweeping neon laser
            LaserScannerView()
                .frame(width: 270, height: 170)
                .clipped()
        }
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
        case nutriscoreGrade = "nutriscore_grade"
        case ingredientsText = "ingredients_text"
        case nutriments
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
    
    enum CodingKeys: String, CodingKey {
        case energyKcal = "energy-kcal_100g"
        case proteins = "proteins_100g"
        case carbohydrates = "carbohydrates_100g"
        case fat = "fat_100g"
        case sugars = "sugars_100g"
        case fiber = "fiber_100g"
        case sodium = "sodium_100g"
    }
}
