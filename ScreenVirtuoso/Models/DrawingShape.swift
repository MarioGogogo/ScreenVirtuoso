import SwiftUI
import CoreGraphics

// MARK: - CGPoint Codable 扩展
extension CGPoint: Codable {
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let x = try container.decode(CGFloat.self)
        let y = try container.decode(CGFloat.self)
        self.init(x: x, y: y)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(x)
        try container.encode(y)
    }
}

// MARK: - CGRect Codable 扩展
extension CGRect: Codable {
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let x = try container.decode(CGFloat.self)
        let y = try container.decode(CGFloat.self)
        let width = try container.decode(CGFloat.self)
        let height = try container.decode(CGFloat.self)
        self.init(x: x, y: y, width: width, height: height)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(origin.x)
        try container.encode(origin.y)
        try container.encode(width)
        try container.encode(height)
    }
}

// MARK: - CGSize Codable 扩展
extension CGSize: Codable {
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let width = try container.decode(CGFloat.self)
        let height = try container.decode(CGFloat.self)
        self.init(width: width, height: height)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(width)
        try container.encode(height)
    }
}

// MARK: - CodableColor 包装器
struct CodableColor: Codable, Equatable {
    var red: Double
    var green: Double
    var blue: Double
    var opacity: Double
    
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
    
    init(_ color: Color) {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        #if canImport(AppKit)
        let nsColor = NSColor(color).usingColorSpace(.sRGB) ?? NSColor(color)
        nsColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        #endif
        self.red = Double(r)
        self.green = Double(g)
        self.blue = Double(b)
        self.opacity = Double(a)
    }
    
    init(red: Double, green: Double, blue: Double, opacity: Double = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.opacity = opacity
    }
    
    static let clear = CodableColor(red: 0, green: 0, blue: 0, opacity: 0)
    static let red = CodableColor(red: 1, green: 0, blue: 0, opacity: 1)
}

// MARK: - 绘制元素类型
enum DrawingElementType: String, CaseIterable, Identifiable, Codable {
    case rectangle = "矩形"
    case oval = "椭圆"
    case line = "直线"
    case arrow = "箭头"
    case pen = "画笔"
    case text = "文字"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .rectangle: return "rectangle"
        case .oval: return "circle"
        case .line: return "line.diagonal"
        case .arrow: return "arrow.right"
        case .pen: return "pencil"
        case .text: return "textformat"
        }
    }
}

// MARK: - 绘制元素协议
protocol DrawingElement: Identifiable, Codable {
    var id: UUID { get }
    var startPoint: CGPoint { get set }
    var endPoint: CGPoint { get set }
    var strokeColor: CodableColor { get set }
    var fillColor: CodableColor { get set }
    var strokeWidth: CGFloat { get set }
    var isFilled: Bool { get set }

    func path() -> Path
    func contains(_ point: CGPoint) -> Bool
    func copy() -> Self
}

// MARK: - 矩形
struct RectangleElement: DrawingElement, Codable {
    var id: UUID
    var startPoint: CGPoint
    var endPoint: CGPoint
    var strokeColor: CodableColor
    var fillColor: CodableColor
    var strokeWidth: CGFloat
    var isFilled: Bool
    var isSquare: Bool

    init(id: UUID = UUID(), startPoint: CGPoint, endPoint: CGPoint,
         strokeColor: CodableColor = .red, fillColor: CodableColor = .clear,
         strokeWidth: CGFloat = 2.0, isFilled: Bool = false, isSquare: Bool = false) {
        self.id = id
        self.startPoint = startPoint
        self.endPoint = endPoint
        self.strokeColor = strokeColor
        self.fillColor = fillColor
        self.strokeWidth = strokeWidth
        self.isFilled = isFilled
        self.isSquare = isSquare
    }

    func path() -> Path {
        let rect = CGRect(origin: startPoint, size: CGSize(width: endPoint.x - startPoint.x, height: endPoint.y - startPoint.y))
        return Path(rect)
    }

    func contains(_ point: CGPoint) -> Bool {
        let rect = CGRect(origin: startPoint, size: CGSize(width: endPoint.x - startPoint.x, height: endPoint.y - startPoint.y))
        return rect.insetBy(dx: -strokeWidth/2, dy: -strokeWidth/2).contains(point)
    }

    func copy() -> RectangleElement {
        RectangleElement(startPoint: startPoint, endPoint: endPoint,
                         strokeColor: strokeColor, fillColor: fillColor,
                         strokeWidth: strokeWidth, isFilled: isFilled, isSquare: isSquare)
    }
}

// MARK: - 椭圆
struct OvalElement: DrawingElement, Codable {
    var id: UUID
    var startPoint: CGPoint
    var endPoint: CGPoint
    var strokeColor: CodableColor
    var fillColor: CodableColor
    var strokeWidth: CGFloat
    var isFilled: Bool

