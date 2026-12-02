import WidgetKit
import SwiftUI

// MARK: - Unified Design Tokens

fileprivate enum CaloraTheme {
    static let darkCanvas = Color(hex: "0D0D0F")
    static let lightCanvas = Color.white
    static let protein = Color(hex: "FF7A7A")
    static let carbsDark = Color(hex: "F5C842")
    static let carbsLight = Color(hex: "C99200")
    static let fat = Color(hex: "5EB8FF")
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
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func readLatestEntry() -> CaloraWidgetEntry {
        let snapshot = WidgetDataManager.readSnapshot()
        return CaloraWidgetEntry(
            date: Date(),
            caloriesConsumed: snapshot.caloriesConsumed,
            calorieGoal: snapshot.calorieGoal,
            protein: snapshot.protein,
            proteinGoal: snapshot.proteinGoal,
            carbs: snapshot.carbs,
            carbsGoal: snapshot.carbsGoal,
            fat: snapshot.fat,
            fatGoal: snapshot.fatGoal
        )
    }
}

// MARK: - Brand Logo Badge

private struct CaloraBrandHeader: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 6) {
            Image("CaloraWidgetLogo")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
                .foregroundColor(colorScheme == .light ? Color(hex: "111113") : .white)

            Text("Calora")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(colorScheme == .light ? Color(hex: "111113") : .white)
        }
    }
}

// MARK: - Small Widget

struct CaloraSmallWidgetView: View {
    let entry: CaloraWidgetEntry
    @Environment(\.colorScheme) private var colorScheme

    private var primaryInk: Color { colorScheme == .light ? Color(hex: "111113") : .white }
    private var secondaryInk: Color { colorScheme == .light ? Color.black.opacity(0.55) : Color.white.opacity(0.55) }
    private var trackFill: Color { colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.10) }
    private var carbsColor: Color { colorScheme == .light ? CaloraTheme.carbsLight : CaloraTheme.carbsDark }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            HStack {
                CaloraBrandHeader()
                Spacer()
                ZStack {
                    Circle()
                        .stroke(trackFill, lineWidth: 3.5)
                    Circle()
                        .trim(from: 0, to: entry.progress)
                        .stroke(
                            primaryInk,
                            style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 22, height: 22)
            }

            Spacer(minLength: 6)

            // Calorie Readout
            VStack(alignment: .leading, spacing: 1) {
                Text("\(entry.caloriesRemaining)")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text("kcal left")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(secondaryInk)
            }

            Spacer(minLength: 8)

            // 3-Segment Macro Ratio Capsule
            MacroRatioBar(
                protein: entry.protein,
                carbs: entry.carbs,
                fat: entry.fat,
                carbsColor: carbsColor,
                trackFill: trackFill
            )
            .padding(.bottom, 10)

            // 1-Tap AI Scanner Pill
            HStack(spacing: 5) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 11, weight: .semibold))
                Text("Scan Meal")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
            }
            .foregroundColor(colorScheme == .light ? .white : Color(hex: "111113"))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(primaryInk)
            .clipShape(Capsule())
        }
        .padding(15)
        .widgetURL(URL(string: "calora://scan"))
    }
}

private struct MacroRatioBar: View {
    let protein: Int
    let carbs: Int
    let fat: Int
    let carbsColor: Color
    let trackFill: Color

    private var total: Int { protein + carbs + fat }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            if total > 0 {
                HStack(spacing: 2) {
                    if protein > 0 {
                        Capsule()
                            .fill(CaloraTheme.protein)
                            .frame(width: max(4, (w - 4) * CGFloat(protein) / CGFloat(total)))
                    }
                    if carbs > 0 {
                        Capsule()
                            .fill(carbsColor)
                            .frame(width: max(4, (w - 4) * CGFloat(carbs) / CGFloat(total)))
                    }
                    if fat > 0 {
                        Capsule()
                            .fill(CaloraTheme.fat)
                            .frame(width: max(4, (w - 4) * CGFloat(fat) / CGFloat(total)))
                    }
                }
            } else {
                Capsule()
                    .fill(trackFill)
            }
        }
        .frame(height: 5)
    }
}

// MARK: - Medium Widget

struct CaloraMediumWidgetView: View {
    let entry: CaloraWidgetEntry
    @Environment(\.colorScheme) private var colorScheme

    private var primaryInk: Color { colorScheme == .light ? Color(hex: "111113") : .white }
    private var secondaryInk: Color { colorScheme == .light ? Color.black.opacity(0.55) : Color.white.opacity(0.55) }
    private var trackFill: Color { colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.10) }
    private var dividerColor: Color { colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.10) }
    private var carbsColor: Color { colorScheme == .light ? CaloraTheme.carbsLight : CaloraTheme.carbsDark }

    var body: some View {
        HStack(spacing: 14) {
            // Left Column: Brand + Remaining Calories + Scan Meal CTA
            VStack(alignment: .leading, spacing: 0) {
                CaloraBrandHeader()

                Spacer(minLength: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(entry.caloriesRemaining)")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text("left of \(entry.calorieGoal) kcal")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(secondaryInk)
                }

                // Thin overall calorie progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(trackFill)
                        if entry.progress > 0 {
                            Capsule()
                                .fill(primaryInk)
                                .frame(width: max(6, geo.size.width * entry.progress))
                        }
                    }
                }
                .frame(height: 5)
                .padding(.top, 8)

                Spacer(minLength: 8)

                Link(destination: URL(string: "calora://scan")!) {
                    HStack(spacing: 5) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Scan Meal")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(colorScheme == .light ? .white : Color(hex: "111113"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(primaryInk)
                    .clipShape(Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(dividerColor)
                .frame(width: 1)
                .padding(.vertical, 4)

            // Right Column: Macros Breakdown
            VStack(alignment: .leading, spacing: 9) {
                Text("MACROS")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(secondaryInk)
                    .tracking(0.8)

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
                    color: carbsColor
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
        .padding(16)
        .widgetURL(URL(string: "calora://scan"))
    }
}

struct WidgetMacroRow: View {
    let name: String
    let current: Int
    let goal: Int
    let color: Color
    @Environment(\.colorScheme) private var colorScheme

    private var primaryInk: Color { colorScheme == .light ? Color(hex: "111113") : .white }
    private var secondaryInk: Color { colorScheme == .light ? Color.black.opacity(0.50) : Color.white.opacity(0.55) }
    private var trackFill: Color { colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.10) }

    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(1.0, Double(current) / Double(goal))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(name)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(primaryInk)
                Spacer()
                HStack(spacing: 1) {
                    Text("\(current)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(primaryInk)
                    Text("/\(goal)g")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(secondaryInk)
                }
                .monospacedDigit()
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(trackFill)
                    if current > 0 {
                        Capsule()
                            .fill(color)
                            .frame(width: max(6, geo.size.width * progress))
                    }
                }
            }
            .frame(height: 6)
        }
    }
}

// MARK: - Widget Configuration

struct CaloraHomeWidget: Widget {
    let kind: String = WidgetDataManager.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CaloraTimelineProvider()) { entry in
            CaloraWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Calora Nutrition")
        .description("Track your daily calories and macros at a glance, with 1-tap AI food scanning.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct CaloraWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: CaloraWidgetEntry

    private var canvasBg: Color {
        colorScheme == .light ? CaloraTheme.lightCanvas : CaloraTheme.darkCanvas
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                CaloraMediumWidgetView(entry: entry)
            default:
                CaloraSmallWidgetView(entry: entry)
            }
        }
        .containerBackground(canvasBg, for: .widget)
    }
}
