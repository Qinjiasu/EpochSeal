import SwiftUI

/// 一根筋一个主屏：表盘、档案柜，加两个入口按钮。
struct ContentView: View {
    var body: some View {
        NavigationStack {
            HomeView()
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Theme.paper, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
        }
        .tint(Theme.wax)
    }
}
