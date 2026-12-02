import SwiftUI
import PhotosUI

struct MainScreen: View {
    @Environment(\.dismiss) var dismiss
    @State private var cameraManager = CameraManager()
    @AppStorage("freeScans") private var freeScans: Int = 3
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false
    @State private var showPaywall = false
    @State private var aiManager = AIManager.shared
    @State private var showResults = false
    @State private var frozenImage: UIImage? = nil
    @State private var showShutterFlash: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showActionMenu = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // MARK: Camera Preview (Kept mounted to avoid session tear-down and FOV shifts)
            if cameraManager.isCameraAvailable {
                CameraPreviewView(session: cameraManager.session) { point in
                    cameraManager.focus(at: point)
                }
                .ignoresSafeArea()
            } else {
                Text("Camera feed not available in Simulator")
                    .foregroundColor(.white.opacity(0.7))
                    .font(.caption)
                    .padding()
                    .background(Color.black)
            }

            // MARK: Captured Still Photo Overlay
            if let frozen = frozenImage {
                GeometryReader { geo in
                    Image(uiImage: frozen)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                .ignoresSafeArea()
                .transition(.opacity)
            }

            // MARK: Soft Top & Bottom Scrims (keeps controls legible on light plates/tables)
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.black.opacity(0.45), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 140)

