import SwiftUI
import Speech
import AVFoundation

struct ResultsView: View {
    @Environment(\.dismiss) var dismiss
    @State var foodLog: FoodLog
    @State private var showIngredientEditor = false
    @State private var showVoiceRefine = false
    @State private var showSegmentationOverlay = true
    @State private var servingMultiplier: Double = 1.0
    @State private var shareImage: UIImage? = nil
    @State private var showShareSheet = false
    @State private var isFavorited: Bool = false

    // Computed scaled values
    var scaledCalories: Int   { Int(Double(foodLog.calories)  * servingMultiplier) }
    var scaledProtein: Int    { Int(Double(foodLog.protein)   * servingMultiplier) }
    var scaledCarbs: Int      { Int(Double(foodLog.carbs)     * servingMultiplier) }
    var scaledFat: Int        { Int(Double(foodLog.fat)       * servingMultiplier) }
    var scaledWeight: Int     { Int(Double(foodLog.totalWeight) * servingMultiplier) }

    var healthScoreColor: Color {
        guard let s = foodLog.healthScore else { return .gray }
        if s >= 8 { return Color(hex: "4CD964") }
        if s >= 5 { return Color(hex: "F5C842") }
        return Color(hex: "FF7A7A")
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: "0D0D0F").ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // MARK: Hero Image with Plate Segmentation
                    ZStack(alignment: .bottom) {
                        ZStack {
                            FoodImageView(imageUrl: foodLog.imageUrl, mealName: foodLog.name, height: 320)
                                .frame(maxWidth: .infinity)
                                .frame(height: 320)
                                .clipped()

                            // Interactive Plate Segmentation Overlays
                            if showSegmentationOverlay, let ings = foodLog.ingredients {
                                GeometryReader { geo in
                                    ForEach(ings) { ing in
                                        if let rect = ing.normalizedRect {
                                            let w = rect.width * geo.size.width
                                            let h = rect.height * geo.size.height
                                            let x = rect.minX * geo.size.width + w / 2
                                            let y = rect.minY * geo.size.height + h / 2

                                            ZStack(alignment: .topLeading) {
                                                RoundedRectangle(cornerRadius: 10)
                                                    .stroke(Color(hex: "00FFD1"), lineWidth: 2)
                                                    .background(Color(hex: "00FFD1").opacity(0.12))
                                                    .frame(width: w, height: h)

                                                HStack(spacing: 4) {
                                                    Text(ing.name)
                                                        .font(.system(size: 11, weight: .bold))
                                                    Text("• \(ing.displayGrams)g")
                                                        .font(.system(size: 10, weight: .semibold))
                                                }
                                                .foregroundColor(.black)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color(hex: "00FFD1"))
                                                .clipShape(Capsule())
                                                .shadow(color: Color.black.opacity(0.4), radius: 4)
                                                .offset(x: 4, y: -12)
                                            }
                                            .position(x: x, y: y)
                                        }
                                    }
                                }
                                .frame(height: 320)
                                .transition(.opacity)
                            }
                        }
                        .cornerRadius(30, corners: [.bottomLeft, .bottomRight])
                        .ignoresSafeArea(edges: .top)

                        // Gradient fade at bottom of hero
                        LinearGradient(
                            colors: [Color(hex: "0D0D0F"), .clear],
                            startPoint: .bottom,
                            endPoint: .center
                        )
                        .frame(height: 120)
                        .cornerRadius(30, corners: [.bottomLeft, .bottomRight])

