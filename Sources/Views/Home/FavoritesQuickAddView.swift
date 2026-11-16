import SwiftUI

/// Shows the user's favorited meals as a quick-add sheet.
/// Tapping a meal pre-fills ResultsView so the user can review
/// macros and tap "Done" to log it instantly.
struct FavoritesQuickAddView: View {
    @Environment(\.dismiss) var dismiss
    @State private var supabaseManager = SupabaseManager.shared
    @Binding var showResults: Bool
    var onDismissAll: () -> Void

    private var favorites: [FoodLog] {
        // Deduplicate by name — keep most recent of each favourite
        var seen = Set<String>()
        return supabaseManager.savedLogs
            .filter { $0.isFavorite == true }
            .sorted { $0.date > $1.date }
            .filter { seen.insert($0.name.lowercased()).inserted }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: "0D0D0F").ignoresSafeArea()

                if favorites.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "heart.slash")
                            .font(.system(size: 48))
                            .foregroundColor(Color.white.opacity(0.15))
                        Text("No favorites yet")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.5))
                        Text("Tap the ♡ on any logged meal\nto save it here for quick re-logging.")
                            .font(.system(size: 13))
                            .foregroundColor(Color.white.opacity(0.3))
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            ForEach(favorites) { log in
                                FavoriteRow(log: log) {
                                    HapticManager.shared.mealLogged()
                                    // Clone the log with a fresh date so it logs as today
                                    var newLog = log
                                    newLog.id = UUID()
                                    newLog.date = Date()
                                    AIManager.shared.currentResult = newLog
                                    dismiss()
                                    onDismissAll()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                        showResults = true
                                    }
                                }
                            }
                        }
                        .padding(20)
                    }
                }
            }
            .navigationTitle("Favorites")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
        .onAppear {
            Task { await supabaseManager.fetchLogs() }
        }
    }
}

// MARK: - Favorite Row

struct FavoriteRow: View {
    let log: FoodLog
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                // Thumbnail
                FoodImageView(imageUrl: log.imageUrl, mealName: log.name, width: 60, height: 60, showPlaceholder: true)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                // Info
                VStack(alignment: .leading, spacing: 5) {
                    Text(log.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text("🔥 \(log.calories) kcal")
                            .font(.caption.bold())
                            .foregroundColor(Color.white.opacity(0.7))
                        if let score = log.healthScore {
                            Text("· \(score)/10")
                                .font(.caption)
                                .foregroundColor(Color.white.opacity(0.4))
                        }
                    }

                    HStack(spacing: 6) {
                        SmallPill(text: "P \(log.protein)g", color: Color(hex: "FF7A7A"))
                        SmallPill(text: "C \(log.carbs)g",   color: Color(hex: "F5C842"))
                        SmallPill(text: "F \(log.fat)g",     color: Color(hex: "5EB8FF"))
                    }
                }

                Spacer()

                // Re-log CTA
                VStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color.white.opacity(0.7))
                    Text("Log")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.4))
                }
            }
            .padding(14)
            .background(Color(hex: "1A1A1E"))
            .cornerRadius(18)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
