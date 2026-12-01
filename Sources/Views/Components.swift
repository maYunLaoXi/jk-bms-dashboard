import SwiftUI

/// 顶部连接状态徽章
struct ConnectionBadge: View {
    var online: Bool
    var text: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(online ? Theme.secondary : Theme.error)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(online ? Theme.secondary : Theme.error)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Theme.surfaceContainer)
        .cornerRadius(4)
    }
}

/// 网格指标卡片（功率 / SOC / 温度等小卡片）
struct MetricCard: View {
    var title: String
    var icon: String
    var value: String
    var valueColor: Color = Theme.onSurface
    var iconColor: Color = Theme.onSurfaceVariant

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Theme.onSurfaceVariant)
                Spacer()
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundColor(iconColor)
            }
            Text(value)
                .font(.metric(18, weight: .semibold))
                .foregroundColor(valueColor)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceLow)
        .cornerRadius(6)
    }
}

/// SOC 分段进度条（20 段）
struct SOCBar: View {
    var soc: Int

    var body: some View {
        GeometryReader { geo in
            let segments = 20
            let filled = Int((Double(soc) / 100 * Double(segments)).rounded())
            HStack(spacing: 2) {
                ForEach(0..<segments, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(i < filled ? Theme.secondary : Theme.surfaceHighest)
                }
            }
            .frame(height: max(6, geo.size.height))
        }
    }
}

/// 半圆形电流表（对应设计稿电流表盘，+10A 充电 ... -25A 放电）
struct CurrentGauge: View {
    var current: Double
    /// 本次连接记录的最大充电电流 (A)
    var maxCharge: Double = 0
    /// 本次连接记录的最大放电电流 (A)
    var maxDischarge: Double = 0

    /// 表盘量程：记录峰值超过默认量程时自动扩展
    private var chargeLimit: Double { max(10.0, maxCharge) }
    private var dischargeLimit: Double { max(25.0, maxDischarge) }

    private var normalized: Double {
        let clamped = max(-dischargeLimit, min(chargeLimit, current))
        return 1 - (clamped - (-dischargeLimit)) / (chargeLimit - (-dischargeLimit))
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                GaugeArc(fraction: 1)
                    .stroke(Theme.surfaceHighest, style: StrokeStyle(lineWidth: 12, lineCap: .butt))
                GaugeArc(fraction: normalized)
                    .stroke(current >= 0 ? Theme.secondary : Theme.error,
                            style: StrokeStyle(lineWidth: 12, lineCap: .butt))
                Text(String(format: "%+.1f A", current))
                    .font(.metric(32, weight: .semibold))
                    .foregroundColor(current >= 0 ? Theme.secondary : Theme.error)
                    .offset(y: 22)
            }
            .frame(height: 110)
            HStack {
                Text(String(format: "最大充电 +%.1f A", maxCharge))
                    .foregroundColor(Theme.secondary)
                Spacer()
                Text(String(format: "最大放电 -%.1f A", maxDischarge))
                    .foregroundColor(Theme.error)
            }
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(Theme.onSurfaceVariant)
        }
    }
}

/// 0 -> 1 的半圆弧（180° 扫描）
struct GaugeArc: Shape {
    var fraction: Double

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let radius = min(rect.width / 2, rect.height) * 0.92
        let center = CGPoint(x: rect.midX, y: rect.height * 0.85)
        p.addArc(center: center, radius: radius,
                 startAngle: .degrees(180), endAngle: .degrees(180 + 180 * fraction),
                 clockwise: false)
        return p
    }
}
