import SwiftUI

// MARK: - 主绘制面板视图
struct DrawingBoardView: View {
    @StateObject private var historyManager = HistoryManager()
    @ObservedObject private var appState = AppStateManager.shared
    @State private var elements: [DrawingItem] = []
    @State private var selectedElementId: UUID?

    // 工具设置
    @State private var currentTool: DrawingElementType = .pen
    @State private var strokeColor: CodableColor = .red
    @State private var fillColor: CodableColor = .clear
    @State private var strokeWidth: CGFloat = 2.0
    @State private var showTextInput: Bool = false
    @State private var textInputPosition: CGPoint = .zero

    // 屏幕尺寸
    @State private var screenSize: CGSize = CGSize(width: 1920, height: 1080)

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                // 绘制画布（填满整个区域）
                GeometryReader { canvasGeometry in
                    ZStack {
                        // 透明背景接收手势
                        Color.clear
                            .contentShape(Rectangle())

                        // 绘制画布
                        DrawingCanvasView(
                            elements: $elements,
                            selectedElementId: $selectedElementId,
                            currentTool: currentTool,
                            strokeColor: strokeColor.color,
                            fillColor: fillColor.color,
                            strokeWidth: strokeWidth,
                            isEditMode: appState.isEditMode,
                            onUpdate: { _ in }
                        )
                    }
                    .allowsHitTesting(appState.isEditMode)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleDragChanged(at: value.location, geometry: canvasGeometry)
                            }
                            .onEnded { value in
                                handleDragEnded(at: value.location, geometry: canvasGeometry)
                            }
                    )
                    .simultaneousGesture(
                        TapGesture()
                            .onEnded {
                                if appState.isEditMode && currentTool == .text {
                                    let mouseLocation = NSEvent.mouseLocation
                                    if let screen = NSScreen.main {
                                        textInputPosition = CGPoint(
                                            x: mouseLocation.x,
                                            y: screen.frame.height - mouseLocation.y
                                        )
                                        showTextInput = true
                                    }
                                }
                            }
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 悬浮工具栏（始终在最上层，提高层级确保可点击）
                FloatingToolbar(
                    currentTool: $currentTool,
                    strokeColor: $strokeColor,
                    strokeWidth: $strokeWidth,
                    isEditMode: $appState.isEditMode,
                    canUndo: historyManager.canUndo,
                    canRedo: historyManager.canRedo,
                    onUndo: performUndo,
                    onRedo: performRedo,
                    onClear: clearCanvas
                )
                .padding(.top, 8)
                .zIndex(999) // 提高层级确保在最上层
                .allowsHitTesting(true) // 工具栏始终可点击
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(Color.clear)
        }
        .onAppear {
            updateScreenSize()
        }
        .onChange(of: appState.isEditMode) { newValue in
            // 穿透模式：设置窗口忽略鼠标事件
            updateWindowPassThrough(enabled: !newValue)
        }
        .sheet(isPresented: $showTextInput) {
            TextInputSheet(
                position: textInputPosition,
                strokeColor: strokeColor,
                onConfirm: { text, fontSize, fontWeight, color in
                    addTextElement(text: text, fontSize: fontSize, fontWeight: fontWeight, color: color)
                }
            )
        }
    }
    
    // MARK: - 更新窗口穿透状态
    private func updateWindowPassThrough(enabled: Bool) {
        for window in NSApp.windows {
            if let passThroughWindow = window as? PassThroughWindow {
                // 设置工具栏区域（屏幕顶部居中，大约工具栏大小）
                if let screen = NSScreen.main {
                    let toolbarWidth: CGFloat = 600  // 工具栏大概宽度
                    let toolbarHeight: CGFloat = 80   // 工具栏大概高度
                    let toolbarX = (screen.frame.width - toolbarWidth) / 2
                    // 工具栏在窗口顶部（考虑状态栏偏移）
                    let visibleHeight = screen.visibleFrame.height
                    let menuBarOffset = screen.frame.height - visibleHeight - screen.visibleFrame.origin.y
                    let toolbarY = screen.frame.height - menuBarOffset - toolbarHeight - 20
                    
                    let toolbarFrame = CGRect(
                        x: toolbarX,
                        y: toolbarY,
                        width: toolbarWidth,
                        height: toolbarHeight
                    )
                    
                    passThroughWindow.setPassThroughMode(enabled, toolbarFrame: toolbarFrame)
                }
                break
            }
        }
    }

    // MARK: - 屏幕尺寸
    private func updateScreenSize() {
        if let window = NSApp.windows.first(where: { $0.title == "ScreenVirtuoso" }),
           let screen = window.screen {
            screenSize = CGSize(width: screen.frame.width, height: screen.frame.height)
        }
    }

    // MARK: - 拖拽处理
    @State private var isDrawing = false
    @State private var currentPenPoints: [CGPoint] = []
    @State private var currentDrawingElement: DrawingItem?

    private func handleDragChanged(at point: CGPoint, geometry: GeometryProxy) {
        guard appState.isEditMode else { return }

        // 直接使用点坐标，SwiftUI 坐标系原点在左上角
        if !isDrawing {
            // 开始绘制
            isDrawing = true
            startDrawing(at: point)
        } else {
            // 继续绘制
            continueDrawing(at: point)
        }
    }

    private func handleDragEnded(at point: CGPoint, geometry: GeometryProxy) {
        guard appState.isEditMode else { return }

        // 直接使用点坐标
        finishDrawing(at: point)
        isDrawing = false
    }

    private func startDrawing(at point: CGPoint) {
        historyManager.saveState(elements)

        switch currentTool {
        case .pen:
            currentPenPoints = [point]

        case .rectangle, .oval, .line, .arrow:
            currentDrawingElement = createElement(of: currentTool, from: point, to: point)
            // 先添加到 elements 作为预览
            if let element = currentDrawingElement {
                elements.append(element)
            }

        case .text:
            break
        }
    }

    private func continueDrawing(at point: CGPoint) {
        switch currentTool {
        case .pen:
            currentPenPoints.append(point)
            updatePenElement()

        case .rectangle, .oval, .line, .arrow:
            if var element = currentDrawingElement {
                updateElement(&element, to: point)
                currentDrawingElement = element
                // 更新预览元素
                if let index = elements.indices.last {
                    elements[index] = element
                }
            }

        default:
            break
        }
    }

    private func finishDrawing(at point: CGPoint) {
        switch currentTool {
        case .pen:
            if !currentPenPoints.isEmpty {
                let penElement = PenElement(
                    points: currentPenPoints,
                    strokeColor: strokeColor,
                    strokeWidth: strokeWidth
                )
                elements.append(.pen(penElement))
                historyManager.saveState(elements)
            }
            currentPenPoints = []

        case .rectangle, .oval, .line, .arrow:
            if var element = currentDrawingElement {
                updateElement(&element, to: point)
                // 更新最终元素
                if let index = elements.indices.last {
                    elements[index] = element
                }
                historyManager.saveState(elements)
            }
            currentDrawingElement = nil

        case .text:
            break
        }
    }

    // MARK: - 绘制辅助
    private func createElement(of type: DrawingElementType, from start: CGPoint, to end: CGPoint) -> DrawingItem {
        switch type {
        case .rectangle:
            return .rectangle(RectangleElement(
                startPoint: start, endPoint: end,
                strokeColor: strokeColor, strokeWidth: strokeWidth
            ))
        case .oval:
            return .oval(OvalElement(
                startPoint: start, endPoint: end,
                strokeColor: strokeColor, strokeWidth: strokeWidth
            ))
        case .line:
            return .line(LineElement(
                startPoint: start, endPoint: end,
                strokeColor: strokeColor, strokeWidth: strokeWidth
            ))
        case .arrow:
            return .line(LineElement(
                startPoint: start, endPoint: end,
                strokeColor: strokeColor, strokeWidth: strokeWidth, hasArrow: true
            ))
        case .pen:
            return .pen(PenElement(
                points: [start],
                strokeColor: strokeColor, strokeWidth: strokeWidth
            ))
        case .text:
            return .text(TextElement(position: start, text: "输入文字", textColor: strokeColor))
        }
    }

    private func updateElement(_ element: inout DrawingItem, to point: CGPoint) {
        switch element {
        case .rectangle(var rect):
            rect.endPoint = point
            element = .rectangle(rect)
        case .oval(var oval):
            oval.endPoint = point
            element = .oval(oval)
        case .line(var line):
            line.endPoint = point
            element = .line(line)
        case .pen, .text:
            break
        }
    }

    private func updatePenElement() {
        guard currentTool == .pen else { return }

        if let index = elements.lastIndex(where: {
            if case .pen = $0 { return true }
            return false
        }) {
            let penElement = PenElement(
                points: currentPenPoints,
                strokeColor: strokeColor,
                strokeWidth: strokeWidth
            )
            elements[index] = .pen(penElement)
        } else {
            let penElement = PenElement(
                points: currentPenPoints,
                strokeColor: strokeColor,
                strokeWidth: strokeWidth
            )
            elements.append(.pen(penElement))
        }
    }

    // MARK: - 文字元素
    private func addTextElement(text: String, fontSize: CGFloat, fontWeight: Font.Weight, color: CodableColor) {
        let textElement = TextElement(
            position: textInputPosition,
            text: text,
            fontSize: fontSize,
            fontWeight: fontWeight,
            textColor: color
        )
        elements.append(.text(textElement))
        historyManager.saveState(elements)
        showTextInput = false
    }

    // MARK: - 撤销/重做
    private func performUndo() {
        elements = historyManager.undo(currentElements: elements)
        selectedElementId = nil
    }

    private func performRedo() {
        elements = historyManager.redo(currentElements: elements)
        selectedElementId = nil
    }

    private func clearCanvas() {
        historyManager.saveState(elements)
        elements.removeAll()
        selectedElementId = nil
    }
}

