import SwiftUI
import UIKit

// MARK: - Circular Crop View

struct CircularCropView: View {
    let image: UIImage
    let onCrop: (UIImage) -> Void
    let onCancel: () -> Void

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        let cropSize = UIScreen.main.bounds.width // circle fills edge-to-edge

        VStack(spacing: 0) {
            
            // ── Top spacing ───────────────────────────────────────────────
            Text("Crop Photo")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
                .padding(.top, 24)

            Spacer()

            // ── Crop area ─────────────────────────────────────────────
            ZStack {
                // The photo, pannable and zoomable
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .scaleEffect(max(1.0, scale))
                    .offset(offset)
                    .frame(width: cropSize, height: cropSize)
                    .clipped()
                    .gesture(
                        SimultaneousGesture(
                            MagnificationGesture()
                                .onChanged { v in scale = max(1.0, lastScale * v) }
                                .onEnded   { _ in lastScale = scale },
                            DragGesture()
                                .onChanged { v in
                                    offset = CGSize(
                                        width:  lastOffset.width  + v.translation.width,
                                        height: lastOffset.height + v.translation.height
                                    )
                                }
                                .onEnded { _ in lastOffset = offset }
                        )
                    )

                // Dark corners outside the circle
                CropOverlayShape(cropDiameter: cropSize)
                    .fill(Color.black.opacity(0.55))
                    .allowsHitTesting(false)

                // Circle border
                Circle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: cropSize, height: cropSize)
                    .allowsHitTesting(false)
            }
            .frame(width: cropSize, height: cropSize)

            Spacer()

            // ── Hint ──────────────────────────────────────────────────
            Text("Pinch to zoom  ·  Drag to reposition")
                .font(.caption)
                .foregroundColor(Color.white.opacity(0.4))
                .padding(.bottom, 20)
                
            // ── Bottom bar ───────────────────────────────────────────────
            HStack {
                Button(action: onCancel) {
                    Text("Cancel")
                        .font(.system(size: 17))
                        .foregroundColor(.white)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 24)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(30)
                }
                Spacer()
                Button(action: { cropAndReturn(cropSize: cropSize) }) {
                    Text("Done")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.black)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 32)
                        .background(Color.white)
                        .cornerRadius(30)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func cropAndReturn(cropSize: CGFloat) {
        let targetDimension: CGFloat = 400
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: targetDimension, height: targetDimension), format: format)
        let factor = targetDimension / cropSize

        let cropped = renderer.image { _ in
            let aspectScale = max(cropSize / image.size.width, cropSize / image.size.height) * max(1.0, scale) * factor
            let drawWidth  = image.size.width  * aspectScale
            let drawHeight = image.size.height * aspectScale

            let drawX = (targetDimension - drawWidth)  / 2 + offset.width * factor
            let drawY = (targetDimension - drawHeight) / 2 + offset.height * factor

            image.draw(in: CGRect(x: drawX, y: drawY, width: drawWidth, height: drawHeight))
        }
        onCrop(cropped)
    }
}

// Shape that punches a circular hole in a solid rect
struct CropOverlayShape: Shape {
    let cropDiameter: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.addEllipse(in: CGRect(
            x: rect.midX - cropDiameter / 2,
            y: rect.midY - cropDiameter / 2,
            width: cropDiameter,
            height: cropDiameter
        ))
        return path
    }
}