                        // Segmentation Toggle Button
                        if foodLog.ingredients?.contains(where: { $0.box2d != nil }) == true {
                            HStack {
                                Spacer()
                                Button(action: {
                                    withAnimation(.spring(response: 0.3)) {
                                        showSegmentationOverlay.toggle()
                                    }
                                    HapticManager.shared.light()
                                }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: showSegmentationOverlay ? "viewfinder.circle.fill" : "viewfinder.circle")
                                            .font(.system(size: 13, weight: .bold))
                                        Text(showSegmentationOverlay ? "Segmentation ON" : "View Items")
                                            .font(.system(size: 11, weight: .bold))
                                    }
                                    .foregroundColor(showSegmentationOverlay ? .black : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(showSegmentationOverlay ? Color(hex: "00FFD1") : Color.black.opacity(0.6))
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
                                }
                                .padding(.trailing, 20)
                                .padding(.bottom, 16)
                            }
                        }
                    }

                    // MARK: Content
                    VStack(alignment: .leading, spacing: 20) {

                        // Title + time + serving stepper
                        VStack(alignment: .leading, spacing: 6) {
                            Text(foodLog.name)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                            HStack {
                                Text(relativeTime(foodLog.date))
                                    .font(.subheadline)
                                    .foregroundColor(Color.white.opacity(0.4))
                                Spacer()
                                // Serving stepper
                                HStack(spacing: 0) {
                                    Button(action: {
                                        if servingMultiplier > 0.5 {
                                            servingMultiplier = (servingMultiplier * 2 - 1) / 2
                                        }
                                    }) {
                                        Image(systemName: "minus")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(.white)
                                            .frame(width: 34, height: 34)
                                    }
                                    Text(servingMultiplier == 1.0 ? "1 serving" : String(format: "×%.1f", servingMultiplier))
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(Color.white.opacity(0.7))
                                        .frame(minWidth: 64)
                                    Button(action: {
                                        servingMultiplier = (servingMultiplier * 2 + 1) / 2
                                    }) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(.white)
                                            .frame(width: 34, height: 34)
                                    }
                                }
                                .background(Color.white.opacity(0.08))
                                .cornerRadius(10)
                            }
                        }

                        // MARK: Utensil & Plate Scale Calibration Badge
                        HStack(spacing: 6) {
                            Image(systemName: "camera.metering.matrix")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "00FFD1"))
                            Text(foodLog.resolvedScaleReference)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.75))
                            Spacer()
                            Text("±5% precision")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(hex: "00FFD1"))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color(hex: "00FFD1").opacity(0.08))
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: "00FFD1").opacity(0.2), lineWidth: 1))

                        // MARK: Calorie & Total Weight Hero Callout
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Calories")
                                    .font(.subheadline)
                                    .foregroundColor(Color.white.opacity(0.5))
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("🔥")
                                        .font(.title)
                                    Text("\(scaledCalories)")
                                        .font(.system(size: 40, weight: .black, design: .rounded))
                                        .foregroundColor(.white)
                                        .contentTransition(.numericText())
                                        .animation(.spring(response: 0.3), value: scaledCalories)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Total Weight")
                                    .font(.subheadline)
                                    .foregroundColor(Color.white.opacity(0.5))
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("⚖️")
                                        .font(.title3)
                                    Text("\(scaledWeight)g")
                                        .font(.system(size: 34, weight: .black, design: .rounded))
                                        .foregroundColor(.white)
                                        .contentTransition(.numericText())
                                        .animation(.spring(response: 0.3), value: scaledWeight)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(20)

                        // MARK: Macro Cards
                        HStack(spacing: 10) {
                            MacroStatBlock(title: "Protein", value: "\(scaledProtein)g", accentColor: Color(hex: "FF7A7A"))
                            MacroStatBlock(title: "Carbs",   value: "\(scaledCarbs)g",  accentColor: Color(hex: "F5C842"))
                            MacroStatBlock(title: "Fats",    value: "\(scaledFat)g",    accentColor: Color(hex: "5EB8FF"))
                        }

                        // MARK: Bio-Feedback & Satiety Card
                        SatietyBioFeedbackCard(log: foodLog)

                        // MARK: Health Score
                        if let score = foodLog.healthScore {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Health Score")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("\(score)/10")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(healthScoreColor)
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.08))
                                        Capsule()
                                            .fill(healthScoreColor)
                                            .frame(width: geo.size.width * CGFloat(score) / 10.0)
                                            .animation(.spring(response: 0.6), value: score)
                                    }
                                }
                                .frame(height: 10)
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }

                        // MARK: Micronutrients (if available)
                        let hasMicros = foodLog.sugar != nil || foodLog.fiber != nil || foodLog.sodium != nil
                        if hasMicros {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Micronutrients")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.white)
                                HStack {
                                    if let s = foodLog.sugar  { MicroStat(label: "Sugar",  value: "\(s)g") }
                                    if let f = foodLog.fiber  { MicroStat(label: "Fiber",  value: "\(f)g") }
                                    if let n = foodLog.sodium { MicroStat(label: "Sodium", value: "\(n)mg") }
                                }
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }

                        // MARK: Detailed Ingredients Breakdown with Grams & Macros
                        if let ingredients = foodLog.ingredients, !ingredients.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Ingredients Breakdown")
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(.white)
                                        Text("\(ingredients.count) components itemized with portion weights")
                                            .font(.system(size: 11))
                                            .foregroundColor(Color.white.opacity(0.45))
                                    }
                                    Spacer()
                                    Button(action: { showIngredientEditor = true }) {
                                        HStack(spacing: 4) {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 11, weight: .semibold))
                                            Text("Edit")
                                                .font(.system(size: 12, weight: .semibold))
                                        }
                                        .foregroundColor(Color.white.opacity(0.75))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.white.opacity(0.08))
                                        .cornerRadius(12)
                                    }
                                }

                                VStack(spacing: 10) {
                                    ForEach(ingredients) { ing in
                                        DetailedIngredientCard(ingredient: ing, totalCalories: scaledCalories)
                                    }
                                }
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }

                        // MARK: Coach's Nutritional Tip
                        CoachTipCard(tip: foodLog.resolvedCoachTip)

                        Spacer().frame(height: 120)
                    }
                    .padding(20)
                }
            }

            // MARK: Close / Favorite / Share row
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(Color.white.opacity(0.7))
                            .shadow(radius: 10)
                    }
                    .padding(20)
                    Spacer()
                    HStack(spacing: 12) {
                        // Favorite toggle
                        Button(action: {
                            HapticManager.shared.soft()
                            isFavorited.toggle()
                            foodLog.isFavorite = isFavorited
                        }) {
                            Image(systemName: isFavorited ? "heart.fill" : "heart")
                                .font(.system(size: 22))
                                .foregroundColor(isFavorited ? Color(hex: "FF7A7A") : Color.white.opacity(0.7))
                                .shadow(radius: 6)
                                .animation(.spring(response: 0.3), value: isFavorited)
                        }
                        // Share button
                        Button(action: {
                            HapticManager.shared.action()
                            shareImage = ShareCardRenderer.render(log: foodLog)
                            showShareSheet = true
                        }) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 20))
                                .foregroundColor(Color.white.opacity(0.7))
                                .shadow(radius: 6)
                        }
                    }
                    .padding(.trailing, 20)
                    .padding(.top, 20)
                }
                Spacer()
            }

            // MARK: Bottom Bar
            VStack {
                Spacer()
                HStack(spacing: 10) {
                    // 1-Tap Voice Refine Button
                    Button(action: { showVoiceRefine = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text("Refine")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(Color(hex: "00FFD1"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(hex: "00FFD1").opacity(0.12))
                        .cornerRadius(30)
                        .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color(hex: "00FFD1").opacity(0.35), lineWidth: 1))
                    }

                    // Edit button
                    Button(action: { showIngredientEditor = true }) {
                        HStack(spacing: 6) {
                            Text("✦")
                            Text("Edit")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(30)
                    }

                    // Done / Save button
                    Button(action: saveFood) {
                        Text("Done")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white)
                            .cornerRadius(30)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
                .background(
                    LinearGradient(colors: [Color(hex: "0D0D0F"), .clear],
                                   startPoint: .bottom, endPoint: .top)
                        .frame(height: 130)
                        .offset(y: 30)
                )
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showVoiceRefine) {
            MealVoiceRefineSheet(foodLog: $foodLog)
        }
        .sheet(isPresented: $showIngredientEditor) {
            IngredientEditSheet(foodLog: $foodLog)
        }
        .sheet(isPresented: $showShareSheet) {
            if let img = shareImage {
                ShareSheet(activityItems: [img])
            }
        }
        .onAppear {
            isFavorited = foodLog.isFavorite ?? false
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let delta = Date().timeIntervalSince(date)
        if delta < 60 { return "Logged just now" }
        if delta < 3600 { return "Logged \(Int(delta/60))m ago" }
        let f = DateFormatter(); f.dateFormat = "h:mma"
        f.amSymbol = "am"; f.pmSymbol = "pm"
        return "Logged at \(f.string(from: date))"
    }

    private func saveFood() {
        HapticManager.shared.mealLogged()
        var logToSave = foodLog
        if logToSave.userId == nil {
            logToSave.userId = AuthManager.shared.currentUser?.id
        }
        logToSave.calories = scaledCalories
        logToSave.protein  = scaledProtein
        logToSave.carbs    = scaledCarbs
        logToSave.fat      = scaledFat
        logToSave.totalWeightGrams = scaledWeight
        logToSave.isFavorite = isFavorited
        
        // Optimistically update memory and disk cache immediately, sync to Supabase in background
        SupabaseManager.shared.saveLog(logToSave)
        dismiss()
    }
}

// MARK: - Detailed Ingredient Card

struct DetailedIngredientCard: View {
    let ingredient: FoodIngredient
    let totalCalories: Int
    
    var percentOfMeal: Int {
        guard totalCalories > 0 else { return 0 }
        return min(100, max(1, Int(round(Double(ingredient.calories) / Double(totalCalories) * 100))))
    }
    
    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(ingredient.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                    
                    HStack(spacing: 6) {
                        HStack(spacing: 3) {
                            Text("⚖️")
                                .font(.system(size: 10))
                            Text("\(ingredient.displayGrams)g")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(6)
                        
                        if percentOfMeal > 0 {
                            Text("\(percentOfMeal)% of plate")
                                .font(.system(size: 11))
                                .foregroundColor(Color.white.opacity(0.45))
                        }
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(ingredient.calories)")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("kcal")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.4))
                }
            }
            
            // Macro breakdown per ingredient
            HStack(spacing: 8) {
                MacroMiniPill(label: "Protein", amount: "\(ingredient.protein ?? max(0, ingredient.calories / 15))g", color: Color(hex: "FF7A7A"))
                MacroMiniPill(label: "Carbs", amount: "\(ingredient.carbs ?? max(0, ingredient.calories / 18))g", color: Color(hex: "F5C842"))
                MacroMiniPill(label: "Fat", amount: "\(ingredient.fat ?? max(0, ingredient.calories / 30))g", color: Color(hex: "5EB8FF"))
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

struct MacroMiniPill: View {
    let label: String
    let amount: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(Color.white.opacity(0.45))
            Text(amount)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(color.opacity(0.08))
        .cornerRadius(8)
    }
}

// MARK: - Coach Tip Card

struct CoachTipCard: View {
    let tip: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color(hex: "00FFD1").opacity(0.18))
                        .frame(width: 32, height: 32)
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color(hex: "00FFD1"))
                }
                
                VStack(alignment: .leading, spacing: 1) {
                    Text("Coach's Nutritional Tip")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                    Text("Actionable health advice")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color(hex: "00FFD1"))
                }
                Spacer()
            }
            
            Text(tip)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.9))
                .lineSpacing(3)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(hex: "00FFD1").opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(hex: "00FFD1").opacity(0.25), lineWidth: 1)
        )
    }
}

