import Foundation
import AVFoundation
import ImageIO
import SwiftUI
import UIKit

@Observable
class CameraManager: NSObject {
    let session = AVCaptureSession()
    var isConfigured = false
    var isProcessing = false
    var isCameraAvailable = true
    var capturedImageData: Data?
    var capturedPreviewImage: UIImage?
    var isUltraWide = false
    var hasUltraWide = false
    var isTorchOn = false
    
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
            self.setTorch(on: false)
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
            
            // Default to standard wide angle (1x) for optimal sensor sharpness & autofocus,
            // with fallback to ultra-wide (0.5x) or default video device.
            let ultraWideAvailable = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) != nil
            let device: AVCaptureDevice?
            if let backCam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
                device = backCam
            } else if let ultraWideCam = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
                device = ultraWideCam
            } else {
                device = AVCaptureDevice.default(for: .video)
            }
            
            guard let captureDevice = device else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    self.isCameraAvailable = false
                    self.hasUltraWide = ultraWideAvailable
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
                    self.photoOutput.maxPhotoQualityPrioritization = .speed
                    if #available(iOS 16.0, *) {
                        let supported = captureDevice.activeFormat.supportedMaxPhotoDimensions
                        if let bestDim = supported
                            .filter({ max($0.width, $0.height) >= 1280 })
                            .min(by: { max($0.width, $0.height) < max($1.width, $1.height) }) ?? supported.first {
                            self.photoOutput.maxPhotoDimensions = bestDim
                        }
                    } else {
                        self.photoOutput.isHighResolutionCaptureEnabled = false
                    }
                }
                
                self.isConfigured = true
                self.session.commitConfiguration()
                self.session.startRunning()
                DispatchQueue.main.async {
                    self.hasUltraWide = ultraWideAvailable
                    self.isUltraWide = (captureDevice.deviceType == .builtInUltraWideCamera)
                }
            } catch {
                print("Failed to configure camera: \(error.localizedDescription)")
                self.session.commitConfiguration()
            }
        }
    }
    
    func toggleLens() {
        let targetUltraWide = !isUltraWide
        sessionQueue.async {
            let targetType: AVCaptureDevice.DeviceType = targetUltraWide ? .builtInUltraWideCamera : .builtInWideAngleCamera
            guard let newDevice = AVCaptureDevice.default(targetType, for: .video, position: .back) else { return }
            
            self.session.beginConfiguration()
            for input in self.session.inputs {
                self.session.removeInput(input)
            }
            do {
                let newInput = try AVCaptureDeviceInput(device: newDevice)
                if self.session.canAddInput(newInput) {
                    self.session.addInput(newInput)
                    self.currentDevice = newDevice
                    if #available(iOS 16.0, *) {
                        let supported = newDevice.activeFormat.supportedMaxPhotoDimensions
                        if let bestDim = supported
                            .filter({ max($0.width, $0.height) >= 1280 })
                            .min(by: { max($0.width, $0.height) < max($1.width, $1.height) }) ?? supported.first {
                            self.photoOutput.maxPhotoDimensions = bestDim
                        }
                    }
                }
            } catch {
                print("Failed to switch lens: \(error.localizedDescription)")
            }
            self.setTorch(on: false)
            self.session.commitConfiguration()
            
            DispatchQueue.main.async {
                self.isUltraWide = (newDevice.deviceType == .builtInUltraWideCamera)
            }
        }
    }

    func toggleTorch() {
        let targetState = !isTorchOn
        sessionQueue.async {
            self.setTorch(on: targetState)
        }
    }

    private func setTorch(on: Bool) {
        guard let device = currentDevice, device.hasTorch else {
            DispatchQueue.main.async { self.isTorchOn = false }
            return
        }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
            let actualState = (device.torchMode == .on)
            DispatchQueue.main.async {
                self.isTorchOn = actualState
            }
        } catch {
            print("Failed to toggle torch: \(error.localizedDescription)")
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
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                if let mockImage = UIImage(systemName: "fork.knife.circle.fill"),
                   let data = mockImage.jpegData(compressionQuality: 0.55) {
                    self.capturedPreviewImage = mockImage
                    self.capturedImageData = data
                } else {
                    self.capturedPreviewImage = nil
                    self.capturedImageData = Data()
                }
                self.isProcessing = false
            }
            return
        }
        
        sessionQueue.async {
            let settings = AVCapturePhotoSettings()
            settings.photoQualityPrioritization = .speed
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
        
        guard let rawData = photo.fileDataRepresentation() else { return }
        
        // Single-pass ImageIO downsampling directly to 640px JPEG @ 0.55 quality (~35-55KB)
        // for both the frozen UIImage preview and fast AI upload without triple decoding.
        if let downsampled = Self.downsampleForAI(data: rawData, maxPixelSize: 640, quality: 0.55) {
            DispatchQueue.main.async {
                self.capturedPreviewImage = downsampled.image
                self.capturedImageData = downsampled.data
            }
        } else {
            DispatchQueue.main.async {
                self.capturedPreviewImage = UIImage(data: rawData)
                self.capturedImageData = rawData
            }
        }
    }
    
    static func downsampleForAI(data: Data, maxPixelSize: Int = 640, quality: CGFloat = 0.55) -> (image: UIImage, data: Data)? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            return nil
        }
        let uiImage = UIImage(cgImage: cgImage)
        guard let jpegData = uiImage.jpegData(compressionQuality: quality) else {
            return nil
        }
        return (uiImage, jpegData)
    }
}

