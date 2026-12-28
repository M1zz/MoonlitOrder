import Foundation

// 스토어 스크린샷에 쓰는 그림. 아이폰 앱과 Apple TV 앱이 같은 그림을 보인다.

extension SketchStroke {
    /// 스크린샷용 자동차 그림 (정규화 좌표)
    static var sampleCar: [SketchStroke] {
        func line(_ pts: [(Double, Double)]) -> SketchStroke {
            SketchStroke(points: pts.map { SketchPoint(x: $0.0, y: $0.1) }, colorIndex: 0, width: 10)
        }
        func circle(_ cx: Double, _ cy: Double, _ r: Double) -> SketchStroke {
            line((0...32).map { i in
                let a = 2 * Double.pi * Double(i) / 32
                return (cx + r * cos(a), cy + r * sin(a))
            })
        }
        let body = line([(0.14, 0.62), (0.14, 0.48), (0.28, 0.45), (0.37, 0.31), (0.66, 0.31),
                         (0.76, 0.45), (0.86, 0.48), (0.86, 0.62), (0.14, 0.62)])
        let windowL = line([(0.33, 0.45), (0.40, 0.35), (0.49, 0.35), (0.49, 0.45)])
        let windowR = line([(0.55, 0.35), (0.64, 0.35), (0.71, 0.45)])
        let pillar = line([(0.55, 0.35), (0.55, 0.45)])
        return [body, windowL, windowR, pillar, circle(0.31, 0.63, 0.075), circle(0.69, 0.63, 0.075)]
    }
}
