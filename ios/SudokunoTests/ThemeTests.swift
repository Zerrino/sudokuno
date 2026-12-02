import SwiftUI
import UIKit
import XCTest
@testable import Sudokuno

final class ThemeTests: XCTestCase {
    @MainActor
    func testAdaptiveColorResolvesOffMainActor() async {
        let color = Color(light: 0xF3F2FA, dark: 0x0F0F17)

        let resolved = await Task.detached {
            let dynamic = UIColor(color)
            return [UIUserInterfaceStyle.light, .dark].map { style in
                dynamic.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
            }
        }.value

        XCTAssertEqual(resolved, [UIColor(hex: 0xF3F2FA), UIColor(hex: 0x0F0F17)])
    }
}
