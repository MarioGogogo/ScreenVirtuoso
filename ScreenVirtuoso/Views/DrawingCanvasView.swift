import SwiftUI

// MARK: - 绘制画布视图
struct DrawingCanvasView: View {
    @Binding var elements: [DrawingItem]
    @Binding var selectedElementId: UUID?
    let currentTool: DrawingElementType
    let strokeColor: Color
    let fillColor: Color
    let strokeWidth: CGFloat
    let isEditMode: Bool
    let onUpdate: ([DrawingItem]) -> Void

    @State private var hoverPoint: CGPoint?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 透明背景，接收鼠标事件
                Color.clear
                    .contentShape(Rectangle())

                // 绘制元素
                ForEach(elements) { element in
                    elementView(for: element)
                        .overlay {
                            if selectedElementId == element.id && isEditMode {
                                selectionOverlay(for: element)
                            }
                        }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }

    // MARK: - 元素视图
    @ViewBuilder
    private func elementView(for item: DrawingItem) -> some View {
        switch item {
        case .rectangle(let element):
            RectanglePath(element: element)
                .stroke(element.strokeColor.color, lineWidth: element.strokeWidth)
                .background(element.fillColor.color.opacity(element.isFilled ? 1 : 0))
                .opacity(selectedElementId == element.id && !isEditMode ? 0.5 : 1.0)

        case .oval(let element):
            OvalPath(element: element)
                .stroke(element.strokeColor.color, lineWidth: element.strokeWidth)
                .background(element.fillColor.color.opacity(element.isFilled ? 1 : 0))
                .opacity(selectedElementId == element.id && !isEditMode ? 0.5 : 1.0)

        case .line(let element):
            LinePath(element: element)
                .stroke(element.strokeColor.color, lineWidth: element.strokeWidth)

        case .pen(let element):
            PenPathView(points: element.points, strokeColor: element.strokeColor.color, strokeWidth: element.strokeWidth)

        case .text(let element):
            TextView(element: element)
        }
    }

    // MARK: - 选择框覆盖层
    @ViewBuilder
    private func selectionOverlay(for item: DrawingItem) -> some View {
        let bounds = item.bounds

        ZStack {
            // 选中边框
            RoundedRectangle(cornerRadius: 2)
                .stroke(Color.blue, lineWidth: 1)
                .frame(width: bounds.width, height: bounds.height)
                .position(x: bounds.midX, y: bounds.midY)

            // 调整大小的手柄
            ForEach(DrawHandle.allCases, id: \.self) { handle in
                ResizeHandle(handle: handle, bounds: bounds)
                    .position(handle.position(for: bounds))
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                handleResize(item: item, handle: handle, translation: value.translation)
                            }
                    )
            }
        }
    }

    // MARK: - 调整大小处理
    private func handleResize(item: DrawingItem, handle: DrawHandle, translation: CGSize) {
        guard var selectedItem = elements.first(where: { $0.id == selectedElementId }) else { return }

        switch selectedItem {
        case .rectangle(var element):
            let newEnd = CGPoint(
                x: element.endPoint.x + (handle == .right || handle == .bottomRight || handle == .topRight ? translation.width : 0),
                y: element.endPoint.y + (handle == .bottom || handle == .bottomLeft || handle == .bottomRight ? translation.height : 0)
            )
            let newStart = CGPoint(
                x: element.startPoint.x + (handle == .left || handle == .bottomLeft || handle == .topLeft ? translation.width : 0),
                y: element.startPoint.y + (handle == .top || handle == .topLeft || handle == .topRight ? translation.height : 0)
            )
            element.startPoint = newStart
            element.endPoint = newEnd
            if let index = elements.firstIndex(where: { $0.id == element.id }) {
                elements[index] = .rectangle(element)
            }

        case .oval(var element):
            let newEnd = CGPoint(
                x: element.endPoint.x + (handle == .right || handle == .bottomRight || handle == .topRight ? translation.width : 0),
                y: element.endPoint.y + (handle == .bottom || handle == .bottomLeft || handle == .bottomRight ? translation.height : 0)
            )
            element.endPoint = newEnd
            if let index = elements.firstIndex(where: { $0.id == element.id }) {
                elements[index] = .oval(element)
            }

        case .line(var element):
            if handle == .right {
                element.endPoint.x += translation.width
            } else if handle == .bottom {
                element.endPoint.y += translation.height
            }
            if let index = elements.firstIndex(where: { $0.id == element.id }) {
                elements[index] = .line(element)
            }

        case .pen, .text:
            break
        }

        onUpdate(elements)
    }
}

