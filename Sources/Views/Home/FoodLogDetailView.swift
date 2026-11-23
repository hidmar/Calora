import SwiftUI

struct FoodLogDetailView: View {
    @State var log: FoodLog
    @State private var showShareSheet = false
    @State private var shareImage: UIImage? = nil
    @State private var isFavorited = false
    
    var body: some View {
        ZStack {
            Color(hex: "0D0D0F").ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Hero Image
                    FoodImageView(imageUrl: log.imageUrl, mealName: log.name, height: 310)
                        .frame(maxWidth: .infinity)
                        .cornerRadius(30, corners: [.bottomLeft, .bottomRight])
                        .ignoresSafeArea(edges: .top)
                    
                    VStack(alignment: .leading, spacing: 20) {
                        // Title & Time
                        VStack(alignment: .leading, spacing: 4) {
                            Text(log.name)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                            Text(log.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.subheadline)
                                .foregroundColor(Color.white.opacity(0.45))
                        }
                        
                        // Scale Calibration Badge
                        HStack(spacing: 6) {
                            Image(systemName: "camera.metering.matrix")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "00FFD1"))
                            Text(log.resolvedScaleReference)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.75))
                            Spacer()
                            Text("Calibrated")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(hex: "00FFD1"))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color(hex: "00FFD1").opacity(0.08))
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: "00FFD1").opacity(0.2), lineWidth: 1))
                        
                        // Hero Calories & Total Weight Callout
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Calories")
                                    .font(.subheadline)
                                    .foregroundColor(Color.white.opacity(0.5))
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("🔥")
                                        .font(.title)
                                    Text("\(log.calories)")
                                        .font(.system(size: 38, weight: .black, design: .rounded))
                                        .foregroundColor(.white)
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
                                    Text("\(log.totalWeight)g")
                                        .font(.system(size: 34, weight: .black, design: .rounded))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(20)
                        
                        // Macros
                        HStack(spacing: 10) {
                            MacroStatBlock(title: "Protein", value: "\(log.protein)g", accentColor: Color(hex: "FF7A7A"))
                            MacroStatBlock(title: "Carbs",   value: "\(log.carbs)g",  accentColor: Color(hex: "F5C842"))
                            MacroStatBlock(title: "Fats",    value: "\(log.fat)g",    accentColor: Color(hex: "5EB8FF"))
                        }
                        
                        // Bio-Feedback & Satiety Card
                        SatietyBioFeedbackCard(log: log)
                        
                        // Health Score Bar
                        if let score = log.healthScore {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Health Score")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("\(score)/10")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Color(hex: "4CD964"))
                                }
                                
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.08))
                                        Capsule()
                                            .fill(Color(hex: "4CD964"))
                                            .frame(width: geo.size.width * CGFloat(score) / 10.0)
                                    }
                                }
                                .frame(height: 8)
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }
                        
                        // Micronutrients
                        let hasMicros = log.sugar != nil || log.fiber != nil || log.sodium != nil
                        if hasMicros {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Micronutrients")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.white)
                                HStack {
                                    if let s = log.sugar  { MicroStat(label: "Sugar",  value: "\(s)g") }
                                    if let f = log.fiber  { MicroStat(label: "Fiber",  value: "\(f)g") }
                                    if let n = log.sodium { MicroStat(label: "Sodium", value: "\(n)mg") }
                                }
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }
                        
                        // Detailed Ingredients Breakdown with Grams and Macros
                        if let ingredients = log.ingredients, !ingredients.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Ingredients Breakdown")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.white)
                                    Text("\(ingredients.count) components itemized with portion weights")
                                        .font(.system(size: 11))
                                        .foregroundColor(Color.white.opacity(0.45))
                                }
                                
                                VStack(spacing: 10) {
                                    ForEach(ingredients) { ing in
                                        DetailedIngredientCard(ingredient: ing, totalCalories: log.calories)
                                    }
                                }
                            }
                            .padding(18)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(18)
                        }
                        
                        // Coach's Nutritional Tip
                        CoachTipCard(tip: log.resolvedCoachTip)
                        
                        Spacer().frame(height: 100)
                    }
                    .padding(20)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: {
                    HapticManager.shared.tap()
                    shareImage = ShareCardRenderer.render(log: log)
                    if shareImage != nil {
                        showShareSheet = true
                    }
                }) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.white)
                }
                
                Button(action: {
                    HapticManager.shared.light()
                    isFavorited.toggle()
                    log.isFavorite = isFavorited
                    if let idx = SupabaseManager.shared.savedLogs.firstIndex(where: { $0.id == log.id }) {
                        SupabaseManager.shared.savedLogs[idx].isFavorite = isFavorited
                    }
                }) {
                    Image(systemName: isFavorited ? "heart.fill" : "heart")
                        .foregroundColor(isFavorited ? Color(hex: "FF7A7A") : .white)
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let img = shareImage {
                ShareSheet(activityItems: [img])
            }
        }
        .onAppear {
            isFavorited = log.isFavorite ?? false
        }
    }
}
