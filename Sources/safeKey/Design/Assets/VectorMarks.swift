import SwiftUI

struct MoveAndCurvePath: Shape {
    let svgPathData: String
    let viewBoxSize: CGFloat

    func path(in rect: CGRect) -> Path {
        let scale = rect.width / viewBoxSize
        let spacedData = svgPathData.replacingOccurrences(of: "M", with: " M ").replacingOccurrences(of: "C", with: " C ")
        var tokens = spacedData.split(separator: " ")[...]
        func nextPoint() -> CGPoint {
            let x = Double(tokens.removeFirst()) ?? 0
            let y = Double(tokens.removeFirst()) ?? 0
            return CGPoint(x: x * scale, y: y * scale)
        }
        var path = Path()
        while let command = tokens.popFirst() {
            if command == "M" {
                path.move(to: nextPoint())
            } else {
                let firstControl = nextPoint()
                let secondControl = nextPoint()
                path.addCurve(to: nextPoint(), control1: firstControl, control2: secondControl)
            }
        }
        return path
    }
}

let fingerprintRidges = [
    "M12 23C20 5 44 2 58 16",
    "M7 39C6 34 7 30 8 28",
    "M62 21C67 29 68 38 66 46",
    "M8 49C16 39 7 26 24 17C41 8 60 20 60 38C60 48 57 56 54 60",
    "M13 56C24 44 14 31 28 23C41 16 54 26 54 39C54 52 49 61 45 65",
    "M19 61C35 46 20 33 33 29C45 25 51 39 44 55C42 60 39 64 36 67",
    "M27 65C40 52 31 36 37 36C42 36 40 48 38 53",
]

struct FingerprintDrawing: View {
    let drawnPortion: Double
    let color: Color
    let sideLength: CGFloat = 68
    let viewBoxSize: CGFloat = 74

    var body: some View {
        ZStack {
            ForEach(fingerprintRidges, id: \.self) { ridge in
                MoveAndCurvePath(svgPathData: ridge, viewBoxSize: viewBoxSize)
                    .trim(from: 0, to: drawnPortion)
                    .stroke(color, style: StrokeStyle(lineWidth: 2.8 * sideLength / viewBoxSize, lineCap: .round))
            }
        }
        .frame(width: sideLength, height: sideLength)
    }
}

struct KeyLogo: Shape {
    func path(in rect: CGRect) -> Path {
        let scale = rect.width / 24
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * scale, y: y * scale) }
        var path = Path()
        path.addEllipse(in: CGRect(x: 2.5 * scale, y: 9.5 * scale, width: 11 * scale, height: 11 * scale))
        path.move(to: point(12, 11))
        path.addLine(to: point(21, 2))
        path.move(to: point(17, 6))
        path.addLine(to: point(20, 9))
        path.move(to: point(14, 9))
        path.addLine(to: point(16, 11))
        path.addEllipse(in: CGRect(x: 6.2 * scale, y: 15.2 * scale, width: 1.6 * scale, height: 1.6 * scale))
        return path
    }
}

struct CheckMark: Shape {
    func path(in rect: CGRect) -> Path {
        let scale = rect.width / 32
        var path = Path()
        path.move(to: CGPoint(x: 6 * scale, y: 16 * scale))
        path.addLine(to: CGPoint(x: 13 * scale, y: 23 * scale))
        path.addLine(to: CGPoint(x: 26 * scale, y: 9 * scale))
        return path
    }
}
