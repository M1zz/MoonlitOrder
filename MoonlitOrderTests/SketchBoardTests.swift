import SwiftUI
import XCTest
@testable import MoonlitOrder

/// 달빛 화실의 그림은 어느 기기에서 봐도 같은 모양이어야 한다.
@MainActor
final class SketchBoardTests: XCTestCase {
    /// 아이폰 · 키보드가 올라온 아이폰 · 아이패드 세로와 가로에 그림판이 받는 자리.
    private let places = [CGSize(width: 370, height: 430), CGSize(width: 370, height: 220),
                          CGSize(width: 1000, height: 980), CGSize(width: 1340, height: 600)]

    func testSameDrawingKeepsItsShapeOnEveryScreen() throws {
        // 가로 0.4 · 세로 0.4 인 네모와 굵은 점 하나.
        let square = [(0.2, 0.2), (0.6, 0.2), (0.6, 0.6), (0.2, 0.6), (0.2, 0.2)].map { SketchPoint(x: $0.0, y: $0.1) }
        let shapes = try places.map { try ink(of: [SketchStroke(points: square, colorIndex: 0, width: 18)], in: $0) }
        for (shape, place) in zip(shapes, places) {
            XCTAssertEqual(shape.width / shape.height, shapes[0].width / shapes[0].height, accuracy: 0.03, "\(place)")
        }
    }

    func testBrushGrowsWithTheBoard() throws {
        let dot = [SketchStroke(points: [SketchPoint(x: 0.5, y: 0.5)], colorIndex: 0, width: 18)]
        for place in places {
            let board = min(place.width, place.height * SketchRules.boardRatio)
            let size = try ink(of: dot, in: place)
            XCTAssertEqual(size.width / board, 18 / SketchRules.boardReferenceWidth, accuracy: 0.012, "\(place)")
            XCTAssertEqual(size.width, size.height, accuracy: 2, "\(place)")
        }
    }

    /// 그림판을 그 자리에 그려, 검은 선이 차지한 크기(pt)를 잰다.
    private func ink(of strokes: [SketchStroke], in place: CGSize) throws -> CGSize {
        let renderer = ImageRenderer(content: ZStack { Color.white; SketchCanvasView(strokes: strokes) }
            .frame(width: place.width, height: place.height))
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.cgImage)
        let (width, height) = (image.width, image.height)
        var gray = [UInt8](repeating: 255, count: width * height)
        let context = try XCTUnwrap(CGContext(data: &gray, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let dark = gray.indices.filter { gray[$0] < 128 }
        let xs = dark.map { $0 % width }, ys = dark.map { $0 / width }
        return CGSize(width: try XCTUnwrap(xs.max()) - XCTUnwrap(xs.min()) + 1, height: try XCTUnwrap(ys.max()) - XCTUnwrap(ys.min()) + 1)
    }
}
