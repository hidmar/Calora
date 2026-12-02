import SwiftUI
import Charts

struct ProgressAnalyticsView: View {
    @State private var supabaseManager = SupabaseManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
    // Derived Analytics Data
    var logs: [FoodLog] { supabaseManager.savedLogs }
    
    var last7DaysLogs: [Date: [FoodLog]] {
        let calendar = Calendar.current
        var dict: [Date: [FoodLog]] = [:]
        
        let now = Date()
        for i in 0..<7 {
            if let date = calendar.date(byAdding: .day, value: -i, to: now) {
                let startOfDay = calendar.startOfDay(for: date)
                dict[startOfDay] = []
            }
        }
        
        for log in logs {
            let start = calendar.startOfDay(for: log.date)
            if dict[start] != nil {
                dict[start]?.append(log)
            }
        }
        return dict
    }
    
    var chartData: [(day: String, calories: Int, health: Double?, date: Date)] {
        var data: [(day: String, calories: Int, health: Double?, date: Date)] = []
        
        for (date, dayLogs) in last7DaysLogs {
            let cal = dayLogs.reduce(0) { $0 + $1.calories }
            let dailyScore = dayLogs.isEmpty ? nil : NutritionManager.shared.dailyHealthScore(for: date, logs: logs)
            
            let formatter = DateFormatter()
            formatter.dateFormat = "EEE"
            let dayString = formatter.string(from: date)
            
            data.append((dayString, cal, dailyScore, date))
        }
        
        return data.sorted { $0.date < $1.date }
    }
    
    var validHealthScores: [Double] {
        chartData.compactMap { $0.health }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Headline Stats
                HStack(spacing: 12) {
                    StatCard(title: "Avg Calories", value: "\(Int(chartData.map { $0.calories }.reduce(0, +) / max(1, chartData.count)))", emoji: "⚡️", color: .primary)
                    StatCard(title: "Avg Score", value: validHealthScores.isEmpty ? "-" : String(format: "%.1f", validHealthScores.reduce(0, +) / Double(validHealthScores.count)), emoji: "⭐️", color: .primary)
                    StatCard(title: "Meals", value: "\(logs.count)", emoji: "🍽️", color: .primary)
                }
                .padding(.horizontal)
                .padding(.top, 10)
                
                // Calorie Chart
                VStack(alignment: .leading, spacing: 12) {
                    Text("Calorie Adherence (Last 7 Days)")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Chart {
                        ForEach(chartData, id: \.day) { item in
                            let target = NutritionManager.shared.baseCalorieTarget
                            let diff = Double(item.calories) / Double(target)
                            let barColor: Color = {
                                if item.calories == 0 { return Color(uiColor: .systemGray2) }
                                if diff > 1.10 { return Color(hex: "F5C842") } // Amber if over
                                if diff < 0.90 { return Color(hex: "5EB8FF") } // Muted Blue if under
                                return Color(hex: "4CD964") // Emerald Green if within ±10%
                            }()
                            
                            BarMark(
                                x: .value("Day", item.day),
                                y: .value("Calories", item.calories)
                            )
                            .foregroundStyle(barColor.gradient)
                            .cornerRadius(4)
                            
                            // Reference line for target
                            RuleMark(y: .value("Target", target))
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                                .foregroundStyle(Color.primary)
                                .annotation(position: .top, alignment: .trailing) {
                                    Text("Goal")
                                        .font(.caption2)
                                        .foregroundColor(.primary)
                                }
                        }
                    }
                    .frame(height: 250)
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                }
                .padding()
                .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
                .cornerRadius(20)
                .padding(.horizontal)
                
                // Health Score Trend
                VStack(alignment: .leading, spacing: 12) {
                    Text("Health Score Trend")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Chart {
                        ForEach(chartData, id: \.day) { item in
                            if let health = item.health {
                                LineMark(
                                    x: .value("Day", item.day),
                                    y: .value("Score", health)
                                )
                                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                                .foregroundStyle(Color.green)
                                
                                PointMark(
                                    x: .value("Day", item.day),
                                    y: .value("Score", health)
                                )
                                .foregroundStyle(Color.green)
                            } else {
                                // Plot neutral gray dot for unlogged days at 0 to show skip but not skew line? 
                                // Skipping them completely is better so line connects only logged days, but Swift Charts connects them anyway.
                            }
                        }
                    }
                    .frame(height: 200)
                    .chartYScale(domain: 0...10)
                }
                .padding()
                .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
                .cornerRadius(20)
                .padding(.horizontal)
                
                // Macro Split
                MacroSplitView(last7DaysLogs: last7DaysLogs)
                    .padding(.horizontal)
                
                Spacer().frame(height: 50)
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let emoji: String
    let color: Color
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(emoji)
                .font(.title2)
            Text(value)
                .font(.title2).bold()
                .foregroundColor(.primary)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
        .cornerRadius(16)
    }
}

struct MacroSplitView: View {
    let last7DaysLogs: [Date: [FoodLog]]
    @Environment(\.colorScheme) private var colorScheme
    
    var avgProtein: Int {
        let total = last7DaysLogs.values.flatMap { $0 }.reduce(0) { $0 + $1.protein }
        return total / 7
    }
    
    var avgCarbs: Int {
        let total = last7DaysLogs.values.flatMap { $0 }.reduce(0) { $0 + $1.carbs }
        return total / 7
    }
    
    var avgFat: Int {
        let total = last7DaysLogs.values.flatMap { $0 }.reduce(0) { $0 + $1.fat }
        return total / 7
    }
    
    var targetProtein: Int { NutritionManager.shared.baseProtein }
    var targetCarbs: Int { NutritionManager.shared.baseCarbs }
    var targetFat: Int { NutritionManager.shared.baseFat }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Weekly Macro Split")
                .font(.headline)
                .foregroundColor(.primary)
            
            // Average Split Stacked Bar
            VStack(alignment: .leading, spacing: 6) {
                Text("Average Daily")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                MacroStackedBar(p: avgProtein, c: avgCarbs, f: avgFat)
            }
            
            // Target Split Stacked Bar
            VStack(alignment: .leading, spacing: 6) {
                Text("Target Split")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                MacroStackedBar(p: targetProtein, c: targetCarbs, f: targetFat)
            }
        }
        .padding()
        .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
        .cornerRadius(20)
    }
}

struct MacroStackedBar: View {
    let p: Int
    let c: Int
    let f: Int
    
    var total: Int { max(1, p + c + f) }
    
    var pPercent: Double { Double(p) / Double(total) }
    var cPercent: Double { Double(c) / Double(total) }
    var fPercent: Double { Double(f) / Double(total) }
    
    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                if p > 0 {
                    Color(hex: "FF7A7A")
                        .frame(width: geo.size.width * CGFloat(pPercent))
                }
                if c > 0 {
                    Color(hex: "F5C842")
                        .frame(width: geo.size.width * CGFloat(cPercent))
                }
                if f > 0 {
                    Color(hex: "5EB8FF")
                        .frame(width: geo.size.width * CGFloat(fPercent))
                }
            }
            .cornerRadius(8)
        }
        .frame(height: 20)
        
        // Legends
        HStack {
            MacroLegend(color: Color(hex: "FF7A7A"), label: "Protein \(p)g")
            Spacer()
            MacroLegend(color: Color(hex: "F5C842"), label: "Carbs \(c)g")
            Spacer()
            MacroLegend(color: Color(hex: "5EB8FF"), label: "Fat \(f)g")
        }
        .padding(.top, 4)
    }
}

struct MacroLegend: View {
    let color: Color
    let label: String
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption2).foregroundColor(.secondary)
        }
    }
}
