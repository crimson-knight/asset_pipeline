import XCTest
import SwiftUI
#if SWIFT_PACKAGE
@testable import AssetPipelineSwiftKit
#endif

#if os(macOS)
import AppKit

private final class WrappingMeasurementPayload {
    let title = "A captured explanation wraps across several lines in a narrow column."
}

private struct WrappingMeasurementContent: View {
    let payload: WrappingMeasurementPayload
    var body: some View {
        Text(payload.title).fixedSize(horizontal: false, vertical: true)
    }
}

private struct AppearanceSensitiveWrappingContent: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text("Appearance-sensitive text keeps its natural wrapping height.")
            .font(.system(size: colorScheme == .dark ? 26 : 13))
            .fixedSize(horizontal: false, vertical: true)
    }
}

final class WrappingMeasurementLifetimeTests: XCTestCase {
    func testMeasurementUsesTheVisibleHostsAppearance() {
        var measuredHeights: [CGFloat] = []
        for appearanceName in [NSAppearance.Name.aqua, .darkAqua] {
            autoreleasepool {
                let root = AnyView(AppearanceSensitiveWrappingContent())
                let host = APSKWrappingTextHostingView(rootView: root)
                host.appearance = NSAppearance(named: appearanceName)
                let reference = NSHostingController(rootView: root)
                reference.view.appearance = host.effectiveAppearance
                let expected = reference.sizeThatFits(in: CGSize(width: 120, height: CGFloat.greatestFiniteMagnitude))
                host.frame = NSRect(x: 0, y: 0, width: 120, height: 1000)
                host.layoutSubtreeIfNeeded()
                XCTAssertEqual(host.intrinsicContentSize.height, expected.height.rounded(.up), accuracy: 0.5)
                measuredHeights.append(expected.height)
            }
        }
        XCTAssertEqual(measuredHeights.count, 2)
        XCTAssertNotEqual(measuredHeights[0], measuredHeights[1], "The two appearances exercise different font metrics")
    }

    func testChangedRootReleasesTheMeasuredPayloadWhileTheHostLives() {
        var host: APSKWrappingTextHostingView?
        weak var releasedPayload: WrappingMeasurementPayload?
        autoreleasepool {
            let payload = WrappingMeasurementPayload()
            releasedPayload = payload
            let view = APSKWrappingTextHostingView(rootView: AnyView(WrappingMeasurementContent(payload: payload)))
            let ideal = view.intrinsicContentSize
            view.frame = NSRect(x: 0, y: 0, width: 40, height: ideal.height)
            view.layoutSubtreeIfNeeded()
            XCTAssertGreaterThan(view.intrinsicContentSize.height, ideal.height)
            view.rootView = AnyView(EmptyView())
            view.invalidateIntrinsicContentSize()
            view.layoutSubtreeIfNeeded()
            _ = view.intrinsicContentSize
            host = view
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        XCTAssertNotNil(host)
        XCTAssertNil(releasedPayload, "Changing a visible host's root releases the previous measurement content")
        host = nil
    }

    func testWrappingHeightMatchesIndependentMeasurementAcrossWidthsAndAppearances() {
        for appearanceName in [NSAppearance.Name.aqua, .darkAqua] {
            for width in [CGFloat(40), 120, 360] {
                autoreleasepool {
                    let root = AnyView(Text("Café → useful text wraps naturally.\nA second paragraph keeps its height.")
                        .font(.system(size: 13)).fixedSize(horizontal: false, vertical: true))
                    let host = APSKWrappingTextHostingView(rootView: root)
                    host.appearance = NSAppearance(named: appearanceName)
                    let ideal = host.intrinsicContentSize
                    let reference = NSHostingController(rootView: root)
                    reference.view.appearance = host.appearance
                    let expected = reference.sizeThatFits(in: CGSize(width: width, height: CGFloat.greatestFiniteMagnitude))
                    host.frame = NSRect(x: 0, y: 0, width: width, height: ideal.height)
                    host.layoutSubtreeIfNeeded()
                    XCTAssertEqual(host.intrinsicContentSize.height, expected.height.rounded(.up), accuracy: 0.5)
                    XCTAssertEqual(host.intrinsicContentSize.width, ideal.width, accuracy: 0.5)
                }
            }
        }
    }

    static let allTests = [
        ("testMeasurementUsesTheVisibleHostsAppearance", testMeasurementUsesTheVisibleHostsAppearance),
        ("testChangedRootReleasesTheMeasuredPayloadWhileTheHostLives", testChangedRootReleasesTheMeasuredPayloadWhileTheHostLives),
        ("testWrappingHeightMatchesIndependentMeasurementAcrossWidthsAndAppearances", testWrappingHeightMatchesIndependentMeasurementAcrossWidthsAndAppearances),
    ]
}
#endif
