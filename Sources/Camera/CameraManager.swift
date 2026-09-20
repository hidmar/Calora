import Foundation
import AVFoundation
import SwiftUI

@Observable
class CameraManager: NSObject {
    let session = AVCaptureSession()
    var isConfigured = false
    var isProcessing = false
    
    private let videoOutput = AVCaptureVideoDataOutput()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.calora.cameraQueue")
    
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
            print("Camera access denied.")
        }
    }
    
    private func setupSession() {
        sessionQueue.async {
            guard !self.isConfigured else {
                self.session.startRunning()
                return
            }
            
            self.session.beginConfiguration()
            
            // Try to find LiDAR / depth camera first, fallback to wide angle
            let device: AVCaptureDevice?
            if let lidarCam = AVCaptureDevice.default(.builtInLiDARDepthCamera, for: .video, position: .back) {
                device = lidarCam
            } else if let dualWide = AVCaptureDevice.default(.builtInDualWideCamera, for: .video, position: .back) {
                device = dualWide
            } else {
                device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            }
            
            guard let captureDevice = device else {
                self.session.commitConfiguration()
                return
            }
            
            do {
                let input = try AVCaptureDeviceInput(device: captureDevice)
                if self.session.canAddInput(input) {
                    self.session.addInput(input)
                }
                
                if self.session.canAddOutput(self.photoOutput) {
                    self.session.addOutput(self.photoOutput)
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
    
    func capturePhoto() {
        DispatchQueue.main.async {
            self.isProcessing = true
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
        
        guard let data = photo.fileDataRepresentation() else { return }
        
        // Save to temporary directory
        let tempUrl = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
        do {
            try data.write(to: tempUrl)
            print("Successfully saved image temporarily to: \(tempUrl.path)")
        } catch {
            print("Failed to save image: \(error.localizedDescription)")
        }
    }
}