                Spacer()

                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.65)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 240)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // MARK: Shutter Flash Effect
            if showShutterFlash {
                Color.white
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            // MARK: Organic Rounded Camera Viewfinder
            if frozenImage == nil && !aiManager.isAnalyzing && !cameraManager.isProcessing {
                ViewfinderCornerBrackets()
                    .frame(width: 268, height: 268)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            // MARK: HUD Controls
            VStack(spacing: 0) {
                // Top Bar
                HStack(spacing: 10) {
                    Button(action: {
                        HapticManager.shared.soft()
                        cameraManager.stopSession()
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
                    }

                    Spacer()

                    if cameraManager.hasUltraWide && frozenImage == nil && !aiManager.isAnalyzing {
                        Button(action: {
                            HapticManager.shared.selectionChange()
                            cameraManager.toggleLens()
                        }) {
                            Text(cameraManager.isUltraWide ? "0.5×" : "1×")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                        }
                    }

                    if !hasLifetimePremium {
                        Text("\(freeScans) Scans Left")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                    } else {
                        Text("✦ Premium")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer()

                // Bottom Area: Analyzing Status OR 4-Card Mode Dock + Shutter Row
                if aiManager.isAnalyzing || cameraManager.isProcessing {
                    HStack(spacing: 12) {
                        ProgressView()
                            .tint(.white)
                        Text(aiManager.isAnalyzing ? "Analyzing meal..." : "Capturing...")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.25), radius: 10)
                    .padding(.bottom, 42)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else if frozenImage == nil {
                    VStack(spacing: 22) {
                        // 4-Card Mode Dock
                        HStack(spacing: 10) {
                            ScannerModeCard(
                                title: "Scan Food",
                                icon: "viewfinder",
                                isActive: true
                            ) {
                                HapticManager.shared.tap()
                            }

                            ScannerModeCard(
                                title: "Barcode",
                                icon: "barcode.viewfinder",
                                isActive: false
                            ) {
                                switchToOtherMode {
                                    NavigationCoordinator.shared.showBarcodeScanner = true
                                }
                            }

                            ScannerModeCard(
                                title: "Voice",
                                icon: "mic.fill",
                                isActive: false
                            ) {
                                switchToOtherMode {
                                    NavigationCoordinator.shared.showVoiceLog = true
                                }
                            }

                            PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                                ScannerModeCardLabel(
                                    title: "Gallery",
                                    icon: "photo.on.rectangle",
                                    isActive: false
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 20)

                        // Shutter Row: Flash | Shutter | More Options
                        HStack {
                            Button(action: {
                                HapticManager.shared.tap()
                                cameraManager.toggleTorch()
                            }) {
                                Image(systemName: cameraManager.isTorchOn ? "bolt.fill" : "bolt.slash.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(cameraManager.isTorchOn ? Color(hex: "F5C842") : .white)
                                    .frame(width: 48, height: 48)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
                            }

                            Spacer()

                            Button(action: handleCapture) {
                                ZStack {
                                    Circle()
                                        .strokeBorder(Color.white, lineWidth: 3.5)
                                        .frame(width: 76, height: 76)
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 62, height: 62)
                                }
                                .shadow(color: .black.opacity(0.25), radius: 10)
                            }

                            Spacer()

                            Button(action: {
                                HapticManager.shared.action()
                                showActionMenu = true
                            }) {
                                Image(systemName: "square.grid.2x2")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 48, height: 48)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
                            }
                        }
                        .padding(.horizontal, 36)
                    }
                    .padding(.bottom, 28)
                    .transition(.opacity)
                }
            }
        }
        .onAppear {
            aiManager.prewarmConnection()
            cameraManager.checkPermissionsAndStart()
            cameraManager.startSession()
        }
        .onDisappear {
            cameraManager.stopSession()
        }
        .onChange(of: cameraManager.capturedImageData) { _, newData in
            if let data = newData {
                if let uiImage = cameraManager.capturedPreviewImage ?? UIImage(data: data) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        frozenImage = uiImage
                    }
                }
                Task {
                    await aiManager.analyzeImage(data, alreadyOptimized: true)
                    cameraManager.capturedImageData = nil
                    cameraManager.capturedPreviewImage = nil
                }
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            if hasLifetimePremium || freeScans > 0 {
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        if !hasLifetimePremium { freeScans -= 1 }
                        if let uiImage = UIImage(data: data) {
                            await MainActor.run {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    frozenImage = uiImage
                                }
                            }
                        }
                        await aiManager.analyzeImage(data, alreadyOptimized: false)
                    }
                    await MainActor.run {
                        selectedPhotoItem = nil
                    }
                }
            } else {
                selectedPhotoItem = nil
                showPaywall = true
                SuperwallManager.shared.showPaywall()
            }
        }
        .onChange(of: aiManager.isAnalyzing) { _, isAnalyzing in
            if !isAnalyzing {
                if aiManager.currentResult != nil {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    showResults = true
                } else if aiManager.analysisError != nil {
                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                    showResults = true
                }
            }
        }
        .sheet(isPresented: $showActionMenu) {
            ActionMenu(
                showCamera: Binding(
                    get: { true },
                    set: { _ in showActionMenu = false }
                ),
                showVoice: Binding(
                    get: { false },
                    set: { newVal in
                        if newVal {
                            showActionMenu = false
                            switchToOtherMode { NavigationCoordinator.shared.showVoiceLog = true }
                        }
                    }
                ),
                showBarcode: Binding(
                    get: { false },
                    set: { newVal in
                        if newVal {
                            showActionMenu = false
                            switchToOtherMode { NavigationCoordinator.shared.showBarcodeScanner = true }
                        }
                    }
                ),
                showText: Binding(
                    get: { false },
                    set: { newVal in
                        if newVal {
                            showActionMenu = false
                            switchToOtherMode { NavigationCoordinator.shared.showQuickText = true }
                        }
                    }
                ),
                showResults: $showResults
            )
            .presentationDetents([.fraction(0.68), .large])
        }
        .sheet(isPresented: $showPaywall) {
            PaywallMockView()
        }
        .sheet(isPresented: $showResults, onDismiss: {
            withAnimation(.easeInOut(duration: 0.2)) {
                frozenImage = nil
            }
            cameraManager.startSession()
        }) {
            if let result = aiManager.currentResult {
                ResultsView(foodLog: result)
            } else if let error = aiManager.analysisError {
                VStack {
                    Text("Analysis Error").font(.headline)
                    Text(error).foregroundColor(.red)
                }.padding()
            }
        }
    }

    private func switchToOtherMode(_ openTarget: @escaping () -> Void) {
        HapticManager.shared.selectionChange()
        cameraManager.stopSession()
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            openTarget()
        }
    }

    private func handleCapture() {
        if hasLifetimePremium || freeScans > 0 {
            if !hasLifetimePremium { freeScans -= 1 }

            withAnimation(.easeInOut(duration: 0.08)) {
                showShutterFlash = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
                withAnimation(.easeOut(duration: 0.12)) {
                    showShutterFlash = false
                }
            }

            cameraManager.capturePhoto()
        } else {
            showPaywall = true
            SuperwallManager.shared.showPaywall()
        }
    }
}

// MARK: - Scanner Mode Dock Cards

private struct ScannerModeCard: View {
    let title: String
    let icon: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ScannerModeCardLabel(title: title, icon: icon, isActive: isActive)
        }
        .buttonStyle(.plain)
    }
}