// MARK: - Satiety & Bio-Feedback Card

struct SatietyBioFeedbackCard: View {
    let log: FoodLog
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.heart.fill")
                        .foregroundColor(Color(hex: "4CD964"))
                    Text("Satiety & Bio-Feedback")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                }
                Spacer()
                Text("\(log.resolvedSatietyScore)/10 Fullness")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "4CD964"))
            }
            
            // Fullness bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "00FFD1"), Color(hex: "4CD964")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(log.resolvedSatietyScore) / 10.0)
                }
            }
            .frame(height: 8)
            
            HStack(spacing: 10) {
                // Energy Duration
                HStack(spacing: 8) {
                    Image(systemName: "battery.100.bolt")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: "F5C842"))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Energy Duration")
                            .font(.system(size: 10))
                            .foregroundColor(Color.white.opacity(0.45))
                        Text(log.resolvedEnergyDuration)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.white.opacity(0.04))
                .cornerRadius(12)
                
                // Glycemic Spike
                HStack(spacing: 8) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: "5EB8FF"))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Glucose Curve")
                            .font(.system(size: 10))
                            .foregroundColor(Color.white.opacity(0.45))
                        Text(log.resolvedGlycemicImpact)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.white.opacity(0.04))
                .cornerRadius(12)
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.05))
        .cornerRadius(18)
    }
}

