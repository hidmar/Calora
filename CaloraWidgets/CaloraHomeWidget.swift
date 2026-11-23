import WidgetKit
import SwiftUI

// MARK: - Unified Design Tokens

fileprivate enum CaloraTheme {
    static let canvasBackground = Color(hex: "0D0D0F")
    static let protein = Color(hex: "FF7A7A") // Coral Red
    static let carbs = Color(hex: "F5C842")   // Warm Amber
    static let fat = Color(hex: "5EB8FF")     // Sky Blue
    static let flame = Color(hex: "F5C842")   // Flame Amber
}

fileprivate extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

struct CaloraWidgetEntry: TimelineEntry {
    let date: Date
    let caloriesConsumed: Int
    let calorieGoal: Int
    let protein: Int
    let proteinGoal: Int
    let carbs: Int
    let carbsGoal: Int
    let fat: Int
    let fatGoal: Int
    
    var caloriesRemaining: Int {
        max(0, calorieGoal - caloriesConsumed)
    }
    
    var progress: Double {
        guard calorieGoal > 0 else { return 0 }
        return min(1.0, Double(caloriesConsumed) / Double(calorieGoal))
    }
    
    static var placeholder: CaloraWidgetEntry {
        CaloraWidgetEntry(
            date: Date(),
            caloriesConsumed: 780,
            calorieGoal: 2200,
            protein: 65,
            proteinGoal: 160,
            carbs: 85,
            carbsGoal: 210,
            fat: 22,
            fatGoal: 65
        )
    }
}

struct CaloraTimelineProvider: TimelineProvider {
    typealias Entry = CaloraWidgetEntry
    
    func placeholder(in context: Context) -> CaloraWidgetEntry {
        .placeholder
    }
    
    func getSnapshot(in context: Context, completion: @escaping (CaloraWidgetEntry) -> Void) {
        completion(readLatestEntry())
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<CaloraWidgetEntry>) -> Void) {
        let entry = readLatestEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
    
    private func readLatestEntry() -> CaloraWidgetEntry {
        let defaults = UserDefaults(suiteName: "group.com.hidegmark.Calora") ?? UserDefaults.standard
        
        let calories = defaults.integer(forKey: "widget_today_calories")
        let goalRaw = defaults.integer(forKey: "widget_calorie_goal")
        let goal = goalRaw > 0 ? goalRaw : 2000
        
        let p = defaults.integer(forKey: "widget_today_protein")
        let pGoalRaw = defaults.integer(forKey: "widget_protein_goal")
        let pGoal = pGoalRaw > 0 ? pGoalRaw : 150
        
        let c = defaults.integer(forKey: "widget_today_carbs")
        let cGoalRaw = defaults.integer(forKey: "widget_carbs_goal")
        let cGoal = cGoalRaw > 0 ? cGoalRaw : 200
        
        let f = defaults.integer(forKey: "widget_today_fat")
        let fGoalRaw = defaults.integer(forKey: "widget_fat_goal")
        let fGoal = fGoalRaw > 0 ? fGoalRaw : 65
        
        return CaloraWidgetEntry(
            date: Date(),
            caloriesConsumed: calories,
            calorieGoal: goal,
            protein: p,
            proteinGoal: pGoal,
            carbs: c,
            carbsGoal: cGoal,
            fat: f,
            fatGoal: fGoal
        )
    }
}

struct CaloraSmallWidgetView: View {
    let entry: CaloraWidgetEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(CaloraTheme.flame)
                    Text("CALORA")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(0.5)
                }
                Spacer()
                // Mini indicator ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: entry.progress)
                        .stroke(
                            CaloraTheme.flame,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 16, height: 16)
            }
            
            Spacer()
            
            // Big calorie number
            VStack(alignment: .leading, spacing: 1) {
                Text("\(entry.caloriesRemaining)")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("kcal remaining")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Color.white.opacity(0.6))
            }
            
            Spacer()
            
            // 1-Tap AI Scanner Button Pill
            HStack(spacing: 6) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 11, weight: .semibold))
                Text("AI Scan")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(Color.white)
            .clipShape(Capsule())
        }
        .padding(14)
        .widgetURL(URL(string: "calora://scan"))
    }
}

struct CaloraMediumWidgetView: View {
    let entry: CaloraWidgetEntry
    
    var body: some View {
        HStack(spacing: 16) {
            // Left Column: Calories Ring & AI Scan Button
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(CaloraTheme.flame)
                    Text("CALORA")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(0.5)
                }
                
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(entry.caloriesRemaining)")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("kcal left of \(entry.calorieGoal)")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(Color.white.opacity(0.6))
                }
                
                Spacer(minLength: 0)
                
                Link(destination: URL(string: "calora://scan")!) {
                    HStack(spacing: 6) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 11, weight: .bold))
                        Text("AI Food Scan")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white)
                    .clipShape(Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Divider()
                .background(Color.white.opacity(0.12))
            
            // Right Column: Macros Breakdown
            VStack(alignment: .leading, spacing: 8) {
                Text("TODAY'S MACROS")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(Color.white.opacity(0.45))
                    .tracking(0.6)
                
                WidgetMacroRow(
                    name: "Protein",
                    current: entry.protein,
                    goal: entry.proteinGoal,
                    color: CaloraTheme.protein
                )
                
                WidgetMacroRow(
                    name: "Carbs",
                    current: entry.carbs,
                    goal: entry.carbsGoal,
                    color: CaloraTheme.carbs
                )
                
                WidgetMacroRow(
                    name: "Fat",
                    current: entry.fat,
                    goal: entry.fatGoal,
                    color: CaloraTheme.fat
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .widgetURL(URL(string: "calora://scan"))
    }
}

struct WidgetMacroRow: View {
    let name: String
    let current: Int
    let goal: Int
    let color: Color
    
    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(1.0, Double(current) / Double(goal))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(name)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("\(current)/\(goal)g")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Color.white.opacity(0.7))
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.12))
                        .frame(height: 5)
                    Capsule()
                        .fill(color)
                        .frame(width: max(4, geo.size.width * progress), height: 5)
                }
            }
            .frame(height: 5)
        }
    }
}

struct CaloraHomeWidget: Widget {
    let kind: String = "com.hidegmark.Calora.HomeWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CaloraTimelineProvider()) { entry in
            if #available(iOS 17.0, *) {
                CaloraWidgetEntryView(entry: entry)
                    .containerBackground(CaloraTheme.canvasBackground, for: .widget)
            } else {
                CaloraWidgetEntryView(entry: entry)
                    .background(CaloraTheme.canvasBackground)
            }
        }
        .configurationDisplayName("Calora Nutrition")
        .description("Track your daily calories and macros at a glance, with 1-tap AI food scanning.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct CaloraWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: CaloraWidgetEntry
    
    var body: some View {
        switch family {
        case .systemMedium:
            CaloraMediumWidgetView(entry: entry)
        default:
            CaloraSmallWidgetView(entry: entry)
        }
    }
}
