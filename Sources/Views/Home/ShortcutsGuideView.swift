import SwiftUI

struct ShortcutsGuideView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                // Header Hero
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color(hex: "00FFD1"))
                        Text("INSTANT ACCESS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: "00FFD1"))
                            .tracking(1.2)
                    }
                    
                    Text("Hardware Buttons & Lock Screen")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text("Launch Calora's AI food scanner in under a second directly from your Lock Screen, physical camera button, or Action Button.")
                        .font(.system(size: 15))
                        .foregroundColor(Color.white.opacity(0.6))
                        .lineSpacing(4)
                }
                .padding(.top, 16)

                // 1. Lock Screen Control (iOS 18)
                GuideCard(
                    badge: "iOS 18",
                    icon: "lock.fill",
                    title: "Lock Screen Bottom Button",
                    subtitle: "Replace the flashlight or camera with Calora",
                    accentColor: Color(hex: "00FFD1"),
                    steps: [
                        "Touch and hold your Lock Screen until Customize appears, then tap Customize.",
                        "Tap the Lock Screen preview, then tap the (-) on the bottom left or right shortcut icon.",
                        "Tap the (+) spot and select 'Scan Meal' under Calora.",
                        "Tap Done in the top-right corner to save."
                    ]
                )

                // 2. iPhone 16 Camera Control Button
                GuideCard(
                    badge: "iPhone 16 / 16 Pro",
                    icon: "camera.badge.ellipsis",
                    title: "Physical Camera Control",
                    subtitle: "Click the sapphire side button to launch Calora",
                    accentColor: Color(hex: "F5C842"),
                    steps: [
                        "Open the Settings app on your iPhone 16.",
                        "Navigate to Camera → Camera Control.",
                        "Choose 'Calora' from the list of available camera apps.",
                        "Click the physical button anytime to open the AI food scanner."
                    ]
                )

                // 3. Action Button
                GuideCard(
                    badge: "iPhone 15 Pro & 16",
                    icon: "button.programmable",
                    title: "Action Button Shortcut",
                    subtitle: "Press and hold the side button to scan instantly",
                    accentColor: Color(hex: "5EB8FF"),
                    steps: [
                        "Open Settings → Action Button.",
                        "Swipe across to the 'Shortcut' option.",
                        "Tap the chooser, search for 'Calora', and pick 'Scan Meal'.",
                        "Hold the Action button to launch Calora from anywhere."
                    ]
                )

                // 4. Siri & Spotlight
                GuideCard(
                    badge: "Hands-Free",
                    icon: "waveform",
                    title: "Siri Voice Tracking",
                    subtitle: "Speak naturally to log food",
                    accentColor: Color(hex: "FF7A7A"),
                    steps: [
                        "Say: 'Hey Siri, scan meal with Calora'",
                        "Say: 'Hey Siri, tell Calora what I ate'",
                        "Type 'Calora' or 'Scan meal' into Spotlight search"
                    ]
                )

                // Test Deep Link Button
                VStack(spacing: 12) {
                    Button(action: {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            NavigationCoordinator.shared.openScanner()
                        }
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "camera.viewfinder")
                                .font(.system(size: 16, weight: .bold))
                            Text("Test Instant Scanner Now")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(hex: "00FFD1"))
                        .clipShape(Capsule())
                        .shadow(color: Color(hex: "00FFD1").opacity(0.3), radius: 10)
                    }
                    
                    Text("Deep link: calora://scan")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.35))
                }
                .padding(.top, 8)
                .padding(.bottom, 36)
            }
            .padding(.horizontal, 20)
        }
        .background(Color(hex: "0D0D0F").ignoresSafeArea())
        .navigationTitle("Hardware & Lock Screen")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Subcomponents

private struct GuideCard: View {
    let badge: String
    let icon: String
    let title: String
    let subtitle: String
    let accentColor: Color
    let steps: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(alignment: .top) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(accentColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Text(badge)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(accentColor.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(Color.white.opacity(0.5))
                }
            }

            Divider().background(Color.white.opacity(0.08))

            // Steps
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 20, height: 20)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                        
                        Text(step)
                            .font(.system(size: 13))
                            .foregroundColor(Color.white.opacity(0.75))
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemBackground))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}