// MARK: - 1-Tap Voice Refine Sheet

struct MealVoiceRefineSheet: View {
    @Binding var foodLog: FoodLog
    @Environment(\.dismiss) var dismiss
    
    @State private var refineText: String = ""
    @State private var isRefining: Bool = false
    @State private var errorMessage: String? = nil
    
    // Live Voice Dictation
    @State private var isRecording: Bool = false
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    @State private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @State private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    let quickOptions = [
        "Ate half (50%)",
        "Ate 75%",
        "+1 tbsp olive oil",
        "+1 tbsp butter",
        "No sauce / dressing",
        "+2 boiled eggs",
        "Subbed rice for salad",
        "Double protein"
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: "0D0D0F").ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header Guidance Card
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "mic.fill")
                                    .foregroundColor(Color(hex: "00FFD1"))
                                Text("1-Tap Voice Refine")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            Text("Tell the AI adjustments like \"cooked with 1 tbsp butter\", \"ate half\", or \"no dressing\". Calories and macros will update instantly.")
                                .font(.system(size: 13))
                                .foregroundColor(Color.white.opacity(0.6))
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)
                        
                        // Voice Mic Button
                        VStack(spacing: 12) {
                            Button(action: toggleVoiceRecording) {
                                ZStack {
                                    if isRecording {
                                        Circle()
                                            .fill(Color(hex: "00FFD1").opacity(0.18))
                                            .frame(width: 100, height: 100)
                                            .scaleEffect(1.2)
                                            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: isRecording)
                                    }
                                    
                                    Circle()
                                        .fill(isRecording ? Color(hex: "00FFD1") : Color.white.opacity(0.1))
                                        .frame(width: 74, height: 74)
                                        .shadow(color: isRecording ? Color(hex: "00FFD1").opacity(0.5) : .clear, radius: 12)
                                    
                                    Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                                        .font(.system(size: 28, weight: .bold))
                                        .foregroundColor(isRecording ? .black : .white)
                                }
                            }
                            
                            Text(isRecording ? "Listening... Speak now" : "Tap mic to speak adjustment")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(isRecording ? Color(hex: "00FFD1") : Color.white.opacity(0.45))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        
                        // Text input & Apply row
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Adjustment Note")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.white.opacity(0.7))
                            
                            HStack(spacing: 10) {
                                TextField("e.g. Added 1 tbsp olive oil", text: $refineText)
                                    .padding(14)
                                    .background(Color.white.opacity(0.07))
                                    .cornerRadius(14)
                                    .foregroundColor(.white)
                                    .font(.system(size: 14))
                                
                                Button(action: {
                                    applyRefinement(refineText)
                                }) {
                                    Group {
                                        if isRefining {
                                            ProgressView().tint(.black)
                                        } else {
                                            Image(systemName: "arrow.up.circle.fill")
                                                .font(.system(size: 32, weight: .bold))
                                                .foregroundColor(Color(hex: "00FFD1"))
                                        }
                                    }
                                    .frame(width: 44, height: 44)
                                }
                                .disabled(refineText.trimmingCharacters(in: .whitespaces).isEmpty || isRefining)
                            }
                            
                            if let err = errorMessage {
                                Text(err)
                                    .font(.caption)
                                    .foregroundColor(Color(hex: "FF7A7A"))
                            }
                        }
                        
                        // 1-Tap Preset Chips
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Quick 1-Tap Presets")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.white.opacity(0.7))
                            
                            FlowLayout(spacing: 8) {
                                ForEach(quickOptions, id: \.self) { chip in
                                    Button(action: {
                                        refineText = chip
                                        applyRefinement(chip)
                                    }) {
                                        Text(chip)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(Color.white.opacity(0.08))
                                            .cornerRadius(20)
                                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.12), lineWidth: 1))
                                    }
                                    .disabled(isRefining)
                                }
                            }
                        }
                        
                        Spacer().frame(height: 30)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Refine Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        if isRecording { stopRecording() }
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
        }
        .onAppear {
            SFSpeechRecognizer.requestAuthorization { _ in }
        }
        .onDisappear {
            if isRecording { stopRecording() }
        }
    }
    
    private func toggleVoiceRecording() {
        HapticManager.shared.action()
        if isRecording {
            stopRecording()
            if !refineText.isEmpty {
                applyRefinement(refineText)
            }
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        if recognitionTask != nil {
            recognitionTask?.cancel()
            recognitionTask = nil
        }
        
        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        #if targetEnvironment(simulator)
        isRecording = true
        refineText = "Cooked with 1 tbsp butter"
        #else
        let inputNode = audioEngine.inputNode
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { return }
        
        recognitionRequest.shouldReportPartialResults = true
        
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { result, error in
            var isFinal = false
            if let result = result {
                self.refineText = result.bestTranscription.formattedString
                isFinal = result.isFinal
            }
            if error != nil || isFinal {
                self.audioEngine.stop()
                inputNode.removeTap(onBus: 0)
                self.recognitionRequest = nil
                self.recognitionTask = nil
                self.isRecording = false
            }
        }
        
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { (buffer, _) in
            self.recognitionRequest?.append(buffer)
        }
        
        audioEngine.prepare()
        try? audioEngine.start()
        isRecording = true
        refineText = ""
        #endif
    }
    
    private func stopRecording() {
        audioEngine.stop()
        recognitionRequest?.endAudio()
        isRecording = false
    }
    
    private func applyRefinement(_ note: String) {
        guard !note.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        if isRecording { stopRecording() }
        isRefining = true
        errorMessage = nil
        
        Task {
            if let updated = await AIManager.shared.refineFoodLog(currentLog: foodLog, note: note) {
                await MainActor.run {
                    foodLog = updated
                    isRefining = false
                    HapticManager.shared.confirm()
                    dismiss()
                }
            } else {
                await MainActor.run {
                    errorMessage = "Could not refine with AI. Please try again."
                    isRefining = false
                }
            }
        }
    }
}