private struct ScannerModeCardLabel: View {
    let title: String
    let icon: String
    let isActive: Bool

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
        }
        .foregroundColor(isActive ? Color(hex: "111113") : .white)
        .frame(maxWidth: .infinity)
        .frame(height: 68)
        .background {
            if isActive {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.94))
            } else {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isActive ? Color.white : Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

// MARK: - Paywall Mock & Components

struct PaywallMockView: View {
    @Environment(\.dismiss) var dismiss
    @State private var selectedPlan: Int = 1
    
    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(gradient: Gradient(colors: [Color(hex: "1A1A24"), Color.black]), startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 32) {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 40))
                            .foregroundColor(Color(hex: "F5C842"))
                            .padding(.top, 40)
                        
                        Text("Unlock Unlimited AI Scans")
                            .font(.system(size: 32, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 20)
                    }
                    
                    VStack(alignment: .leading, spacing: 18) {
                        FeatureRow(text: "Unlimited AI Scans")
                        FeatureRow(text: "Verified Barcode Database")
                        FeatureRow(text: "Macro Rollover")
                    }
                    .padding(.horizontal, 30)
                    
                    VStack(spacing: 16) {
                        Button(action: { selectedPlan = 0 }) {
                            PricingTier(
                                title: "Monthly",
                                price: "$8.99/mo",
                                isSelected: selectedPlan == 0,
                                isBestValue: false
                            )
                        }
                        
                        Button(action: { selectedPlan = 1 }) {
                            PricingTier(
                                title: "Yearly",
                                price: "$49.99/yr",
                                isSelected: selectedPlan == 1,
                                isBestValue: true,
                                subtitle: "Just $4.16/mo"
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer().frame(height: 140)
                }
            }
            
            VStack(spacing: 12) {
                Button(action: { dismiss() }) {
                    Text("Start 3-Day Free Trial")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.white)
                        .cornerRadius(30)
                        .shadow(color: Color.white.opacity(0.3), radius: 15, y: 5)
                }
                .padding(.horizontal, 24)
                
                Text("Cancel anytime. No commitment.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.5))
                
                Button(action: { dismiss() }) {
                    Text("Dismiss")
                        .font(.footnote)
                        .foregroundColor(Color.white.opacity(0.3))
                        .padding(.top, 8)
                }
            }
            .padding(.bottom, 20)
            .background(
                LinearGradient(gradient: Gradient(colors: [Color.black.opacity(0.0), Color.black]), startPoint: .top, endPoint: .bottom)
                    .frame(height: 180)
                    .offset(y: 20)
            )
        }
    }
}

struct FeatureRow: View {
    let text: String
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(Color(hex: "4CD964"))
                .font(.system(size: 22))
            Text(text)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white)
        }
    }
}

struct PricingTier: View {
    let title: String
    let price: String
    let isSelected: Bool
    let isBestValue: Bool
    var subtitle: String? = nil
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    if let sub = subtitle {
                        Text(sub)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Color(hex: "F5C842"))
                    }
                }
                Spacer()
                Text(price)
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            .background(Color(hex: "1A1A1E"))
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? Color(hex: "F5C842") : Color.white.opacity(0.1), lineWidth: isSelected ? 3 : 1)
            )
            .shadow(color: isSelected ? Color(hex: "F5C842").opacity(0.4) : .clear, radius: 10)
            
            if isBestValue {
                Text("BEST VALUE")
                    .font(.system(size: 10, weight: .black))
                    .foregroundColor(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(hex: "F5C842"))
                    .clipShape(Capsule())
                    .offset(x: -20, y: -10)
            }
        }
    }
}

// MARK: - Organic Rounded Viewfinder Corner Brackets

struct ViewfinderCornerBrackets: View {
    var body: some View {
        OrganicCornerArcs(armLength: 26, cornerRadius: 26)
            .stroke(
                Color.white.opacity(0.92),
                style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
            )
            .shadow(color: Color.black.opacity(0.35), radius: 6)
    }
}

private struct OrganicCornerArcs: Shape {
    let armLength: CGFloat
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = min(cornerRadius, rect.width / 2, rect.height / 2)
        let arm = armLength
        var p = Path()

        // Top Left
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + r + arm))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX + r + arm, y: rect.minY))

        // Top Right
        p.move(to: CGPoint(x: rect.maxX - r - arm, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(270), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + r + arm))

        // Bottom Right
        p.move(to: CGPoint(x: rect.maxX, y: rect.maxY - r - arm))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
                 radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX - r - arm, y: rect.maxY))

        // Bottom Left
        p.move(to: CGPoint(x: rect.minX + r + arm, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
                 radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - r - arm))

        return p
    }
}
