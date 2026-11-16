import SwiftUI

/// A beautiful shareable card rendered via Canvas that shows the meal's
/// key stats and a Calora watermark. Use `ShareCardRenderer.render(log:)`
/// to get a UIImage ready for `ShareLink` or `UIActivityViewController`.
struct ShareCardRenderer {

    static func render(log: FoodLog, targetSize: CGSize = CGSize(width: 1080, height: 1080)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { ctx in
            drawCard(in: ctx.cgContext, size: targetSize, log: log)
        }
    }

    // swiftlint:disable function_body_length
    private static func drawCard(in ctx: CGContext, size: CGSize, log: FoodLog) {
        let w = size.width
        let h = size.height

        // Background gradient
        let colors = [
            UIColor(hex: "0D0D0F").cgColor,
            UIColor(hex: "1A1A2E").cgColor
        ]
        let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors as CFArray,
            locations: [0, 1]
        )!
        ctx.drawLinearGradient(gradient,
                               start: CGPoint(x: 0, y: 0),
                               end: CGPoint(x: 0, y: h),
                               options: [])

        // Subtle top highlight arc
        ctx.saveGState()
        ctx.setAlpha(0.06)
        let arcPath = UIBezierPath(ovalIn: CGRect(x: w * 0.1, y: -h * 0.4, width: w * 0.8, height: h * 0.7))
        UIColor.white.setFill()
        arcPath.fill()
        ctx.restoreGState()

        // Calorie number
        let calStr = NSAttributedString(
            string: "\(log.calories)",
            attributes: [
                .font: UIFont.systemFont(ofSize: w * 0.20, weight: .black),
                .foregroundColor: UIColor.white
            ]
        )
        let calSize = calStr.size()
        calStr.draw(at: CGPoint(x: (w - calSize.width) / 2, y: h * 0.20))

        // "kcal" label
        let kcalStr = NSAttributedString(
            string: "kcal",
            attributes: [
                .font: UIFont.systemFont(ofSize: w * 0.05, weight: .semibold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.4)
            ]
        )
        let kcalSize = kcalStr.size()
        kcalStr.draw(at: CGPoint(x: (w - kcalSize.width) / 2, y: h * 0.20 + calSize.height + 4))

        // Meal name & weight
        let nameStr = NSAttributedString(
            string: "\(log.name)  ·  \(log.totalWeight)g",
            attributes: [
                .font: UIFont.systemFont(ofSize: w * 0.052, weight: .bold),
                .foregroundColor: UIColor.white
            ]
        )
        let nameSize = nameStr.size()
        nameStr.draw(at: CGPoint(x: (w - nameSize.width) / 2, y: h * 0.50))

        // Macro row: P / C / F
        let macros: [(label: String, value: String, hex: String)] = [
            ("Protein", "\(log.protein)g", "FF7A7A"),
            ("Carbs",   "\(log.carbs)g",   "F5C842"),
            ("Fat",     "\(log.fat)g",      "5EB8FF")
        ]

        let boxW = w * 0.26
        let boxH = h * 0.10
        let boxY = h * 0.60
        let spacing = (w - boxW * 3) / 4
        for (i, macro) in macros.enumerated() {
            let boxX = spacing + (boxW + spacing) * CGFloat(i)
            let rect = CGRect(x: boxX, y: boxY, width: boxW, height: boxH)

            // Card background
            let cardPath = UIBezierPath(roundedRect: rect, cornerRadius: 16)
            UIColor.white.withAlphaComponent(0.06).setFill()
            cardPath.fill()

            // Color accent top border
            let borderRect = CGRect(x: boxX, y: boxY, width: boxW, height: 3)
            UIColor(hex: macro.hex).setFill()
            UIBezierPath(roundedRect: borderRect, cornerRadius: 1.5).fill()

            // Value
            let valStr = NSAttributedString(
                string: macro.value,
                attributes: [
                    .font: UIFont.systemFont(ofSize: w * 0.045, weight: .bold),
                    .foregroundColor: UIColor(hex: macro.hex)
                ]
            )
            let valSize = valStr.size()
            valStr.draw(at: CGPoint(x: boxX + (boxW - valSize.width) / 2,
                                    y: boxY + boxH * 0.18))

            // Label
            let lblStr = NSAttributedString(
                string: macro.label,
                attributes: [
                    .font: UIFont.systemFont(ofSize: w * 0.03, weight: .regular),
                    .foregroundColor: UIColor.white.withAlphaComponent(0.4)
                ]
            )
            let lblSize = lblStr.size()
            lblStr.draw(at: CGPoint(x: boxX + (boxW - lblSize.width) / 2,
                                    y: boxY + boxH * 0.60))
        }

        // Health score badge
        if let score = log.healthScore {
            let scoreLabel = "Health Score: \(score)/10"
            let scoreColor: UIColor = score >= 8 ? UIColor(hex: "4CD964") :
                                      score >= 5 ? UIColor(hex: "F5C842") :
                                                   UIColor(hex: "FF7A7A")
            let scoreStr = NSAttributedString(
                string: scoreLabel,
                attributes: [
                    .font: UIFont.systemFont(ofSize: w * 0.035, weight: .semibold),
                    .foregroundColor: scoreColor
                ]
            )
            let scoreSize = scoreStr.size()
            scoreStr.draw(at: CGPoint(x: (w - scoreSize.width) / 2, y: h * 0.77))
        }

        // Calora watermark
        let watermark = NSAttributedString(
            string: "Tracked with Calora ✦",
            attributes: [
                .font: UIFont.systemFont(ofSize: w * 0.028, weight: .medium),
                .foregroundColor: UIColor.white.withAlphaComponent(0.25)
            ]
        )
        let wmSize = watermark.size()
        watermark.draw(at: CGPoint(x: (w - wmSize.width) / 2, y: h * 0.90))
    }
}

// MARK: - UIColor hex extension (private to this file)
private extension UIColor {
    convenience init(hex: String) {
        var hex = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.count == 6, let val = UInt64(hex, radix: 16) else {
            self.init(white: 0.5, alpha: 1)
            return
        }
        self.init(
            red:   CGFloat((val >> 16) & 0xFF) / 255,
            green: CGFloat((val >> 8)  & 0xFF) / 255,
            blue:  CGFloat(val         & 0xFF) / 255,
            alpha: 1
        )
    }
}