// MARK: - 文字输入弹窗
struct TextInputSheet: View {
    let position: CGPoint
    let strokeColor: CodableColor
    let onConfirm: (String, CGFloat, Font.Weight, CodableColor) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text: String = "输入文字"
    @State private var fontSize: CGFloat = 24
    @State private var fontWeight: Font.Weight = .regular
    @State private var textColor: CodableColor

    init(position: CGPoint, strokeColor: CodableColor, onConfirm: @escaping (String, CGFloat, Font.Weight, CodableColor) -> Void) {
        self.position = position
        self.strokeColor = strokeColor
        self.onConfirm = onConfirm
        _textColor = State(initialValue: strokeColor)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("添加文字")
                .font(.headline)

            TextField("输入文字内容", text: $text)
                .textFieldStyle(.roundedBorder)

            HStack {
                Text("字体大小:")
                Slider(value: $fontSize, in: 8...72, step: 1)
                Text("\(Int(fontSize))")
                    .frame(width: 30)
            }

            HStack {
                Text("字重:")
                Picker("字重", selection: $fontWeight) {
                    Text("细体").tag(Font.Weight.thin)
                    Text("常规").tag(Font.Weight.regular)
                    Text("中等").tag(Font.Weight.medium)
                    Text("加粗").tag(Font.Weight.bold)
                }
                .pickerStyle(.menu)
            }

            HStack {
                Text("颜色:")
                ColorPicker("文字颜色", selection: Binding(
                    get: { textColor.color },
                    set: { textColor = CodableColor($0) }
                ))
            }

            HStack(spacing: 16) {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.escape, modifiers: [])

                Button("确认") {
                    onConfirm(text, fontSize, fontWeight, textColor)
                    dismiss()
                }
                .keyboardShortcut(.return, modifiers: [])
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}
