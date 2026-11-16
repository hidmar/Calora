import SwiftUI
import PhotosUI


struct ActionMenu: View {
    @Environment(\.dismiss) var dismiss
    @Binding var showCamera: Bool
    @Binding var showVoice: Bool
    @Binding var showBarcode: Bool
    @Binding var showText: Bool
    @Binding var showResults: Bool
    
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isProcessingGallery = false
    @State private var showPaywall = false
    @State private var showSuggestions = false
    @State private var showFavorites = false
    @AppStorage("freeScans") private var freeScans: Int = 3
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false
    
    var body: some View {
        ZStack {
            VStack(spacing: 20) {
                Capsule()
                    .fill(Color.gray.opacity(0.5))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                
                Text("Log Meal")
                    .font(.title2)
                    .bold()
                    .padding(.bottom, 4)
                
                VStack(spacing: 12) {
                    // MARK: - AI-powered options
                    ActionButton(title: "AI Camera", icon: "camera.viewfinder") {
                        HapticManager.shared.action()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            showCamera = true
                        }
                    }
                    
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                        HStack {
                            Image(systemName: "photo.on.rectangle")
                                .font(.title3)
                                .frame(width: 30)
                            Text("Upload Photo")
                                .font(.headline)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                        .foregroundColor(.primary)
                    }
                    .onChange(of: selectedPhotoItem) { _, newItem in
                        guard let newItem else { return }
                        if hasLifetimePremium || freeScans > 0 {
                            Task {
                                isProcessingGallery = true
                                if let data = try? await newItem.loadTransferable(type: Data.self) {
                                    if !hasLifetimePremium { freeScans -= 1 }
                                    await AIManager.shared.analyzeImage(data)
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                        showResults = true
                                    }
                                }
                                isProcessingGallery = false
                                selectedPhotoItem = nil
                            }
                        } else {
                            selectedPhotoItem = nil
                            showPaywall = true
                            SuperwallManager.shared.showPaywall()
                        }
                    }
                    
                    ActionButton(title: "Voice Log", icon: "mic.fill") {
                        HapticManager.shared.action()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            showVoice = true
                        }
                    }
                    
                    ActionButton(title: "Barcode Scan", icon: "barcode.viewfinder") {
                        HapticManager.shared.action()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            showBarcode = true
                        }
                    }
                    
                    ActionButton(title: "Quick Text", icon: "text.cursor") {
                        HapticManager.shared.action()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            showText = true
                        }
                    }
                    
                    // MARK: - Divider
                    HStack {
                        Rectangle().fill(Color.gray.opacity(0.2)).frame(height: 1)
                        Text("Quick")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .fixedSize()
                        Rectangle().fill(Color.gray.opacity(0.2)).frame(height: 1)
                    }
                    .padding(.vertical, 4)
                    
                    // MARK: - Smart shortcuts
                    HStack(spacing: 12) {
                        // Favorites
                        QuickShortcutButton(title: "Favorites", icon: "heart.fill", color: Color(hex: "FF7A7A")) {
                            HapticManager.shared.selectionChange()
                            showFavorites = true
                        }
                        // AI Suggestions
                        QuickShortcutButton(title: "What to eat?", icon: "sparkles", color: Color(hex: "F5C842")) {
                            HapticManager.shared.selectionChange()
                            showSuggestions = true
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer()
            }
            
            if isProcessingGallery {
                ZStack {
                    Color.black.opacity(0.6).ignoresSafeArea()
                    PulsingLogoView(text: "Analyzing Photo...")
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallMockView()
        }
        .sheet(isPresented: $showSuggestions) {
            MealSuggestionsView()
        }
        .sheet(isPresented: $showFavorites) {
            FavoritesQuickAddView(showResults: $showResults, onDismissAll: { dismiss() })
        }
    }
}

// MARK: - Quick Shortcut Button

struct QuickShortcutButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(color)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(14)
        }
    }
}

struct ActionButton: View {
    let title: String
    let icon: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .frame(width: 30)
                Text(title)
                    .font(.headline)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.gray)
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .foregroundColor(.primary)
        }
    }
}
