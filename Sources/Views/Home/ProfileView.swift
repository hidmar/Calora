import SwiftUI
import PhotosUI

struct ProfileView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = true
    @AppStorage("freeScans")           private var freeScans: Int = 3
    @AppStorage("userName")            private var userName: String = "Alex"
    @State private var profileImageManager = ProfileImageManager.shared
    @State private var appearance = AppearanceManager.shared
    @Environment(\.colorScheme) private var colorScheme

    // Biometrics
    @AppStorage("userHeight")    private var height: Double = 180.0
    @AppStorage("userWeight")    private var weight: Double = 85.0
    @AppStorage("targetWeight")  private var targetWeight: Double = 80.0
    @AppStorage("userAge")       private var age: Int = 25
    @AppStorage("userSex")       private var userSex: String = "Male"

    // Preferences
    @AppStorage("activityLevel")      private var activityLevel = "Lightly Active"
    @AppStorage("weeklyGoal")         private var weeklyGoal = "Maintenance"
    @AppStorage("macroSplit")         private var macroSplit = "Balanced"
    @AppStorage("waterGoal")          private var waterGoal: Int = 2000
    @AppStorage("dailyCalorieGoal")   private var dailyCalorieGoal: Int = 2000
    @AppStorage("baseProtein")        private var baseProtein: Int = 150
    @AppStorage("baseCarbs")          private var baseCarbs: Int = 200
    @AppStorage("baseFat")            private var baseFat: Int = 65
    @AppStorage("enableRollover")     private var enableRollover: Bool = true
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false


    @State private var showPaywall = false
    @State private var showCouponAlert = false
    @State private var couponCode = ""
    @State private var isEditingName = false
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var pendingCropImage: UIImage? = nil
    @FocusState private var isNumberFieldFocused: Bool
    @FocusState private var isNameFieldFocused: Bool

    let activityLevels = ["Sedentary", "Lightly Active", "Highly Active"]
    let weeklyGoals    = ["-0.5 kg/week", "Maintenance", "+0.2 kg/week"]
    let macroSplits    = ["Balanced", "High Protein", "Keto/Low Carb"]
    let sexOptions     = ["Male", "Female"]

    var body: some View {
        NavigationView {
            ZStack {
                (colorScheme == .light ? Color(uiColor: .systemGroupedBackground) : Color(hex: "0D0D0F")).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {

                        // MARK: Header Card
                        VStack(spacing: 16) {
                            // Avatar picker
                            PhotosPicker(
                                selection: $selectedItem,
                                matching: .images,
                                photoLibrary: .shared()
                            ) {
                                ZStack(alignment: .bottomTrailing) {
                                    Group {
                                        if let img = profileImageManager.avatarImage {
                                            Image(uiImage: img)
                                                .resizable()
                                                .scaledToFill()
                                        } else {
                                            ZStack {
                                                colorScheme == .light ? Color.black.opacity(0.06) : Color.white.opacity(0.1)
                                                Image(systemName: "person.fill")
                                                    .font(.system(size: 44))
                                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.4))
                                            }
                                        }
                                    }
                                    .frame(width: 96, height: 96)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(colorScheme == .light ? Color.black.opacity(0.1) : Color.white.opacity(0.2), lineWidth: 2))

                                    // Camera badge
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(colorScheme == .light ? .white : .black)
                                        .frame(width: 28, height: 28)
                                        .background(colorScheme == .light ? Color.black : Color.white)
                                        .clipShape(Circle())
                                        .offset(x: 2, y: 2)
                                }
                            }
                            .onChange(of: selectedItem) { _, newItem in
                                Task {
                                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                                       let image = UIImage(data: data) {
                                        await MainActor.run {
                                            pendingCropImage = image
                                        }
                                    }
                                }
                            }

                            // Name and Badge
                            VStack(spacing: 4) {
                                if isEditingName {
                                    TextField("Your name", text: $userName)
                                        .font(.system(size: 22, weight: .bold))
                                        .multilineTextAlignment(.center)
                                        .foregroundColor(colorScheme == .light ? .primary : .white)
                                        .focused($isNameFieldFocused)
                                        .onSubmit { isEditingName = false }
                                        .autocorrectionDisabled()
                                } else {
                                    Button(action: { isEditingName = true }) {
                                        Text("Welcome back, \(userName)")
                                            .font(.system(size: 22, weight: .bold))
                                            .foregroundColor(colorScheme == .light ? .primary : .white)
                                    }
                                }
                                
                                if hasLifetimePremium {
                                    Text("Calora Premium")
                                        .font(.system(size: 11, weight: .bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            LinearGradient(colors: [Color(hex: "F5C842"), Color(hex: "F59E0B")], startPoint: .topLeading, endPoint: .bottomTrailing)
                                        )
                                        .foregroundColor(.black)
                                        .cornerRadius(6)
                                }
                            }

                            // Health Score metric
                            HStack(spacing: 8) {
                                Image(systemName: "heart.text.square.fill")
                                    .foregroundColor(Color(hex: "4CD964"))
                                Text("Daily Health Score")
                                    .font(.subheadline)
                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                Spacer()
                                Text(String(format: "%.1f / 10", NutritionManager.shared.dailyHealthScore(logs: SupabaseManager.shared.savedLogs)))
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(Color(hex: "4CD964"))
                            }
                            .padding(14)
                            .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color.white.opacity(0.06))
                            .cornerRadius(14)
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity)

                        // MARK: Sections
                        VStack(spacing: 2) {

                            ProfileSection(title: "Biometrics") {
                                VStack(spacing: 12) {
                                    HStack(spacing: 12) {
                                        // Current Weight
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text("Current Weight")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                                TextField("70", value: $weight, format: .number)
                                                    .keyboardType(.decimalPad)
                                                    .focused($isNumberFieldFocused)
                                                    .font(.system(size: 24, weight: .bold))
                                                    .foregroundColor(colorScheme == .light ? .primary : .white)
                                                Text("kg")
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            }
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                                        .cornerRadius(16)
                                        
                                        // Target Weight
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack {
                                                Text("Target Weight")
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                                Spacer()
                                                let delta = targetWeight - weight
                                                if delta != 0 {
                                                    let deltaText = delta > 0 ? "+\(String(format: "%.1f", delta))" : "\(String(format: "%.1f", delta))"
                                                    let deltaColor = delta > 0 ? Color(hex: "FF7A7A") : Color(hex: "4CD964")
                                                    Text(deltaText)
                                                        .font(.system(size: 10, weight: .bold))
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(deltaColor.opacity(0.2))
                                                        .foregroundColor(deltaColor)
                                                        .cornerRadius(6)
                                                }
                                            }
                                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                                TextField("65", value: $targetWeight, format: .number)
                                                    .keyboardType(.decimalPad)
                                                    .focused($isNumberFieldFocused)
                                                    .font(.system(size: 24, weight: .bold))
                                                    .foregroundColor(colorScheme == .light ? .primary : .white)
                                                Text("kg")
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            }
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                                        .cornerRadius(16)
                                    }
                                    
                                    HStack(spacing: 12) {
                                        // Height
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text("Height")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                                TextField("175", value: $height, format: .number)
                                                    .keyboardType(.decimalPad)
                                                    .focused($isNumberFieldFocused)
                                                    .font(.system(size: 24, weight: .bold))
                                                    .foregroundColor(colorScheme == .light ? .primary : .white)
                                                Text("cm")
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            }
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                                        .cornerRadius(16)
                                        
                                        // Age
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text("Age")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                                TextField("25", value: $age, format: .number)
                                                    .keyboardType(.numberPad)
                                                    .focused($isNumberFieldFocused)
                                                    .font(.system(size: 24, weight: .bold))
                                                    .foregroundColor(colorScheme == .light ? .primary : .white)
                                                Text("yrs")
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
                                            }
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                                        .cornerRadius(16)
                                    }
                                    // Sex Picker
                                    ProfilePickerRow(icon: "person.fill", label: "Biological Sex", selection: $userSex, options: sexOptions)
                                }
                            }
                            
                            ProfileSection(title: "Goals", isGrouped: true) {
                                ProfilePickerRow(icon: "figure.walk", label: "Activity Level", selection: $activityLevel, options: activityLevels)
                                Divider().background(Color.white.opacity(0.1)).padding(.leading, 44)
                                ProfilePickerRow(icon: "chart.bar.fill", label: "Weekly Goal", selection: $weeklyGoal, options: weeklyGoals)
                                Divider().background(Color.white.opacity(0.1)).padding(.leading, 44)
                                ProfilePickerRow(icon: "chart.pie.fill", label: "Macro Split", selection: $macroSplit, options: macroSplits)
                                Divider().background(Color.white.opacity(0.1)).padding(.leading, 44)
                                ProfileRow(icon: "drop.fill", label: "Water Goal (ml)") {
                                    TextField("2000", value: $waterGoal, format: .number)
                                        .numericStyle()
                                        .focused($isNumberFieldFocused)
                                }
                            }

                            ProfileSection(title: "Nutrition Targets", isGrouped: true) {
                                ProfileRow(icon: "flame.fill", label: "Calorie Target") {
                                    TextField("2000", value: $dailyCalorieGoal, format: .number)
                                        .numericStyle()
                                        .focused($isNumberFieldFocused)
                                }
                                Divider().background(Color.white.opacity(0.1)).padding(.leading, 44)
                                ProfileRow(icon: "chart.bar.doc.horizontal.fill", label: "Protein Target (g)") {
                                    TextField("150", value: $baseProtein, format: .number)
                                        .numericStyle()
                                        .focused($isNumberFieldFocused)
                                }
                                Divider().background(Color.white.opacity(0.1)).padding(.leading, 44)
                                ProfileRow(icon: "leaf.fill", label: "Carbs Target (g)") {
                                    TextField("200", value: $baseCarbs, format: .number)
                                        .numericStyle()
                                        .focused($isNumberFieldFocused)
                                }
                                Divider().background(Color.white.opacity(0.1)).padding(.leading, 44)
                                ProfileRow(icon: "drop.triangle.fill", label: "Fat Target (g)") {
                                    TextField("65", value: $baseFat, format: .number)
                                        .numericStyle()
                                        .focused($isNumberFieldFocused)
                                }
                                Divider().background(colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.1)).padding(.leading, 44)
                                HStack {
                                    Image(systemName: "arrow.2.circlepath")
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
                                    Text("Calorie Rollover")
                                        .font(.system(size: 15))
                                        .foregroundColor(colorScheme == .light ? .primary : .white)
                                    Spacer()
                                    Toggle("", isOn: $enableRollover)
                                        .tint(Color.primary)
                                        .labelsHidden()
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }
                            
                            ProfileSection(title: "Theme", isGrouped: true) {
                                HStack(spacing: 12) {
                                    Image(systemName: "circle.lefthalf.filled")
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
                                    Text("Interface Theme")
                                        .font(.system(size: 15))
                                        .foregroundColor(colorScheme == .light ? .primary : .white)
                                    Spacer()
                                    AppearancePicker(selection: $appearance.colorSchemeRaw)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }

                            ProfileSection(title: "Shortcuts & Hardware Controls", isGrouped: true) {
                                NavigationLink(destination: ShortcutsGuideView()) {
                                    HStack {
                                        Image(systemName: "camera.viewfinder")
                                            .frame(width: 24, height: 24)
                                            .foregroundColor(colorScheme == .light ? Color.primary : Color.white)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Lock Screen & Camera Control")
                                                .font(.system(size: 15))
                                                .foregroundColor(colorScheme == .light ? .primary : .white)
                                            Text("iOS 18 Controls, Action Button, Siri")
                                                .font(.system(size: 12))
                                                .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.4))
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.bold())
                                            .foregroundColor(colorScheme == .light ? Color(uiColor: .tertiaryLabel) : Color.white.opacity(0.3))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                }
                                
                                Divider().background(colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.1)).padding(.leading, 44)
                                
                                Button(action: {
                                    NavigationCoordinator.shared.openScanner()
                                }) {
                                    HStack {
                                        Image(systemName: "bolt.fill")
                                            .frame(width: 24, height: 24)
                                            .foregroundColor(Color(hex: "F5C842"))
                                        Text("Test Instant Scanner (Deep Link)")
                                            .font(.system(size: 15))
                                            .foregroundColor(colorScheme == .light ? .primary : .white)
                                        Spacer()
                                        Text("calora://scan")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.4))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                }
                            }
                            
                            ProfileSection(title: "Account", isGrouped: true) {
                                Button(action: { showPaywall = true }) {
                                    HStack {
                                        Image(systemName: "creditcard.fill")
                                            .frame(width: 24, height: 24)
                                            .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
                                        Text("Manage Subscription")
                                            .font(.system(size: 15))
                                            .foregroundColor(colorScheme == .light ? .primary : .white)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.bold())
                                            .foregroundColor(colorScheme == .light ? Color(uiColor: .tertiaryLabel) : Color.white.opacity(0.3))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                }
                                
                                Divider().background(colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.1)).padding(.leading, 44)
                                Button(action: { showCouponAlert = true }) {
                                    HStack {
                                        Image(systemName: "gift.fill")
                                            .frame(width: 24, height: 24)
                                            .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
                                        Text("Redeem Coupon")
                                            .font(.system(size: 15))
                                            .foregroundColor(colorScheme == .light ? .primary : .white)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.bold())
                                            .foregroundColor(colorScheme == .light ? Color(uiColor: .tertiaryLabel) : Color.white.opacity(0.3))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                }
                            }

                            // Sign out
                            ProfileSection(title: "", isGrouped: true) {
                                Button(action: {
                                    Task { await AuthManager.shared.signOut() }
                                }) {
                                    Text("Sign Out")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(Color(hex: "FF7A7A"))
                                        .frame(maxWidth: .infinity, alignment: .center)
                                        .padding(.vertical, 14)
                                }
                            }
                        }

                        Spacer().frame(height: 60)
                    }
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isNumberFieldFocused = false
                        isNameFieldFocused = false
                    }
                    .fontWeight(.semibold)
                }
            }
            .fullScreenCover(item: Binding(
                get: { pendingCropImage.map { IdentifiableImage(image: $0) } },
                set: { if $0 == nil { pendingCropImage = nil } }
            )) { identifiable in
                CircularCropView(
                    image: identifiable.image,
                    onCrop: { cropped in
                        profileImageManager.saveAvatar(cropped)
                        pendingCropImage = nil
                        selectedItem = nil
                    },
                    onCancel: {
                        pendingCropImage = nil
                        selectedItem = nil
                    }
                )
            }
            .sheet(isPresented: $showPaywall) {
                PaywallMockView()
            }
            .alert("Redeem Coupon", isPresented: $showCouponAlert) {
                TextField("Code", text: $couponCode)
                Button("Redeem") {
                    if couponCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == "ADMIN" {
                        hasLifetimePremium = true
                    }
                    couponCode = ""
                }
                Button("Cancel", role: .cancel) { couponCode = "" }
            } message: {
                Text("Enter promo code to unlock features.")
            }
            .alert("Premium Unlocked", isPresented: Binding(
                get: { hasLifetimePremium && couponCode.uppercased() == "ADMIN" },
                set: { _ in couponCode = "" }
            )) {
                Button("Awesome", role: .cancel) { couponCode = "" }
            } message: {
                Text("You now have lifetime premium access!")
            }
        }
        .onChange(of: weight) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: height) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: age) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: userSex) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: activityLevel) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: weeklyGoal) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: macroSplit) { _, _ in NutritionManager.shared.recalculateTargets() }
        .onChange(of: userName) { _, _ in Task.detached { await SupabaseManager.shared.saveProfile() } }
    }
}

