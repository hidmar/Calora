import SwiftUI

struct MainScreen: View {
    @Environment(\.dismiss) var dismiss
    @State private var cameraManager = CameraManager()
    @AppStorage("freeScans") private var freeScans: Int = 3
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false
    @State private var showPaywall = false
    @State private var aiManager = AIManager.shared
    @State private var showResults = false
    @State private var frozenImage: UIImage? = nil   // ← holds the captured still frame
    @State private var showShutterFlash: Bool = false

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
                    .foregroundColor(.white)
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

                // High-tech laser sweep across the still photo
                if aiManager.isAnalyzing {
                    LaserScannerView()
                        .ignoresSafeArea()
                }
            }

            // MARK: Shutter Flash Effect
            if showShutterFlash {
                Color.white
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            // MARK: Volumetric Scale Calibration Reticle
            if frozenImage == nil && !aiManager.isAnalyzing {
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                            .frame(width: 270, height: 270)
                        
                        ViewfinderCornerBrackets()
                            .frame(width: 280, height: 280)
                    }
                    
                    HStack(spacing: 6) {
                        Image(systemName: "ruler.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color(hex: "00FFD1"))
                        Text("Auto-Scale: Include plate rim or utensil to calibrate portion")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.3), radius: 6)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }

            // MARK: Top Navigation & Status Bar
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                            .background(Circle().fill(Color.black.opacity(0.5)))
                    }
                    .padding()

                    Spacer()

                    if !hasLifetimePremium {
                        Text("\(freeScans) Scans Left")
                            .font(.subheadline)
                            .bold()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial)
                            .cornerRadius(20)
                            .padding()
                    } else {
                        Text("✦ Premium")
                            .font(.subheadline)
                            .bold()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial)
                            .cornerRadius(20)
                            .padding()
                    }
                }

                Spacer()

                // MARK: Bottom Controls (Capture Button or Scanning Status Pill)
                if aiManager.isAnalyzing || cameraManager.isProcessing {
                    // Sleek unified futuristic status capsule (does not obscure the food)
                    HStack(spacing: 12) {
                        ProgressView()
                            .tint(Color(hex: "00FFD1"))
                        Text(aiManager.isAnalyzing ? "Analyzing nutrition..." : "Capturing...")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color(hex: "00FFD1").opacity(0.35), lineWidth: 1.5))
                    .shadow(color: Color(hex: "00FFD1").opacity(0.2), radius: 10)
                    .padding(.bottom, 36)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else if frozenImage == nil {
                    Button(action: handleCapture) {
                        ZStack {
                            Circle()
                                .strokeBorder(Color.white, lineWidth: 4)
                                .frame(width: 76, height: 76)
                            Circle()
                                .fill(Color.white)
                                .frame(width: 62, height: 62)
                        }
                    }
                    .padding(.bottom, 30)
                    .transition(.opacity)
                }
            }
        }
        .onAppear {
            cameraManager.checkPermissionsAndStart()
            cameraManager.startSession()
        }
        .onDisappear {
            cameraManager.stopSession()
        }
        .onChange(of: cameraManager.capturedImageData) { _, newData in
            if let data = newData {
                // Freeze the frame immediately
                if let uiImage = UIImage(data: data) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        frozenImage = uiImage
                    }
                }
                Task {
                    await aiManager.analyzeImage(data)
                    cameraManager.capturedImageData = nil
                }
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

    private func handleCapture() {
        if hasLifetimePremium || freeScans > 0 {
            if !hasLifetimePremium { freeScans -= 1 }
            
            // Optical shutter flash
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

struct PaywallMockView: View {
    @Environment(\.dismiss) var dismiss
    @State private var selectedPlan: Int = 1 // 0 for Monthly, 1 for Yearly
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Dark gradient background
            LinearGradient(gradient: Gradient(colors: [Color(hex: "1A1A24"), Color.black]), startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 32) {
                    // Header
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
                    
                    // Features List
                    VStack(alignment: .leading, spacing: 18) {
                        FeatureRow(text: "Unlimited AI Scans")
                        FeatureRow(text: "Verified Barcode Database")
                        FeatureRow(text: "Macro Rollover")
                    }
                    .padding(.horizontal, 30)
                    
                    // Decoy Pricing Structure
                    VStack(spacing: 16) {
                        // Monthly Plan
                        Button(action: { selectedPlan = 0 }) {
                            PricingTier(
                                title: "Monthly",
                                price: "$8.99/mo",
                                isSelected: selectedPlan == 0,
                                isBestValue: false
                            )
                        }
                        
                        // Yearly Plan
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
            
            // Frictionless CTA (Sticky)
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
                .foregroundColor(Color(hex: "4CD964")) // Vibrant green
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

// MARK: - Sci-Fi / High-Tech Laser Scanning Overlay
struct LaserScannerView: View {
    @State private var scanOffset: CGFloat = -200
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Sweeping laser line with neon cyan glow
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [.clear, Color(hex: "00FFD1").opacity(0.35)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 60)
                    
                    Rectangle()
                        .fill(Color(hex: "00FFD1"))
                        .frame(height: 2.5)
                        .shadow(color: Color(hex: "00FFD1"), radius: 12, y: 0)
                }
                .frame(width: geo.size.width)
                .position(x: geo.size.width / 2, y: geo.size.height / 2 + scanOffset)
                .onAppear {
                    scanOffset = -geo.size.height * 0.35
                    withAnimation(
                        .easeInOut(duration: 1.5)
                        .repeatForever(autoreverses: true)
                    ) {
                        scanOffset = geo.size.height * 0.35
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
        .transition(.opacity)
    }
}

// MARK: - Viewfinder Corner Brackets
struct ViewfinderCornerBrackets: View {
    var body: some View {
        GeometryReader { geo in
            let length: CGFloat = 22
            let thickness: CGFloat = 2.5
            let color = Color(hex: "00FFD1").opacity(0.8)
            
            ZStack {
                // Top Left
                Path { path in
                    path.move(to: CGPoint(x: 0, y: length))
                    path.addLine(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: length, y: 0))
                }
                .stroke(color, lineWidth: thickness)
                
                // Top Right
                Path { path in
                    path.move(to: CGPoint(x: geo.size.width - length, y: 0))
                    path.addLine(to: CGPoint(x: geo.size.width, y: 0))
                    path.addLine(to: CGPoint(x: geo.size.width, y: length))
                }
                .stroke(color, lineWidth: thickness)
                
                // Bottom Left
                Path { path in
                    path.move(to: CGPoint(x: 0, y: geo.size.height - length))
                    path.addLine(to: CGPoint(x: 0, y: geo.size.height))
                    path.addLine(to: CGPoint(x: length, y: geo.size.height))
                }
                .stroke(color, lineWidth: thickness)
                
                // Bottom Right
                Path { path in
                    path.move(to: CGPoint(x: geo.size.width - length, y: geo.size.height))
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height - length))
                }
                .stroke(color, lineWidth: thickness)
            }
        }
    }
}