    init(id: UUID = UUID(), startPoint: CGPoint, endPoint: CGPoint,
         strokeColor: CodableColor = .red, fillColor: CodableColor = .clear,
         strokeWidth: CGFloat = 2.0, isFilled: Bool = false) {
        self.id = id
        self.startPoint = startPoint
        self.endPoint = endPoint
        self.strokeColor = strokeColor
        self.fillColor = fillColor
        self.strokeWidth = strokeWidth
        self.isFilled = isFilled
    }

    func path() -> Path {
        let rect = CGRect(origin: startPoint, size: CGSize(width: endPoint.x - startPoint.x, height: endPoint.y - startPoint.y))
        return Path(ellipseIn: rect)
    }

    func contains(_ point: CGPoint) -> Bool {
        let rect = CGRect(origin: startPoint, size: CGSize(width: endPoint.x - startPoint.x, height: endPoint.y - startPoint.y))
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let dx = (point.x - center.x) * 2 / rect.width
        let dy = (point.y - center.y) * 2 / rect.height
        return (dx * dx + dy * dy) <= 1.0
    }

    func copy() -> OvalElement {
        OvalElement(startPoint: startPoint, endPoint: endPoint,
                    strokeColor: strokeColor, fillColor: fillColor,
                    strokeWidth: strokeWidth, isFilled: isFilled)
    }
}

// MARK: - 直线
struct LineElement: DrawingElement, Codable {
    var id: UUID
    var startPoint: CGPoint
    var endPoint: CGPoint
    var strokeColor: CodableColor
    var fillColor: CodableColor = .clear
    var strokeWidth: CGFloat
    var isFilled: Bool = false
    var hasArrow: Bool

    init(id: UUID = UUID(), startPoint: CGPoint, endPoint: CGPoint,
         strokeColor: CodableColor = .red, strokeWidth: CGFloat = 2.0, hasArrow: Bool = false) {
        self.id = id
        self.startPoint = startPoint
        self.endPoint = endPoint
        self.strokeColor = strokeColor
        self.strokeWidth = strokeWidth
        self.hasArrow = hasArrow
    }

    func path() -> Path {
        var path = Path()
        path.move(to: startPoint)
        path.addLine(to: endPoint)
        return path
    }

    func contains(_ point: CGPoint) -> Bool {
        let lineVector = CGVector(dx: endPoint.x - startPoint.x, dy: endPoint.y - startPoint.y)
        let pointVector = CGVector(dx: point.x - startPoint.x, dy: point.y - startPoint.y)

        let lineLength = sqrt(lineVector.dx * lineVector.dx + lineVector.dy * lineVector.dy)
        guard lineLength > 0 else { return false }

        let projection = (pointVector.dx * lineVector.dx + pointVector.dy * lineVector.dy) / lineLength
        guard projection >= 0 && projection <= lineLength else { return false }

        let crossProduct = pointVector.dx * lineVector.dy - pointVector.dy * lineVector.dx
        let distance = abs(crossProduct) / lineLength

        return distance <= strokeWidth + 5
    }

    func copy() -> LineElement {
        LineElement(startPoint: startPoint, endPoint: endPoint,
                    strokeColor: strokeColor, strokeWidth: strokeWidth, hasArrow: hasArrow)
    }
}

// MARK: - 自由画笔路径
struct PenElement: DrawingElement, Codable {
    var id: UUID
    var points: [CGPoint]
    var strokeColor: CodableColor
    var strokeWidth: CGFloat

    var startPoint: CGPoint {
        get { points.first ?? .zero }
        set { if !points.isEmpty { points[0] = newValue } }
    }

    var endPoint: CGPoint {
        get { points.last ?? .zero }
        set { if !points.isEmpty { points[points.count - 1] = newValue } }
    }

    var fillColor: CodableColor {
        get { .clear }
        set { }
    }

    var isFilled: Bool {
        get { false }
        set { }
    }

    init(id: UUID = UUID(), points: [CGPoint] = [],
         strokeColor: CodableColor = .red, strokeWidth: CGFloat = 2.0) {
        self.id = id
        self.points = points
        self.strokeColor = strokeColor
        self.strokeWidth = strokeWidth
    }

    func path() -> Path {
        var path = Path()
        guard points.count > 1 else { return path }

        path.move(to: points[0])
        for i in 1..<points.count {
            let midPoint = CGPoint(
                x: (points[i-1].x + points[i].x) / 2,
                y: (points[i-1].y + points[i].y) / 2
            )
            path.addQuadCurve(to: midPoint, control: points[i-1])
        }

        return path
    }

    func contains(_ point: CGPoint) -> Bool {
        guard points.count > 1 else { return false }

        for i in 0..<(points.count - 1) {
            let start = points[i]
            let end = points[i+1]

            let lineVector = CGVector(dx: end.x - start.x, dy: end.y - start.y)
            let pointVector = CGVector(dx: point.x - start.x, dy: point.y - start.y)

            let lineLength = sqrt(lineVector.dx * lineVector.dx + lineVector.dy * lineVector.dy)
            guard lineLength > 0 else { continue }

            let projection = (pointVector.dx * lineVector.dx + pointVector.dy * lineVector.dy) / lineLength
            guard projection >= 0 && projection <= lineLength else { continue }

            let crossProduct = pointVector.dx * lineVector.dy - pointVector.dy * lineVector.dx
            let distance = abs(crossProduct) / lineLength

            if distance <= strokeWidth + 3 {
                return true
            }
        }
        return false
    }

