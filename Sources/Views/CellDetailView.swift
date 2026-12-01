import SwiftUI

/// 电芯电压详情（对应 Stitch 设计稿“16S 电芯”，横屏一屏展示、无滚动）
struct CellDetailView: View {
    @EnvironmentObject private var bms: BMSService

    private let minRange = 2.2
    private let maxRange = 3.8

    var body: some View {
        let d = bms.data
        VStack(spacing: 8) {
            summaryBar(d)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 8)], spacing: 8) {
                ForEach(Array(d.cellVoltages.enumerated()), id: \.offset) { i, v in
                    cellCard(index: i + 1, voltage: v, data: d)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Theme.surface)
        .navigationTitle("电芯电压详情")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func summaryBar(_ d: BMSData) -> some View {
        HStack(spacing: 12) {
            Text("\(d.cellVoltages.count)S LiFePO4")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(Theme.onSurfaceVariant)
            ConnectionBadge(online: bms.state == .connected, text: bms.state.label)
            Spacer()
            summaryItem("最高", d.maxCell.map { String(format: "%.3f V", $0.value) } ?? "--", color: Theme.secondary)
            summaryItem("最低", d.minCell.map { String(format: "%.3f V", $0.value) } ?? "--", color: Theme.tertiaryContainer)
            summaryItem("压差", d.deltaCell.map { String(format: "%.3f V", $0) } ?? "--", color: Theme.primaryContainer)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Theme.surfaceLow)
        .cornerRadius(6)
    }

    private func summaryItem(_ title: String, _ value: String, color: Color = Theme.onSurface) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title.uppercased())
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(Theme.onSurfaceVariant)
            Text(value)
                .font(.metric(14, weight: .medium))
                .foregroundColor(color)
        }
        .padding(.trailing, 10)
    }

    private func cellCard(index: Int, voltage: Double, data d: BMSData) -> some View {
        let pct = max(0, min(100, (voltage - minRange) / (maxRange - minRange) * 100))
        let isMax = d.maxCell?.index == index
        let isMin = d.minCell?.index == index
        let barColor: Color = isMax ? Theme.secondary : isMin ? Theme.tertiaryContainer : Theme.primaryContainer
        let valueColor: Color = isMax ? Theme.secondary : isMin ? Theme.tertiaryContainer : Theme.onSurface

        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                HStack(spacing: 2) {
                    Text("C").font(.system(size: 10, design: .monospaced)).foregroundColor(Theme.onSurfaceVariant)
                    Text(String(format: "%02d", index)).font(.metric(15)).foregroundColor(Theme.onSurface)
                }
                Spacer()
                if isMax {
                    tag("最高", Theme.secondary)
                } else if isMin {
                    tag("最低", Theme.tertiaryContainer)
                } else {
                    Text("正常").font(.system(size: 10)).foregroundColor(Theme.onSurfaceVariant)
                }
            }
            Text(String(format: "%.3f V", voltage))
                .font(.metric(18, weight: .semibold))
                .foregroundColor(valueColor)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surfaceLowest)
                    Capsule().fill(barColor).frame(width: geo.size.width * pct / 100)
                }
            }
            .frame(height: 5)
        }
        .padding(8)
        .background(isMax || isMin ? Theme.surfaceHigh : Theme.surfaceContainer)
        .cornerRadius(6)
    }

    private func tag(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(color)
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(color.opacity(0.2))
            .cornerRadius(3)
    }
}
