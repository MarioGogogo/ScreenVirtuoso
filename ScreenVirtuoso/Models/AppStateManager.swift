//
//  AppStateManager.swift
//  ScreenVirtuoso
//
//  全局状态管理器 - 用于同步工具栏和状态栏菜单的状态
//

import SwiftUI
import Combine

// MARK: - 全局状态管理器
class AppStateManager: ObservableObject {
    static let shared = AppStateManager()
    
    /// 是否为编辑模式（false 为穿透模式）
    @Published var isEditMode: Bool = true
    
    private init() {}
    
    /// 切换模式
    func toggleMode() {
        DispatchQueue.main.async {
            self.isEditMode.toggle()
        }
    }
    
    /// 设置为编辑模式
    func setEditMode() {
        DispatchQueue.main.async {
            self.isEditMode = true
        }
    }
    
    /// 设置为穿透模式
    func setPassThroughMode() {
        DispatchQueue.main.async {
            self.isEditMode = false
        }
    }
}

