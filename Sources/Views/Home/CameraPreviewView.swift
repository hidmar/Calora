import SwiftUI
import AVFoundation

class VideoPreviewView: UIView {
    var onFocusTapped: ((CGPoint) -> Void)?
    
    private let focusBox: UIView = {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 70, height: 70))
        box.layer.borderColor = UIColor(red: 0.96, green: 0.78, blue: 0.26, alpha: 0.95).cgColor
        box.layer.borderWidth = 1.5
        box.layer.cornerRadius = 8
        box.alpha = 0
        box.isUserInteractionEnabled = false
        return box
    }()

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        guard let layer = layer as? AVCaptureVideoPreviewLayer else {
            fatalError("Expected `AVCaptureVideoPreviewLayer` type for layer.")
        }
        return layer
    }
    
    var session: AVCaptureSession? {
        get { videoPreviewLayer.session }
        set { videoPreviewLayer.session = newValue }
    }
    
    override class var layerClass: AnyClass {
        return AVCaptureVideoPreviewLayer.self
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        videoPreviewLayer.videoGravity = .resizeAspectFill
        addSubview(focusBox)
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        addGestureRecognizer(tap)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        
        // Visual focus box animation
        focusBox.center = point
        focusBox.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
        focusBox.alpha = 1.0
        
        UIView.animate(withDuration: 0.25, animations: {
            self.focusBox.transform = .identity
        }) { _ in
            UIView.animate(withDuration: 0.3, delay: 0.8, options: .curveEaseOut, animations: {
                self.focusBox.alpha = 0
            })
        }
        
        // Convert screen coordinates to normalized camera coordinates (0.0 to 1.0)
        let devicePoint = videoPreviewLayer.captureDevicePointConverted(fromLayerPoint: point)
        onFocusTapped?(devicePoint)
    }
}

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    var onFocus: ((CGPoint) -> Void)? = nil
    
    func makeUIView(context: Context) -> VideoPreviewView {
        let view = VideoPreviewView()
        view.session = session
        view.onFocusTapped = onFocus
        return view
    }
    
    func updateUIView(_ uiView: VideoPreviewView, context: Context) {
        uiView.session = session
        uiView.onFocusTapped = onFocus
    }
}

