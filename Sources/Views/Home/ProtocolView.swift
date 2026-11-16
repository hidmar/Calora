import SwiftUI

struct ProtocolView: View {
    @State private var nutritionManager = NutritionManager.shared
    @State private var supabaseManager = SupabaseManager.shared
    
    var todayLogs: [FoodLog] {
        supabaseManager.savedLogs.filter { Calendar.current.isDateInToday($0.date) }
    }
    
    var todayCalories: Int {
        todayLogs.reduce(0) { $0 + $1.calories }
    }
    
    var adjustedTarget: Int {
        nutritionManager.adjustedCalorieTarget(logs: supabaseManager.savedLogs)
    }
    
    var rolloverAmount: Int {
        adjustedTarget - nutritionManager.baseCalorieTarget
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Rollover Flag
                if rolloverAmount != 0 {
                    HStack {
                        Spacer()
                        Text(rolloverAmount > 0 ? "+\(rolloverAmount) Carry In" : "\(rolloverAmount) Carry Out")
                            .font(.caption)
                            .bold()
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(10)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal)
                }
                
                // Checklist Grid
                VStack(spacing: 15) {
                    ProtocolRow(title: "Calorie Target", current: "\(todayCalories)", target: "\(adjustedTarget) kcal", isMet: todayCalories <= adjustedTarget)
                    
                    let macros = nutritionManager.todayMacros(logs: supabaseManager.savedLogs)
                    ProtocolRow(title: "Protein Goal", current: "\(macros.protein)g", target: "\(nutritionManager.baseProtein)g", isMet: macros.protein >= nutritionManager.baseProtein)
                    
                    ProtocolRow(title: "Water Goal", current: "\(Int(nutritionManager.waterIntakeMl))ml", target: "2000ml", isMet: nutritionManager.waterIntakeMl >= 2000)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top)
        }
        .background(Color.black.ignoresSafeArea())
    }
}

struct ProtocolRow: View {
    let title: String
    let current: String
    let target: String
    let isMet: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                Text("\(current) / \(target)")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            Spacer()
            Image(systemName: isMet ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isMet ? .white : .gray)
                .font(.title2)
        }
        .padding()
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }
}