// MARK: - 路径视图
struct RectanglePath: Shape {
    let element: RectangleElement

    func path(in rect: CGRect) -> Path {
        Path { path in
            let rect = CGRect(
                origin: element.startPoint,
                size: CGSize(
                    width: element.endPoint.x - element.startPoint.x,
                    height: element.endPoint.y - element.startPoint.y
                )
            )
            path.addRect(rect)
        }
    }
}

struct OvalPath: Shape {
    let element: OvalElement

    func path(in rect: CGRect) -> Path {
        Path { path in
            let rect = CGRect(
                origin: element.startPoint,
                size: CGSize(
                    width: element.endPoint.x - element.startPoint.x,
                    height: element.endPoint.y - element.startPoint.y
                )
            )
            path.addEllipse(in: rect)
        }
    }
}

struct LinePath: Shape {
    let element: LineElement

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: element.startPoint)
            path.addLine(to: element.endPoint)

            // 绘制箭头
            if element.hasArrow {
                let arrowLength: CGFloat = 15
                let angle = atan2(element.endPoint.y - element.startPoint.y,
                                  element.endPoint.x - element.startPoint.x)

                let arrowTip = element.endPoint
                let arrowLeft = CGPoint(
                    x: arrowTip.x - arrowLength * cos(angle - .pi / 6),
                    y: arrowTip.y - arrowLength * sin(angle - .pi / 6)
                )
                let arrowRight = CGPoint(
                    x: arrowTip.x - arrowLength * cos(angle + .pi / 6),
                    y: arrowTip.y - arrowLength * sin(angle + .pi / 6)
                )

                path.move(to: arrowLeft)
                path.addLine(to: arrowTip)
                path.addLine(to: arrowRight)
            }
        }
    }
}

struct PenPathView: View {
    let points: [CGPoint]
    let strokeColor: Color
    let strokeWidth: CGFloat

    var body: some View {
        Path { path in
            guard points.count > 1 else { return }

            path.move(to: points[0])
            for i in 1..<points.count {
                let midPoint = CGPoint(
                    x: (points[i-1].x + points[i].x) / 2,
                    y: (points[i-1].y + points[i].y) / 2
                )
                path.addQuadCurve(to: midPoint, control: points[i-1])
            }
        }
        .stroke(strokeColor, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round))
    }
}

struct TextView: View {
    let element: TextElement

    var body: some View {
        Text(element.text)
            .font(.system(size: element.fontSize, weight: element.fontWeight))
            .foregroundColor(element.textColor.color)
            .position(element.position)
    }
}

// MARK: - 调整大小手柄
enum DrawHandle: CaseIterable {
    case topLeft, top, topRight
    case left, right
    case bottomLeft, bottom, bottomRight

    func position(for bounds: CGRect) -> CGPoint {
        switch self {
        case .topLeft: return CGPoint(x: bounds.minX, y: bounds.minY)
        case .top: return CGPoint(x: bounds.midX, y: bounds.minY)
        case .topRight: return CGPoint(x: bounds.maxX, y: bounds.minY)
        case .left: return CGPoint(x: bounds.minX, y: bounds.midY)
        case .right: return CGPoint(x: bounds.maxX, y: bounds.midY)
        case .bottomLeft: return CGPoint(x: bounds.minX, y: bounds.maxY)
        case .bottom: return CGPoint(x: bounds.midX, y: bounds.maxY)
        case .bottomRight: return CGPoint(x: bounds.maxX, y: bounds.maxY)
        }
    }
}

struct ResizeHandle: View {
    let handle: DrawHandle
    let bounds: CGRect

    var body: some View {
        Circle()
            .fill(Color.white)
            .frame(width: 10, height: 10)
            .overlay(
                Circle()
                    .stroke(Color.blue, lineWidth: 1)
            )
    }
}
