import Foundation
import AVFoundation
import SwiftUI
import UIKit

@Observable
class CameraManager: NSObject {
    let session = AVCaptureSession()
    var isConfigured = false
    var isProcessing = false
    var isCameraAvailable = true
    var capturedImageData: Data?
    
    private var currentDevice: AVCaptureDevice?
    private let videoOutput = AVCaptureVideoDataOutput()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.calora.cameraQueue")
    private let hapticFeedback = UIImpactFeedbackGenerator(style: .rigid)
    
    override init() {
        super.init()
        hapticFeedback.prepare()
    }
    
    func checkPermissionsAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    self?.setupSession()
                }
            }
        default:
            DispatchQueue.main.async {
                self.isCameraAvailable = false
            }
        }
    }
    
    func startSession() {
        sessionQueue.async {
            guard self.isConfigured, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }
    
    func stopSession() {
        sessionQueue.async {
            guard self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }
    
    private func setupSession() {
        sessionQueue.async {
            guard !self.isConfigured else {
                if !self.session.isRunning {
                    self.session.startRunning()
                }
                return
            }
            
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo
            
            // Use Ultra Wide Angle camera (0.5x) directly for food scanning,
            // with fallback to standard wide angle (1x) if unavailable on device.
            let device: AVCaptureDevice?
            if let ultraWideCam = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
                device = ultraWideCam
            } else if let backCam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
                device = backCam
            } else {
                device = AVCaptureDevice.default(for: .video)
            }
            
            guard let captureDevice = device else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    self.isCameraAvailable = false
                }
                return
            }
            
            self.currentDevice = captureDevice
            
            do {
                let input = try AVCaptureDeviceInput(device: captureDevice)
                if self.session.canAddInput(input) {
                    self.session.addInput(input)
                }
                
                if self.session.canAddOutput(self.photoOutput) {
                    self.session.addOutput(self.photoOutput)
                    if #available(iOS 16.0, *) {
                        if let maxDim = captureDevice.activeFormat.supportedMaxPhotoDimensions.last {
                            self.photoOutput.maxPhotoDimensions = maxDim
                        }
                    } else {
                        self.photoOutput.isHighResolutionCaptureEnabled = true
                    }
                }
                
                self.isConfigured = true
                self.session.commitConfiguration()
                self.session.startRunning()
            } catch {
                print("Failed to configure camera: \(error.localizedDescription)")
                self.session.commitConfiguration()
            }
        }
    }
    
    func focus(at point: CGPoint) {
        sessionQueue.async {
            guard let device = self.currentDevice else { return }
            do {
                try device.lockForConfiguration()
                if device.isFocusPointOfInterestSupported && device.isFocusModeSupported(.autoFocus) {
                    device.focusPointOfInterest = point
                    device.focusMode = .autoFocus
                }
                if device.isExposurePointOfInterestSupported && device.isExposureModeSupported(.continuousAutoExposure) {
                    device.exposurePointOfInterest = point
                    device.exposureMode = .continuousAutoExposure
                }
                device.unlockForConfiguration()
            } catch {
                print("Failed to set focus/exposure: \(error.localizedDescription)")
            }
        }
    }
    
    func capturePhoto() {
        DispatchQueue.main.async {
            self.hapticFeedback.impactOccurred()
            self.isProcessing = true
        }
        
        if !isCameraAvailable {
            // Mock capture for Simulator
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                if let mockImage = UIImage(systemName: "fork.knife.circle.fill"),
                   let data = mockImage.jpegData(compressionQuality: 0.7) {
                    self.capturedImageData = data
                } else {
                    self.capturedImageData = Data()
                }
                self.isProcessing = false
            }
            return
        }
        
        sessionQueue.async {
            let settings = AVCapturePhotoSettings()
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension CameraManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        defer {
            DispatchQueue.main.async {
                self.isProcessing = false
            }
        }
        
        if let error = error {
            print("Error capturing photo: \(error.localizedDescription)")
            return
        }
        
        guard let data = photo.fileDataRepresentation(),
              let originalImage = UIImage(data: data) else { return }
        
        // High performance downsampling: Cap max dimension to 1024px & 0.7 compression.
        // Shrinks 15MB-40MB raw captures down to ~150-250KB for rapid, low-latency AI transmission.
        let optimizedData = originalImage.resizedForAI(maxDimension: 1024) ?? data
        
        DispatchQueue.main.async {
            self.capturedImageData = optimizedData
        }
    }
}

// MARK: - UIImage AI Optimization Extension
extension UIImage {
    func resizedForAI(maxDimension: CGFloat = 1024) -> Data? {
        let currentSize = self.size
        let maxSide = max(currentSize.width, currentSize.height)
        
        let targetSize: CGSize
        if maxSide > maxDimension {
            let scale = maxDimension / maxSide
            targetSize = CGSize(width: currentSize.width * scale, height: currentSize.height * scale)
        } else {
            targetSize = currentSize
        }
        
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        
        return resized.jpegData(compressionQuality: 0.7)
    }
}

