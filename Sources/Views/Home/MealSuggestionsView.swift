import SwiftUI

struct MealSuggestionsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var supabaseManager = SupabaseManager.shared
    @AppStorage("dailyCalorieGoal") private var dailyCalorieGoal: Int = 2000
    @AppStorage("baseProtein") private var baseProtein: Int = 150
    @AppStorage("baseCarbs")   private var baseCarbs: Int = 200
    @AppStorage("baseFat")     private var baseFat: Int = 65

    @State private var suggestions: [AIManager.MealSuggestion] = []
    @State private var isLoading = false
    @State private var selectedSuggestion: FoodLog? = nil
    @State private var showResults = false

    // Remaining macro budget for today
    private var todayLogs: [FoodLog] {
        supabaseManager.savedLogs.filter { Calendar.current.isDateInToday($0.date) }
    }
    private var consumed: (cal: Int, p: Int, c: Int, f: Int) {
        (todayLogs.reduce(0) { $0 + $1.calories },
         todayLogs.reduce(0) { $0 + $1.protein },
         todayLogs.reduce(0) { $0 + $1.carbs },
         todayLogs.reduce(0) { $0 + $1.fat })
    }
    private var remaining: (cal: Int, p: Int, c: Int, f: Int) {
        (max(0, dailyCalorieGoal - consumed.cal),
         max(0, baseProtein - consumed.p),
         max(0, baseCarbs - consumed.c),
         max(0, baseFat - consumed.f))
    }

    var body: some View {
        ZStack {
            Color(hex: "0D0D0F").ignoresSafeArea()

            VStack(spacing: 0) {
                // MARK: Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(Color.white.opacity(0.5))
                    }
                    Spacer()
                    Text("What Should I Eat?")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    // Balance spacer
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.clear)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)

                // MARK: Remaining Budget Card
                HStack(spacing: 0) {
                    BudgetPill(label: "Calories", value: "\(remaining.cal)", unit: "kcal", color: .white)
                    BudgetPill(label: "Protein",  value: "\(remaining.p)", unit: "g", color: Color(hex: "FF7A7A"))
                    BudgetPill(label: "Carbs",    value: "\(remaining.c)", unit: "g", color: Color(hex: "F5C842"))
                    BudgetPill(label: "Fat",      value: "\(remaining.f)", unit: "g", color: Color(hex: "5EB8FF"))
                }
                .padding(16)
                .background(Color.white.opacity(0.06))
                .cornerRadius(18)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)

                if isLoading {
                    Spacer()
                    VStack(spacing: 16) {
                        PulsingLogoView(text: "Generating suggestions…")
                    }
                    Spacer()
                } else if suggestions.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "fork.knife.circle")
                            .font(.system(size: 52))
                            .foregroundColor(Color.white.opacity(0.15))
                        Text("Tap Generate to get\nAI-powered meal ideas")
                            .font(.system(size: 15))
                            .foregroundColor(Color.white.opacity(0.4))
                            .multilineTextAlignment(.center)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            ForEach(suggestions) { suggestion in
                                SuggestionCard(suggestion: suggestion) {
                                    selectedSuggestion = suggestion.log
                                    HapticManager.shared.action()
                                    showResults = true
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 30)
                    }
                }

                // MARK: Generate Button
                Button(action: {
                    HapticManager.shared.action()
                    fetchSuggestions()
                }) {
                    HStack(spacing: 8) {
                        if isLoading {
                            ProgressView().tint(.black)
                        } else {
                            Image(systemName: "sparkles")
                                .font(.system(size: 15, weight: .bold))
                            Text(suggestions.isEmpty ? "Generate Suggestions" : "Regenerate")
                                .font(.system(size: 15, weight: .bold))
                        }
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .cornerRadius(30)
                }
                .disabled(isLoading)
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
        }
        .fullScreenCover(isPresented: $showResults) {
            if let log = selectedSuggestion {
                ResultsView(foodLog: log)
            }
        }
    }

    private func fetchSuggestions() {
        isLoading = true
        suggestions = []
        let r = remaining
        Task {
            let results = await AIManager.shared.analyzeMealSuggestions(
                remainingCalories: r.cal,
                remainingProtein: r.p,
                remainingCarbs: r.c,
                remainingFat: r.f
            )
            await MainActor.run {
                suggestions = results
                isLoading = false
            }
        }
    }
}

// MARK: - Sub-views

struct BudgetPill: View {
    let label: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(color)
                Text(unit)
                    .font(.system(size: 10))
                    .foregroundColor(color.opacity(0.6))
            }
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(Color.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
    }
}

struct SuggestionCard: View {
    let suggestion: AIManager.MealSuggestion
    let onTap: () -> Void

    var healthColor: Color {
        guard let s = suggestion.log.healthScore else { return .gray }
        if s >= 8 { return Color(hex: "4CD964") }
        if s >= 5 { return Color(hex: "F5C842") }
        return Color(hex: "FF7A7A")
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                // Title + health score
                HStack {
                    Text(suggestion.log.name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    if let score = suggestion.log.healthScore {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(healthColor)
                                .frame(width: 6, height: 6)
                            Text("\(score)/10")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(healthColor)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(healthColor.opacity(0.12))
                        .cornerRadius(12)
                    }
                }

                // Reason
                Text(suggestion.reason)
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.5))
                    .lineLimit(2)

                // Macro pills
                HStack(spacing: 8) {
                    Text("🔥 \(suggestion.log.calories) kcal")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                    Spacer()
                    SmallPill(text: "P \(suggestion.log.protein)g", color: Color(hex: "FF7A7A"))
                    SmallPill(text: "C \(suggestion.log.carbs)g",   color: Color(hex: "F5C842"))
                    SmallPill(text: "F \(suggestion.log.fat)g",     color: Color(hex: "5EB8FF"))
                }

                // CTA
                HStack {
                    Spacer()
                    Label("Log this meal", systemImage: "plus.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.5))
                }
            }
            .padding(18)
            .background(Color(hex: "1A1A1E"))
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.06), lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}
