#if os(iOS)
import XCTest
import SwiftUI
@testable import Populus

final class IOSRenderingTests: XCTestCase {
    @MainActor
    func testShareCardProducesPNGAtExportSize() {
        let map = UIGraphicsImageRenderer(size: ShareCard.size).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(origin: .zero, size: ShareCard.size))
        }
        let renderer = ImageRenderer(content: ShareCard(map: map, target: 1_000_000, total: 900_000, region: .world))
        renderer.scale = 2
        let image = renderer.uiImage
        XCTAssertEqual(image?.cgImage?.width, 1200)
        XCTAssertEqual(image?.cgImage?.height, 800)
        XCTAssertNotNil(image?.pngData())
    }
}
#endif