// MARK: - Sub-components

struct MacroStatBlock: View {
    let title: String
    let value: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(Color.white.opacity(0.45))
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(accentColor.opacity(0.1))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(accentColor.opacity(0.2), lineWidth: 1))
    }
}

struct MacroStatCard: View {
    let title: String
    let amount: String
    let color: Color
    var body: some View {
        MacroStatBlock(title: title, value: amount, accentColor: color)
    }
}

struct MicroStat: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.06))
        .cornerRadius(12)
    }
}

// MARK: - Ingredient Edit Sheet

struct IngredientEditSheet: View {
    @Binding var foodLog: FoodLog
    @Environment(\.dismiss) var dismiss

    @State private var editableIngredients: [FoodIngredient] = []
    @State private var correctionText: String = ""
    @State private var isReanalyzing = false
    @State private var showCorrectionField = false
    @State private var reanalysisError: String? = nil
    @FocusState private var correctionFocused: Bool

    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: "0D0D0F").ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {

                        // MARK: AI Correction Card
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Tell the AI what's wrong", systemImage: "wand.and.stars")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color.white.opacity(0.6))

                            Text("E.g. \"it was crispy chicken, not fish\" or \"add a side salad\"")
                                .font(.system(size: 12))
                                .foregroundColor(Color.white.opacity(0.35))

                            HStack(spacing: 10) {
                                TextField("Describe the correction…", text: $correctionText)
                                    .focused($correctionFocused)
                                    .padding(12)
                                    .background(Color.white.opacity(0.07))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                                    .font(.system(size: 14))

                                Button(action: runCorrection) {
                                    Group {
                                        if isReanalyzing {
                                            ProgressView().tint(.black)
                                        } else {
                                            Image(systemName: "arrow.clockwise")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.black)
                                        }
                                    }
                                    .frame(width: 46, height: 46)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                }
                                .disabled(correctionText.trimmingCharacters(in: .whitespaces).isEmpty || isReanalyzing)
                            }

                            if let err = reanalysisError {
                                Text(err)
                                    .font(.caption)
                                    .foregroundColor(Color(hex: "FF7A7A"))
                            }
                        }
                        .padding(16)
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(18)

                        // MARK: Ingredient List
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Ingredients")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)

                            Text("Swipe to delete · Tap name to rename · Edit amounts")
                                .font(.system(size: 11))
                                .foregroundColor(Color.white.opacity(0.35))

                            ForEach($editableIngredients) { $ing in
                                IngredientRow(ingredient: $ing) {
                                    editableIngredients.removeAll { $0.id == ing.id }
                                }
                            }

                            // Add ingredient button
                            Button(action: addIngredient) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(Color.white.opacity(0.5))
                                    Text("Add Ingredient")
                                        .font(.system(size: 14))
                                        .foregroundColor(Color.white.opacity(0.5))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(14)
                                .background(Color.white.opacity(0.04))
                                .cornerRadius(14)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.1), lineWidth: 1))
                            }
                        }

                        Spacer().frame(height: 40)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Edit Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.white)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Apply") { applyEdits() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { correctionFocused = false }
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            editableIngredients = foodLog.ingredients ?? []
        }
    }

    private func addIngredient() {
        editableIngredients.append(
            FoodIngredient(name: "New ingredient", amount: 100, unit: "g", calories: 0)
        )
    }

    private func applyEdits() {
        foodLog.ingredients = editableIngredients
        // Recalculate total calories from ingredients
        let total = editableIngredients.reduce(0) { $0 + $1.calories }
        if total > 0 { foodLog.calories = total }
        dismiss()
    }

    private func runCorrection() {
        guard !correctionText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        correctionFocused = false
        isReanalyzing = true
        reanalysisError = nil
        let correction = correctionText
        Task {
            if let updated = await AIManager.shared.analyzeCorrection(correction: correction, existingLog: foodLog) {
                await MainActor.run {
                    foodLog = updated
                    editableIngredients = updated.ingredients ?? []
                    correctionText = ""
                    isReanalyzing = false
                }
            } else {
                await MainActor.run {
                    reanalysisError = "Re-analysis failed. Try again."
                    isReanalyzing = false
                }
            }
        }
    }
}

