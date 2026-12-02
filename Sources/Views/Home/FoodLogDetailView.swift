import SwiftUI

struct FoodLogDetailView: View {
    @State var log: FoodLog
    @State private var showShareSheet = false
    @State private var shareImage: UIImage? = nil
    @State private var isFavorited = false
    @Environment(\.colorScheme) private var colorScheme

    private var canvasBg: Color {
        colorScheme == .light ? Color(uiColor: .systemGroupedBackground) : Color(hex: "0D0D0F")
    }
    private var cardBg: Color {
        colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E")
    }
    
    var body: some View {
        ZStack {
            canvasBg.ignoresSafeArea()
            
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
                                .foregroundColor(.primary)
                            Text(log.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        // Hero Calories & Total Weight Callout
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Calories")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("🔥")
                                        .font(.title)
                                    Text("\(log.calories)")
                                        .font(.system(size: 38, weight: .black, design: .rounded))
                                        .foregroundColor(.primary)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Total Weight")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("⚖️")
                                        .font(.title3)
                                    Text("\(log.totalWeight)g")
                                        .font(.system(size: 34, weight: .black, design: .rounded))
                                        .foregroundColor(.primary)
                                }
                            }
                        }
                        .padding(20)
                        .background(cardBg)
                        .cornerRadius(20)
                        
                        // Macros
                        HStack(spacing: 10) {
                            MacroStatBlock(title: "Protein", value: "\(log.protein)g", accentColor: Color(hex: "FF7A7A"))
                            MacroStatBlock(title: "Carbs",   value: "\(log.carbs)g",  accentColor: colorScheme == .light ? Color(hex: "C99200") : Color(hex: "F5C842"))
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
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Text("\(score)/10")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Color(hex: "4CD964"))
                                }
                                
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.08))
                                        Capsule()
                                            .fill(Color(hex: "4CD964"))
                                            .frame(width: geo.size.width * CGFloat(score) / 10.0)
                                    }
                                }
                                .frame(height: 8)
                            }
                            .padding(18)
                            .background(cardBg)
                            .cornerRadius(18)
                        }
                        
                        // Micronutrients
                        let hasMicros = log.sugar != nil || log.fiber != nil || log.sodium != nil
                        if hasMicros {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Micronutrients")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.primary)
                                HStack {
                                    if let s = log.sugar  { MicroStat(label: "Sugar",  value: "\(s)g") }
                                    if let f = log.fiber  { MicroStat(label: "Fiber",  value: "\(f)g") }
                                    if let n = log.sodium { MicroStat(label: "Sodium", value: "\(n)mg") }
                                }
                            }
                            .padding(18)
                            .background(cardBg)
                            .cornerRadius(18)
                        }
                        
                        // Detailed Ingredients Breakdown with Grams and Macros
                        if let ingredients = log.ingredients, !ingredients.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Ingredients Breakdown")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.primary)
                                    Text("\(ingredients.count) components itemized with portion weights")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                                
                                VStack(spacing: 10) {
                                    ForEach(ingredients) { ing in
                                        DetailedIngredientCard(ingredient: ing, totalCalories: log.calories)
                                    }
                                }
                            }
                            .padding(18)
                            .background(cardBg)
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
                        .foregroundColor(.primary)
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
                        .foregroundColor(isFavorited ? Color(hex: "FF7A7A") : .primary)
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
