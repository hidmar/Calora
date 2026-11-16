import SwiftUI

struct FoodLogDetailView: View {
    @State var log: FoodLog
    @State private var showShareSheet = false
    @State private var shareImage: UIImage? = nil
    @State private var isFavorited = false
    
    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 0) {
                    // Hero Image
                    FoodImageView(imageUrl: log.imageUrl, mealName: log.name, height: 300)
                        .frame(maxWidth: .infinity)
                        .cornerRadius(30, corners: [.bottomLeft, .bottomRight])
                        .ignoresSafeArea(edges: .top)
                    
                    VStack(alignment: .leading, spacing: 20) {
                        // Title & Time
                        VStack(alignment: .leading, spacing: 4) {
                            Text(log.name)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.primary)
                            Text(log.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        // Hero Calories & Total Weight Callout
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Calories")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                Text("🔥 \(log.calories)")
                                    .font(.system(size: 36, weight: .black))
                                    .foregroundColor(.primary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Total Weight")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                Text("⚖️ \(log.totalWeight)g")
                                    .font(.system(size: 36, weight: .black))
                                    .foregroundColor(.primary)
                            }
                        }
                        .padding()
                        .background(Color(uiColor: .secondarySystemBackground))
                        .cornerRadius(16)
                        
                        // Macros
                        HStack(spacing: 12) {
                            MacroStatCard(title: "Protein", amount: "\(log.protein)g", color: .primary)
                            MacroStatCard(title: "Carbs", amount: "\(log.carbs)g", color: .gray)
                            MacroStatCard(title: "Fats", amount: "\(log.fat)g", color: .secondary)
                        }
                        
                        // Health Score Bar
                        if let score = log.healthScore {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Health Score")
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Text("\(score)/10")
                                        .font(.headline).bold()
                                        .foregroundColor(.green)
                                }
                                
                                ProgressView(value: Double(score), total: 10.0)
                                    .tint(.green)
                                    .background(Color.gray.opacity(0.2))
                            }
                            .padding()
                            .background(Color(uiColor: .secondarySystemBackground))
                            .cornerRadius(16)
                        }
                        
                        // Ingredients Breakdown
                        if let ingredients = log.ingredients, !ingredients.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Ingredients")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack {
                                        ForEach(ingredients) { ing in
                                            VStack(spacing: 2) {
                                                Text(ing.name)
                                                    .font(.subheadline)
                                                    .foregroundColor(.primary)
                                                Text("\(ing.calories) kcal")
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(Color(uiColor: .secondarySystemBackground))
                                            .cornerRadius(20)
                                        }
                                    }
                                }
                            }
                        }
                        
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
                        .foregroundColor(isFavorited ? .red : .primary)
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
