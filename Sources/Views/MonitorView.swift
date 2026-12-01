import SwiftUI

/// 展开的详情卡片状态（用 ObservableObject 规避 @State 宏问题）
final class ExpandState: ObservableObject {
    @Published var detail: MetricDetail?
}

/// BMS 实时监控总览（对应 Stitch 设计稿“实时总览”，横屏一屏展示、无滚动）
/// 各指标卡片可点击放大为全屏详情，再点击返回
struct MonitorView: View {
    @EnvironmentObject private var bms: BMSService
    @StateObject private var expandState = ExpandState()

    var body: some View {
        let d = bms.data
        VStack(spacing: 8) {
            header

            // 电流表 + 总电压 + SOC
            HStack(alignment: .top, spacing: 8) {
                card {
                    VStack(spacing: 6) {
                        HStack {
                            Label("电流 (A)", systemImage: "arrow.left.arrow.right")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(Theme.onSurfaceVariant)
                            Spacer()
                            Text(d.isCharging ? "充电中" : d.isDischarging ? "放电中" : "静置")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(d.isCharging ? Theme.secondary : Theme.error)
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background((d.isCharging ? Theme.secondary : Theme.error).opacity(0.18))
                                .cornerRadius(4)
                        }
                            CurrentGauge(current: d.current,
                                         maxCharge: bms.maxChargeCurrent,
                                         maxDischarge: bms.maxDischargeCurrent)
                    }
                }
                .onTapGesture { expand(.current) }

                VStack(spacing: 6) {
                    card {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("总电压").font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Theme.onSurfaceVariant)
                                Spacer()
                                Image(systemName: "bolt.fill").foregroundColor(Theme.primaryContainer)
                            }
                            Text(String(format: "%.2f V", d.totalVoltage))
                                .font(.metric(22, weight: .semibold))
                                .foregroundColor(Theme.primary)
                            Text("\(d.cellVoltages.count)S 串联电池组")
                                .font(.system(size: 10))
                                .foregroundColor(Theme.onSurfaceVariant)
                        }
                    }
                    .onTapGesture { expand(.totalVoltage) }

                    card {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("功率").font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Theme.onSurfaceVariant)
                                Spacer()
                                Image(systemName: "speedometer").foregroundColor(Theme.primaryContainer)
                            }
                            Text(d.powerText)
                                .font(.metric(22, weight: .semibold))
                                .foregroundColor(Theme.onSurface)
                        }
                    }
                    .onTapGesture { expand(.power) }
                }
            }

            // 指标网格
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 8)], spacing: 8) {
                MetricCard(title: "电量 (SOC)", icon: "circle.dashed", value: "\(d.soc) %", valueColor: Theme.secondary, iconColor: Theme.secondary)
                    .onTapGesture { expand(.soc) }
                MetricCard(title: "剩余容量", icon: "battery.25", value: d.remainingAh > 0 ? String(format: "%.1f Ah", d.remainingAh) : "--", iconColor: Theme.secondary)
                    .onTapGesture { expand(.capacity) }
                MetricCard(title: "最高电压", icon: "arrow.up", value: d.maxCell.map { String(format: "%.3f V (C%02d)", $0.value, $0.index) } ?? "--", valueColor: Theme.primary, iconColor: Theme.primary)
                    .onTapGesture { expand(.cellTriad) }
                MetricCard(title: "最低电压", icon: "arrow.down", value: d.minCell.map { String(format: "%.3f V (C%02d)", $0.value, $0.index) } ?? "--")
                    .onTapGesture { expand(.cellTriad) }
                MetricCard(title: "最大压差", icon: "arrow.left.arrow.right", value: d.deltaCell.map { String(format: "%.3f V", $0) } ?? "--", valueColor: Theme.secondary, iconColor: Theme.secondary)
                    .onTapGesture { expand(.cellTriad) }
                    MetricCard(title: "温度", icon: "thermometer", value: d.temps.last.map { String(format: "%.1f °C", $0) } ?? "--", iconColor: Theme.tertiaryContainer)
                    .onTapGesture { expand(.packTemp) }
                MetricCard(title: "MOS 温度", icon: "cpu", value: String(format: "%.1f °C", d.mosTemp), valueColor: Theme.tertiaryContainer, iconColor: Theme.tertiaryContainer)
                    .onTapGesture { expand(.mosTemp) }
            }
        }
        .padding(.horizontal, 0)
        .padding(.vertical, 6)
        .background(Theme.surface)
        .navigationTitle("BMS 实时监控")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if let detail = expandState.detail {
                // 点击任意处返回；带缩放+淡入动画
                ZStack {
                    Theme.surfaceLowest.opacity(0.6)
                        .ignoresSafeArea()
                        .onTapGesture { collapse() }
                    MetricDetailOverlay(detail: detail) { collapse() }
                        .background(Theme.surface.ignoresSafeArea())
                        .cornerRadius(14)
                        .shadow(color: Color.black.opacity(0.5), radius: 24, x: 0, y: 8)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.85, anchor: .center)))
                .zIndex(10)
            }
        }
    }

    private func expand(_ detail: MetricDetail) {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
            expandState.detail = detail
        }
    }

    private func collapse() {
        withAnimation(.easeIn(duration: 0.18)) {
            expandState.detail = nil
        }
    }

    private var header: some View {
        HStack {
            Text("BMS TELEMETRY // LiFePO4")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(Theme.onSurfaceVariant)
            Spacer()
            ConnectionBadge(online: bms.state == .connected, text: bms.state.label)
        }
    }

    @ViewBuilder
    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surfaceContainer)
            .cornerRadius(8)
    }
}