    func copy() -> PenElement {
        PenElement(points: points, strokeColor: strokeColor, strokeWidth: strokeWidth)
    }
}

// MARK: - 文字元素
struct TextElement: DrawingElement, Codable {
    var id: UUID
    var position: CGPoint
    var text: String
    var fontSize: CGFloat
    var fontWeight: Font.Weight
    var textColor: CodableColor

    var startPoint: CGPoint {
        get { position }
        set { position = newValue }
    }
    var endPoint: CGPoint {
        get { position }
        set { position = newValue }
    }

    var strokeColor: CodableColor {
        get { .clear }
        set { }
    }
    var fillColor: CodableColor {
        get { .clear }
        set { }
    }
    var strokeWidth: CGFloat {
        get { 0 }
        set { }
    }
    var isFilled: Bool {
        get { false }
        set { }
    }

    init(id: UUID = UUID(), position: CGPoint, text: String = "输入文字",
         fontSize: CGFloat = 24, fontWeight: Font.Weight = .regular,
         textColor: CodableColor = .red) {
        self.id = id
        self.position = position
        self.text = text
        self.fontSize = fontSize
        self.fontWeight = fontWeight
        self.textColor = textColor
    }

    func path() -> Path {
        Path()
    }

    func contains(_ point: CGPoint) -> Bool {
        let boundingBox = textBounds()
        return boundingBox.insetBy(dx: -5, dy: -5).contains(point)
    }

    func textBounds() -> CGRect {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: fontSize, weight: fontWeight.nsFontWeight)
        ]
        let size = (text as NSString).size(withAttributes: attributes)
        return CGRect(origin: position, size: size)
    }

    func copy() -> TextElement {
        TextElement(position: position, text: text,
                    fontSize: fontSize, fontWeight: fontWeight, textColor: textColor)
    }
}

// MARK: - 统一元素类型
enum DrawingItem: Identifiable, Codable {
    case rectangle(RectangleElement)
    case oval(OvalElement)
    case line(LineElement)
    case pen(PenElement)
    case text(TextElement)

    var id: UUID {
        switch self {
        case .rectangle(let element): return element.id
        case .oval(let element): return element.id
        case .line(let element): return element.id
        case .pen(let element): return element.id
        case .text(let element): return element.id
        }
    }

    var bounds: CGRect {
        switch self {
        case .rectangle(let element):
            return CGRect(origin: element.startPoint,
                          size: CGSize(width: element.endPoint.x - element.startPoint.x,
                                       height: element.endPoint.y - element.startPoint.y))
        case .oval(let element):
            return CGRect(origin: element.startPoint,
                          size: CGSize(width: element.endPoint.x - element.startPoint.x,
                                       height: element.endPoint.y - element.startPoint.y))
        case .line(let element):
            let minX = min(element.startPoint.x, element.endPoint.x)
            let minY = min(element.startPoint.y, element.endPoint.y)
            let width = abs(element.endPoint.x - element.startPoint.x)
            let height = abs(element.endPoint.y - element.startPoint.y)
            return CGRect(x: minX, y: minY, width: width, height: height)
        case .pen(let element):
            guard let first = element.points.first, let last = element.points.last else {
                return .zero
            }
            let minX = min(first.x, last.x) - element.strokeWidth
            let minY = min(first.y, last.y) - element.strokeWidth
            let width = abs(last.x - first.x) + element.strokeWidth * 2
            let height = abs(last.y - first.y) + element.strokeWidth * 2
            return CGRect(x: minX, y: minY, width: width, height: height)
        case .text(let element):
            return element.textBounds()
        }
    }
}

// MARK: - Font.Weight Codable 扩展
extension Font.Weight: Codable {
    private enum CodingKeys: String, CodingKey {
        case rawValue
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawValue = try container.decode(String.self, forKey: .rawValue)
        switch rawValue {
        case "ultraLight": self = .ultraLight
        case "thin": self = .thin
        case "light": self = .light
        case "regular": self = .regular
        case "medium": self = .medium
        case "semibold": self = .semibold
        case "bold": self = .bold
        case "heavy": self = .heavy
        case "black": self = .black
        default: self = .regular
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let rawValue: String
        switch self {
        case .ultraLight: rawValue = "ultraLight"
        case .thin: rawValue = "thin"
        case .light: rawValue = "light"
        case .regular: rawValue = "regular"
        case .medium: rawValue = "medium"
        case .semibold: rawValue = "semibold"
        case .bold: rawValue = "bold"
        case .heavy: rawValue = "heavy"
        case .black: rawValue = "black"
        default: rawValue = "regular"
        }
        try container.encode(rawValue, forKey: .rawValue)
    }

    var nsFontWeight: NSFont.Weight {
        switch self {
        case .ultraLight: return .ultraLight
        case .thin: return .thin
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case .black: return .black
        default: return .regular
        }
    }
}
