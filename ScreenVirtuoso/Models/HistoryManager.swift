import SwiftUI
import Combine

// MARK: - 历史管理器（撤销/重做）
@MainActor
final class HistoryManager: ObservableObject {
    @Published private(set) var undoStack: [[DrawingItem]] = []
    @Published private(set) var redoStack: [[DrawingItem]] = []

    private var maxHistoryCount = 50

    func saveState(_ elements: [DrawingItem]) {
        // 移除重复状态
        if let lastState = undoStack.last, areElementsEqual(lastState, elements) {
            return
        }

        undoStack.append(elements)
        redoStack.removeAll()

        // 限制历史记录数量
        if undoStack.count > maxHistoryCount {
            undoStack.removeFirst()
        }
    }

    func undo(currentElements: [DrawingItem]) -> [DrawingItem] {
        guard let previousState = undoStack.popLast() else {
            return currentElements
        }

        redoStack.append(currentElements)
        return previousState
    }

    func redo(currentElements: [DrawingItem]) -> [DrawingItem] {
        guard let nextState = redoStack.popLast() else {
            return currentElements
        }

        undoStack.append(currentElements)
        return nextState
    }

    func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    private func areElementsEqual(_ lhs: [DrawingItem], _ rhs: [DrawingItem]) -> Bool {
        guard lhs.count == rhs.count else { return false }
        return zip(lhs, rhs).allSatisfy { $0.id == $1.id }
    }
}