// MARK: - Appearance Picker (Dark / Light / System)

struct AppearancePicker: View {
    @Binding var selection: String
    @Environment(\.colorScheme) private var colorScheme

    private let options: [(label: String, value: String, icon: String)] = [
        ("Dark",   "dark",   "moon.fill"),
        ("Light",  "light",  "sun.max.fill"),
        ("System", "system", "circle.lefthalf.filled")
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let isSelected = selection == option.value
                Button(action: {
                    HapticManager.shared.soft()
                    selection = option.value
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: option.icon)
                            .font(.system(size: 10, weight: .semibold))
                        Text(option.label)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        isSelected
                            ? (colorScheme == .light ? Color.black.opacity(0.1) : Color.white.opacity(0.15))
                            : Color.clear
                    )
                    .foregroundColor(
                        isSelected
                            ? (colorScheme == .light ? .black : .white)
                            : (colorScheme == .light ? Color.secondary : Color.white.opacity(0.4))
                    )
                    .cornerRadius(8)
                    .animation(.easeInOut(duration: 0.15), value: selection)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(colorScheme == .light ? Color.black.opacity(0.05) : Color.white.opacity(0.06))
        .cornerRadius(10)
    }
}


struct ProfileSection<Content: View>: View {
    let title: String
    var isGrouped: Bool = false
    @Environment(\.colorScheme) private var colorScheme
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if !title.isEmpty {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.35))
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 8)
            }
            if isGrouped {
                VStack(spacing: 0) {
                    content
                }
                .background(Color(uiColor: .secondarySystemGroupedBackground))
                .cornerRadius(16)
                .padding(.horizontal, 20)
            } else {
                content
                    .padding(.horizontal, 20)
            }
        }
    }
}

struct ProfileRow<Content: View>: View {
    var icon: String? = nil
    let label: String
    @Environment(\.colorScheme) private var colorScheme
    @ViewBuilder let trailing: Content

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .frame(width: 24, height: 24)
                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
            }
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(colorScheme == .light ? .primary : .white)
            Spacer()
            trailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

struct ProfilePickerRow: View {
    var icon: String? = nil
    let label: String
    @Binding var selection: String
    let options: [String]
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .frame(width: 24, height: 24)
                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
            }
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(colorScheme == .light ? .primary : .white)
            Spacer()
            Menu {
                Picker("", selection: $selection) {
                    ForEach(options, id: \.self) { Text($0).tag($0) }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selection)
                        .font(.system(size: 15))
                        .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.6))
                        .lineLimit(1)
                        .layoutPriority(1)
                    
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(colorScheme == .light ? Color(uiColor: .tertiaryLabel) : Color.white.opacity(0.4))
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}


