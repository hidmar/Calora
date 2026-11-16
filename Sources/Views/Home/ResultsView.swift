import SwiftUI

struct ResultsView: View {
    @Environment(\.dismiss) var dismiss
    @State var foodLog: FoodLog
    @State private var showIngredientEditor = false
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
                    // MARK: Hero Image
                    ZStack(alignment: .bottom) {
                        FoodImageView(imageUrl: foodLog.imageUrl, mealName: foodLog.name, height: 310)
                            .frame(maxWidth: .infinity)
                            .frame(height: 310)
                            .clipped()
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

                        // MARK: Ingredients (Editable)
                        if let ingredients = foodLog.ingredients, !ingredients.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Ingredients")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.white)
                                    Spacer()
                                    Button(action: { showIngredientEditor = true }) {
                                        HStack(spacing: 4) {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 11, weight: .semibold))
                                            Text("Edit")
                                                .font(.system(size: 12, weight: .semibold))
                                        }
                                        .foregroundColor(Color.white.opacity(0.6))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.white.opacity(0.08))
                                        .cornerRadius(12)
                                    }
                                }
                                FlowLayout(spacing: 8) {
                                    ForEach(ingredients) { ing in
                                        VStack(spacing: 2) {
                                            Text(ing.name)
                                                .font(.system(size: 13))
                                                .foregroundColor(Color.white.opacity(0.8))
                                            Text("\(ing.calories) kcal")
                                                .font(.system(size: 10))
                                                .foregroundColor(Color.white.opacity(0.45))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Color.white.opacity(0.08))
                                        .cornerRadius(20)
                                    }
                                }
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }

                        Spacer().frame(height: 110)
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
                HStack(spacing: 12) {
                    Button(action: { showIngredientEditor = true }) {
                        HStack(spacing: 6) {
                            Text("✦")
                            Text("Fix Results")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(30)
                    }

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
