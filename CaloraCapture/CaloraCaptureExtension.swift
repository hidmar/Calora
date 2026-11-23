import SwiftUI
import ExtensionKit
import LockedCameraCapture

@available(iOS 18.0, *)
@main
struct CaloraCaptureExtension: LockedCameraCaptureExtension {
    var body: some LockedCameraCaptureExtensionScene {
        LockedCameraCaptureUIScene { session in
            CaloraLockedCaptureView(session: session)
        }
    }
}

@available(iOS 18.0, *)
struct CaloraLockedCaptureView: View {
    let session: LockedCameraCaptureSession

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                ZStack {
                    Circle()
                        .fill(Color(red: 0, green: 1.0, blue: 0.82).opacity(0.15))
                        .frame(width: 140, height: 140)
                    
                    Circle()
                        .stroke(Color(red: 0, green: 1.0, blue: 0.82), lineWidth: 2)
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 56, weight: .semibold))
                        .foregroundColor(Color(red: 0, green: 1.0, blue: 0.82))
                }
                
                VStack(spacing: 8) {
                    Text("Calora AI Camera")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text("Tap to unlock and scan food")
                        .font(.system(size: 15))
                        .foregroundColor(Color.white.opacity(0.6))
                }
                
                Spacer()
                
                Button(action: {
                    launchApp()
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                        Text("Open Scanner")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .cornerRadius(30)
                    .padding(.horizontal, 40)
                }
                .padding(.bottom, 40)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            launchApp()
        }
        .onAppear {
            launchApp()
        }
    }

    private func launchApp() {
        let activity = NSUserActivity(activityType: NSUserActivityTypeLockedCameraCapture)
        activity.userInfo = ["action": "scan"]
        Task {
            do {
                try await session.openApplication(for: activity)
            } catch {
                print("Failed to open app from locked capture: \(error)")
            }
        }
    }
}
