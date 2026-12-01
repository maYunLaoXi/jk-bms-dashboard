import SwiftUI
import Combine

/// 当前页面状态
final class PageState: ObservableObject {
    @Published var current = 0
    /// 页面指示器是否可见（滑动时半透明浮层显示，停止后自动隐藏）
    @Published var indicatorVisible = false

    private var hideWork: DispatchWorkItem?

    /// 滑动中：立即显示指示器
    func showIndicator() {
        hideWork?.cancel()
        hideWork = nil
        if !indicatorVisible { indicatorVisible = true }
        // 兜底：若手势 onEnded 未回调（被翻页手势接管），8 秒后强制隐藏
        scheduleHide(after: 8)
    }

    /// 滑动结束：延迟隐藏
    func scheduleHide(after delay: TimeInterval = 0.6) {
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.indicatorVisible = false
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }
}

/// 横屏滑动切换页面（无 Tab 栏）
struct RootView: View {
    @StateObject private var pageState = PageState()

    private let titles = ["BMS 实时监控", "电芯电压详情", "设备"]

    var body: some View {
        NavigationView {
            TabView(selection: $pageState.current) {
                MonitorView().tag(0)
                CellDetailView().tag(1)
                DeviceListView().tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .simultaneousGesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { _ in pageState.showIndicator() }
                    .onEnded { _ in pageState.scheduleHide() }
            )
            .navigationBarHidden(true)
            // 指示器作为浮层叠加在内容上层，不占用布局空间
            .overlay(alignment: .top) {
                if pageState.indicatorVisible {
                    PageIndicator(count: titles.count, current: pageState.current)
                        .padding(.top, 4)
                        .transition(.opacity)
                }
            }
            .onChange(of: pageState.current) { _ in
                // 翻页动画完成会更新 selection，以此兜底隐藏
                pageState.scheduleHide()
            }
        }
        .navigationViewStyle(.stack)
        .background(Theme.surface.ignoresSafeArea())
        .tint(Theme.primaryContainer)
    }
}

/// 顶部小圆点页面指示器（半透明浮层样式）
struct PageIndicator: View {
    var count: Int
    var current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current ? Theme.primaryContainer : Theme.onSurfaceVariant)
                    .frame(width: i == current ? 14 : 6, height: 6)
                    .animation(.easeInOut(duration: 0.2), value: current)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Theme.surfaceLowest.opacity(0.7))
        .cornerRadius(9)
        .opacity(0.75)
        .transition(.opacity)
    }
}