// MARK: - Ingredient Row

struct IngredientRow: View {
    @Binding var ingredient: FoodIngredient
    let onDelete: () -> Void
    @State private var isEditing = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Name — tap to edit
            if isEditing {
                TextField("Ingredient", text: $ingredient.name)
                    .focused($nameFocused)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .onSubmit { isEditing = false }
            } else {
                Text(ingredient.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .onTapGesture {
                        isEditing = true
                        nameFocused = true
                    }
            }

            Spacer()

            // Amount
            HStack(spacing: 4) {
                TextField("0", value: $ingredient.amount, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 44)
                    .foregroundColor(Color.white.opacity(0.6))
                    .font(.system(size: 13))
                Text(ingredient.unit)
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.35))
            }

            // Calories
            HStack(spacing: 2) {
                TextField("0", value: $ingredient.calories, format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 36)
                    .foregroundColor(Color.white.opacity(0.6))
                    .font(.system(size: 13))
                Text("kcal")
                    .font(.system(size: 11))
                    .foregroundColor(Color.white.opacity(0.3))
            }

            // Delete
            Button(action: onDelete) {
                Image(systemName: "minus.circle.fill")
                    .foregroundColor(Color(hex: "FF7A7A").opacity(0.8))
                    .font(.system(size: 20))
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
    }
}
