import WidgetKit
import SwiftUI

@main
struct CaloraWidgetsBundle: WidgetBundle {
    var body: some Widget {
        CaloraHomeWidget()
        if #available(iOS 18.0, *) {
            ScanMealControlWidget()
            VoiceLogControlWidget()
            ScanBarcodeControlWidget()
        }
    }
}
