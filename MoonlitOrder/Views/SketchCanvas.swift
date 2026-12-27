import SwiftUI

// 달빛 화실의 그림판. 아이폰 · 외부 화면 · Apple TV 앱이 함께 쓴다.

// MARK: - 색/스타일 헬퍼 (UI 전용)

enum SketchStyle {
    static func color(_ i: Int) -> Color {
        guard SketchRules.palette.indices.contains(i) else { return .black }
        let c = SketchRules.palette[i]
        return Color(red: c.r, green: c.g, blue: c.b)
    }
    /// VoiceOver 가 읽는 팔레트 이름 (SketchRules.palette 순서와 같다)
    static func colorName(_ i: Int) -> String {
        let names = [String(localized: "검정"), String(localized: "빨강"), String(localized: "주황"), String(localized: "노랑"), String(localized: "초록"), String(localized: "파랑"), String(localized: "보라"), String(localized: "갈색")]
        if i == SketchRules.eraserIndex { return String(localized: "지우개") }
        return names.indices.contains(i) ? names[i] : String(localized: "색 \(i + 1)", locale: .app)
    }

    /// VoiceOver 가 읽는 붓 굵기 이름 (SketchRules.brushWidths 순서와 같다)
    static func brushName(_ width: Double) -> String {
        switch SketchRules.brushWidths.firstIndex(of: width) {
        case 0:  return String(localized: "가는 붓")
        case 1:  return String(localized: "중간 붓")
        default: return String(localized: "굵은 붓")
        }
    }

    static var boardColor: Color {
        let c = SketchRules.boardColor
        return Color(red: c.r, green: c.g, blue: c.b)
    }
}

// MARK: - 캔버스

struct SketchCanvasView: View {
    let strokes: [SketchStroke]
    var live: [SketchPoint] = []
    var liveColorIndex: Int = 0
    var liveWidth: Double = 9
    var isDrawer: Bool = false
    var onChanged: ((SketchPoint) -> Void)? = nil
    var onEnded: (() -> Void)? = nil

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            Canvas { ctx, canvasSize in
                for stroke in strokes { drawStroke(stroke, in: ctx, size: canvasSize) }
                if !live.isEmpty {
                    drawStroke(SketchStroke(points: live,
                                            colorIndex: liveColorIndex,
                                            width: liveWidth),
                               in: ctx, size: canvasSize)
                }
            }
            .background(SketchStyle.boardColor)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .contentShape(Rectangle())
            #if !os(tvOS)
            .gesture(isDrawer ? drag(size: size) : nil)
            #endif
        }
        .aspectRatio(SketchRules.boardRatio, contentMode: .fit)
        // 그림은 글이 아니다 — 아랍어에서도 뒤집지 않는다. 기기마다 글 방향이 달라도 같은 그림이 같은 자리에 그려진다
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel("그림판")
        .accessibilityAddTraits(.isImage)
    }

    #if !os(tvOS)
    private func drag(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                let nx = min(max(v.location.x, 0), size.width) / max(size.width, 1)
                let ny = min(max(v.location.y, 0), size.height) / max(size.height, 1)
                onChanged?(SketchPoint(x: Double(nx), y: Double(ny)))
            }
            .onEnded { _ in onEnded?() }
    }
    #endif

    private func drawStroke(_ s: SketchStroke, in ctx: GraphicsContext, size: CGSize) {
        guard let first = s.points.first else { return }
        let color = SketchStyle.color(s.colorIndex)
        let width = s.width * size.width / SketchRules.boardReferenceWidth
        let start = CGPoint(x: first.x * size.width, y: first.y * size.height)

        if s.points.count == 1 {
            let rect = CGRect(x: start.x - width / 2, y: start.y - width / 2, width: width, height: width)
            ctx.fill(Path(ellipseIn: rect), with: .color(color))
            return
        }

        var path = Path()
        path.move(to: start)
        for pt in s.points.dropFirst() {
            path.addLine(to: CGPoint(x: pt.x * size.width, y: pt.y * size.height))
        }
        ctx.stroke(path, with: .color(color),
                   style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
}
