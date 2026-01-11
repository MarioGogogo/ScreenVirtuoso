import SwiftUI

// MARK: - 悬浮工具栏
struct FloatingToolbar: View {
    @Binding var currentTool: DrawingElementType
    @Binding var strokeColor: CodableColor
    @Binding var strokeWidth: CGFloat
    @Binding var isEditMode: Bool

    let canUndo: Bool
    let canRedo: Bool
    let onUndo: () -> Void
    let onRedo: () -> Void
    let onClear: () -> Void

    @State private var showColorPicker = false
    @State private var showWidthSlider = false

    var body: some View {
        HStack(spacing: 8) {
            // 模式切换按钮
            ModeToggleButton(isEditMode: $isEditMode)

            Divider()
                .frame(height: 32)

            // 工具选择区
            ForEach(DrawingElementType.allCases) { tool in
                ToolButton(
                    tool: tool,
                    isSelected: currentTool == tool,
                    action: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            currentTool = tool
                        }
                    }
                )
            }

            Divider()
                .frame(height: 32)

            // 颜色选择
            ColorButton(color: strokeColor.color) {
                showColorPicker.toggle()
            }
            .popover(isPresented: $showColorPicker) {
                ColorPickerPopover(selectedColor: $strokeColor)
            }

            // 线条宽度
            WidthButton(width: strokeWidth) {
                showWidthSlider.toggle()
            }
            .popover(isPresented: $showWidthSlider) {
                WidthSliderPopover(width: $strokeWidth)
            }

            Divider()
                .frame(height: 32)

            // 操作按钮
            ActionButton(icon: "arrow.uturn.backward", isEnabled: canUndo, action: onUndo)
            ActionButton(icon: "arrow.uturn.forward", isEnabled: canRedo, action: onRedo)
            ActionButton(icon: "trash", isEnabled: true, action: onClear)
                .foregroundColor(.red)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
        )
        .frame(height: 56)
    }
}

// MARK: - 模式切换按钮
struct ModeToggleButton: View {
    @Binding var isEditMode: Bool

    var body: some View {
        Button(action: {
            isEditMode.toggle()
        }) {
            Image(systemName: isEditMode ? "hand.raised.fill" : "hand.raised")
                .font(.system(size: 20))
                .foregroundColor(isEditMode ? .blue : .secondary)
                .frame(width: 40, height: 40)
                .background(
                    Circle()
                        .fill(isEditMode ? Color.blue.opacity(0.15) : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(isEditMode ? "编辑模式 - 可绘制和选中图形" : "穿透模式 - 点击可穿透到下层应用")
    }
}

// MARK: - 工具按钮
struct ToolButton: View {
    let tool: DrawingElementType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: tool.icon)
                .font(.system(size: 18))
                .foregroundColor(isSelected ? .white : .primary)
                .frame(width: 40, height: 40)
                .background(
                    Circle()
                        .fill(isSelected ? Color.blue : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(tool.rawValue)
    }
}

// MARK: - 颜色按钮
struct ColorButton: View {
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 28, height: 28)
                .overlay(
                    Circle()
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .help("选择颜色")
    }
}

// MARK: - 线条宽度按钮
struct WidthButton: View {
    let width: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.clear)
                    .frame(width: 40, height: 40)

                // 线条宽度预览
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.primary)
                    .frame(width: 24, height: width + 4)
            }
        }
        .buttonStyle(.plain)
        .help("线条宽度")
    }
}

// MARK: - 操作按钮
struct ActionButton: View {
    let icon: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(isEnabled ? (icon == "trash" ? .red : .primary) : .gray)
                .frame(width: 40, height: 32)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

// MARK: - 颜色选择弹窗
struct ColorPickerPopover: View {
    @Binding var selectedColor: CodableColor

    let presetColors: [CodableColor] = [
        CodableColor(red: 1, green: 0, blue: 0),
        CodableColor(red: 1, green: 0.65, blue: 0),
        CodableColor(red: 1, green: 1, blue: 0),
        CodableColor(red: 0, green: 0.8, blue: 0),
        CodableColor(red: 0, green: 0.5, blue: 1),
        CodableColor(red: 0.6, green: 0.3, blue: 0.9),
        CodableColor(red: 1, green: 0.75, blue: 0.8),
        CodableColor(red: 0.6, green: 0.4, blue: 0.2),
        CodableColor(red: 0, green: 0, blue: 0),
        CodableColor(red: 1, green: 1, blue: 1),
        CodableColor(red: 0.5, green: 0.5, blue: 0.5)
    ]

    var body: some View {
        VStack(spacing: 12) {
            Text("选择颜色")
                .font(.headline)

            // 预设颜色
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                ForEach(Array(presetColors.enumerated()), id: \.offset) { _, color in
                    Circle()
                        .fill(color.color)
                        .frame(width: 32, height: 32)
                        .overlay(
                            Circle()
                                .stroke(Color.gray.opacity(0.3), lineWidth: selectedColor == color ? 2 : 0)
                        )
                        .onTapGesture {
                            selectedColor = color
                        }
                }
            }

            // 自定义颜色
            HStack {
                Text("自定义:")
                ColorPicker("", selection: Binding(
                    get: { selectedColor.color },
                    set: { selectedColor = CodableColor($0) }
                ))
                    .labelsHidden()
            }

            // 颜色预览
            HStack {
                Text("预览:")
                Circle()
                    .fill(selectedColor.color)
                    .frame(width: 24, height: 24)
            }
        }
        .padding(16)
        .frame(width: 220)
    }
}

// MARK: - 线条宽度滑块弹窗
struct WidthSliderPopover: View {
    @Binding var width: CGFloat

    var body: some View {
        VStack(spacing: 12) {
            Text("线条宽度")
                .font(.headline)

            HStack {
                Image(systemName: "lineweight")
                    .foregroundColor(.secondary)
                Slider(value: $width, in: 1...20, step: 0.5)
                Text(String(format: "%.1f", width))
                    .frame(width: 40)
                    .font(.caption)
            }

            // 预览
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.primary)
                .frame(height: width)
                .frame(maxWidth: .infinity)
                .padding(.horizontal)
        }
        .padding(16)
        .frame(width: 200)
    }
}

// MARK: - 预览
#Preview {
    FloatingToolbar(
        currentTool: .constant(.pen),
        strokeColor: .constant(CodableColor.red),
        strokeWidth: .constant(2.0),
        isEditMode: .constant(true),
        canUndo: true,
        canRedo: false,
        onUndo: {},
        onRedo: {},
        onClear: {}
    )
}
