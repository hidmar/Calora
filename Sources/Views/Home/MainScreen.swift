import SwiftUI

struct MainScreen: View {
    @State private var cameraManager = CameraManager()
    @AppStorage("freeScansRemaining") private var freeScansRemaining: Int = 3
    @State private var showPaywall = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // Camera Viewfinder
            CameraPreviewView(session: cameraManager.session)
                .ignoresSafeArea()
            
            // Overlays
            VStack {
                HStack {
                    Spacer()
                    Text("\(freeScansRemaining) Scans Left")
                        .font(.subheadline)
                        .bold()
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial)
                        .cornerRadius(20)
                        .padding()
                }
                
                Spacer()
                
                // Capture Button
                Button(action: handleCapture) {
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 4)
                        .background(Circle().fill(Color.white.opacity(0.8)))
                        .frame(width: 70, height: 70)
                        .padding(.bottom, 30)
                }
                .disabled(cameraManager.isProcessing)
            }
            
            // Processing Overlay
            if cameraManager.isProcessing {
                ZStack {
                    Color.black.opacity(0.6).ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.5)
                        Text("Processing...")
                            .foregroundColor(.white)
                            .font(.headline)
                    }
                }
            }
        }
        .onAppear {
            cameraManager.checkPermissionsAndStart()
        }
        .sheet(isPresented: $showPaywall) {
            PaywallMockView()
        }
    }
    
    private func handleCapture() {
        if freeScansRemaining > 0 {
            freeScansRemaining -= 1
            cameraManager.capturePhoto()
        } else {
            // Trigger Paywall
            showPaywall = true
            SuperwallManager.shared.presentPaywall { _ in
                showPaywall = false
            }
        }
    }
}

struct PaywallMockView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 30) {
                Text("Unlock Calora Premium")
                    .font(.largeTitle)
                    .bold()
                    .foregroundColor(.white)
                
                Text("You've run out of free scans. Upgrade to continue tracking your meals instantly with AI.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.gray)
                    .padding(.horizontal)
                
                VStack(spacing: 15) {
                    PricingButton(title: "10 Scans", price: "$9.99")
                    PricingButton(title: "Monthly", price: "$8.97/mo")
                    PricingButton(title: "Yearly", price: "$49.97/yr")
                }
                .padding(.top, 20)
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Text("Dismiss")
                        .foregroundColor(.gray)
                }
            }
            .padding()
        }
    }
}

struct PricingButton: View {
    let title: String
    let price: String
    
    var body: some View {
        Button(action: {}) {
            HStack {
                Text(title)
                    .bold()
                Spacer()
                Text(price)
            }
            .padding()
            .foregroundColor(.black)
            .background(Color.white)
            .cornerRadius(10)
        }
        .padding(.horizontal)
    }
}
