import SwiftUI
import UIKit

struct FoodImageView: View {
    let imageUrl: String?
    var mealName: String? = nil
    var width: CGFloat? = nil
    var height: CGFloat? = nil
    var showPlaceholder: Bool = true
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        Group {
            if let imgStr = imageUrl, imgStr.hasPrefix("http"), let url = URL(string: imgStr) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            Color(hex: "141418")
                            ProgressView()
                                .tint(.white)
                        }
                        .frame(maxWidth: width ?? .infinity, maxHeight: height ?? .infinity)
                    case .success(let image):
                        if let w = width, let h = height, w <= 120 {
                            // Compact square thumbnail for list feeds
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: w, height: h)
                                .clipped()
                        } else {
                            // Hero packaging presentation for Barcode results and FoodLogDetail
                            ZStack {
                                // 1. Ambient blurred background matching product colors
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxWidth: width ?? .infinity, maxHeight: height ?? .infinity)
                                    .blur(radius: 28)
                                    .opacity(0.42)
                                    .clipped()
                                
                                // Contrast gradient vignette
                                LinearGradient(
                                    colors: [Color.black.opacity(0.1), Color.black.opacity(0.65)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                
                                // 2. Crisp, un-cropped product packshot in foreground
                                image
                                    .resizable()
                                    .scaledToFit()
                                    .padding(.vertical, 20)
                                    .padding(.horizontal, 32)
                                    .shadow(color: Color.black.opacity(0.6), radius: 16, y: 8)
                            }
                            .frame(maxWidth: width ?? .infinity, maxHeight: height ?? .infinity)
                            .clipped()
                        }
                    case .failure:
                        editorialHero
                    @unknown default:
                        EmptyView()
                    }
                }
            } else if let b64 = imageUrl, let data = Data(base64Encoded: b64), let uiImage = UIImage(data: data) {
                // AI camera still photo (full edge-to-edge fill)
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: width ?? .infinity, maxHeight: height ?? .infinity)
                    .clipped()
            } else {
                if showPlaceholder {
                    editorialHero
                } else {
                    Color.clear
                }
            }
        }
        .frame(maxWidth: width != nil ? width : .infinity)
        .frame(height: height)
        .clipped()
    }
    
    private var ambientColor: Color {
        guard let name = mealName?.lowercased() else { return Color(hex: "F5C842") }
        if name.contains("coffee") || name.contains("latte") || name.contains("egg") || name.contains("toast") || name.contains("pancake") || name.contains("waffle") || name.contains("oat") {
            return Color(hex: "F5C842") // Amber warmth
        }
        if name.contains("salad") || name.contains("greens") || name.contains("vegan") || name.contains("matcha") || name.contains("fruit") || name.contains("apple") || name.contains("berry") {
            return Color(hex: "4CD964") // Fresh emerald
        }
        if name.contains("steak") || name.contains("meat") || name.contains("beef") || name.contains("bacon") || name.contains("pork") || name.contains("burger") || name.contains("pizza") {
            return Color(hex: "FF7A7A") // Coral ruby
        }
        if name.contains("salmon") || name.contains("sushi") || name.contains("fish") || name.contains("tuna") || name.contains("shake") || name.contains("protein") {
            return Color(hex: "5EB8FF") // Cerulean
        }
        return Color(hex: "F5C842") // Warm Amber fallback
    }
    
    @ViewBuilder
    private var editorialHero: some View {
        if let w = width, let h = height, w <= 120 {
            // Compact thumbnail placeholder for rows
            ZStack {
                colorScheme == .light ? Color(uiColor: .tertiarySystemFill) : Color(hex: "1A1A1E")
                Text(foodEmoji(for: mealName ?? ""))
                    .font(.system(size: w * 0.45))
            }
            .frame(width: w, height: h)
        } else {
            // Full editorial hero card for Voice, Quick Text, or missing image popups
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "1F1F2C"), Color(hex: "0D0D14")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Ambient glowing color orb matched to meal type
                Circle()
                    .fill(ambientColor.opacity(0.18))
                    .frame(width: 240, height: 240)
                    .blur(radius: 42)
                
                VStack(spacing: 10) {
                    Text(foodEmoji(for: mealName ?? ""))
                        .font(.system(size: 76))
                        .shadow(color: ambientColor.opacity(0.35), radius: 16, y: 6)
                    
                    if let name = mealName, !name.isEmpty {
                        Text(name)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 24)
                    }
                }
            }
            .frame(maxWidth: width ?? .infinity, maxHeight: height ?? .infinity)
            .clipped()
        }
    }
    
    private func foodEmoji(for text: String) -> String {
        let lower = text.lowercased()
        if lower.contains("coffee") || lower.contains("latte") || lower.contains("espresso") || lower.contains("cappuccino") { return "☕️" }
        if lower.contains("tea") || lower.contains("matcha") { return "🍵" }
        if lower.contains("egg") || lower.contains("omelet") || lower.contains("scramble") { return "🍳" }
        if lower.contains("bacon") || lower.contains("pork") || lower.contains("sausage") { return "🥓" }
        if lower.contains("salad") || lower.contains("greens") || lower.contains("lettuce") || lower.contains("bowl") { return "🥗" }
        if lower.contains("chicken") || lower.contains("turkey") || lower.contains("poultry") { return "🍗" }
        if lower.contains("steak") || lower.contains("beef") || lower.contains("meat") { return "🥩" }
        if lower.contains("pizza") { return "🍕" }
        if lower.contains("burger") || lower.contains("cheeseburger") { return "🍔" }
        if lower.contains("pasta") || lower.contains("spaghetti") || lower.contains("noodle") || lower.contains("ramen") { return "🍝" }
        if lower.contains("sushi") || lower.contains("salmon") || lower.contains("tuna") || lower.contains("fish") { return "🍣" }
        if lower.contains("sandwich") || lower.contains("toast") || lower.contains("bread") || lower.contains("bagel") { return "🥪" }
        if lower.contains("rice") || lower.contains("curry") { return "🍛" }
        if lower.contains("taco") || lower.contains("burrito") { return "🌮" }
        if lower.contains("soup") || lower.contains("stew") { return "🍲" }
        if lower.contains("oat") || lower.contains("cereal") || lower.contains("yogurt") { return "🥣" }
        if lower.contains("pancake") || lower.contains("waffle") { return "🥞" }
        if lower.contains("apple") || lower.contains("banana") || lower.contains("fruit") || lower.contains("berry") || lower.contains("smoothie") { return "🍓" }
        if lower.contains("protein") || lower.contains("shake") { return "🥤" }
        if lower.contains("cake") || lower.contains("cookie") || lower.contains("chocolate") || lower.contains("dessert") || lower.contains("ice cream") { return "🍰" }
        return "🍽️"
    }
}
