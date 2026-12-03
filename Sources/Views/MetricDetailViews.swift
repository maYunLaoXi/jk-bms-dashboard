import SwiftUI

/// 第一屏指标点击后展开的全屏详情目标
enum MetricDetail: Identifiable {
    case current, totalVoltage, power, soc, capacity, cellTriad, packTemp, mosTemp

    var id: String {
        switch self {
        case .current: return "current"
        case .totalVoltage: return "total_voltage"
        case .power: return "power"
        case .soc: return "soc"
        case .capacity: return "capacity"
        case .cellTriad: return "cell_triad"
        case .packTemp: return "pack_temp"
        case .mosTemp: return "mos_temp"
        }
    }
}

/// 全屏指标详情容器：沉浸式深色背景 + 顶部标题栏 + 返回按钮
struct MetricDetailOverlay: View {
    let detail: MetricDetail
    @EnvironmentObject private var bms: BMSService
    let onClose: () -> Void

    var body: some View {
        let d = bms.data
        VStack(spacing: 0) {
            header(detail)

            Group {
                switch detail {
                case .current: CurrentDetailView(data: d, maxCharge: bms.maxChargeCurrent, maxDischarge: bms.maxDischargeCurrent)
                case .totalVoltage: TotalVoltageDetailView(data: d)
                case .power: PowerDetailView(data: d)
                case .soc: SOCDetailView(data: d)
                case .capacity: CapacityDetailView(data: d)
                case .cellTriad: CellTriadDetailView(data: d)
                case .packTemp: PackTempDetailView(data: d)
                case .mosTemp: MOSTempDetailView(data: d)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(
            Theme.surface.ignoresSafeArea()
        )
        .overlay(alignment: .topTrailing) {
            // 整块区域点击均可返回
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(perform: onClose)
        }
    }

    private func header(_ detail: MetricDetail) -> some View {
        let meta = detail.meta(bms.data)
        return HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Theme.surfaceHigh)
                .frame(width: 36, height: 36)
                .overlay(Image(systemName: meta.icon).font(.system(size: 17, weight: .semibold)).foregroundColor(meta.iconColor))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(meta.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.onSurface)
                    Text(meta.badge)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(meta.iconColor)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(meta.iconColor.opacity(0.15))
                        .cornerRadius(4)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(meta.iconColor.opacity(0.4), lineWidth: 1))
                }
                Text(meta.subtitle)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
            }

            Spacer()

            // LIVE 徽标（呼吸点）
            HStack(spacing: 5) {
                PulsingDot(color: Theme.secondary)
                Text("LIVE")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
            }
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Theme.surfaceContainer)
            .cornerRadius(6)

            // 返回按钮
            Button(action: onClose) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.backward")
                        .font(.system(size: 12, weight: .semibold))
                    Text("返回总览")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(Theme.primaryContainer)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Theme.surfaceHigh)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.primaryContainer.opacity(0.35), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.surfaceLow)
    }
}

private struct PulsingDot: View {
    var color: Color
    var body: some View {
        ZStack {
            Circle().fill(color).opacity(0.35).scaleEffect(1.8)
            Circle().fill(color).frame(width: 6, height: 6)
        }
        .frame(width: 8, height: 8)
    }
}

// MARK: - 各指标详情内容

/// 电流全屏：左右汽车风格表盘（电流 + 功率），读数居中显示
struct CurrentDetailView: View {
    let data: BMSData
    var maxCharge: Double
    var maxDischarge: Double

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.height * 1.04, (geo.size.width - 110) / 2)
            HStack(alignment: .center, spacing: 4) {
                // 左：电流表
                AutomotiveGauge(value: data.current,
                                minValue: 10,
                                maxValue: -35,
                                redFrom: -35,
                                redTo: -30,
                                majorStep: 5,
                                title: "电流",
                                titleColor: Theme.secondary)
                    .frame(width: side, height: side)

                // 中：读数
                VStack(spacing: 8) {
                    VStack(spacing: 2) {
                        Text(String(format: "%+.1f", data.current))
                            .font(.metric(30, weight: .semibold))
                            .foregroundColor(data.current >= 0 ? Theme.secondary : Theme.error)
                            .minimumScaleFactor(0.5)
                        Text("A")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(Theme.onSurfaceVariant)
                        Text("充放电状态: \(data.isCharging ? "充电中" : data.isDischarging ? "放电中" : "静置")")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(Theme.onSurfaceVariant)
                    }
                    Divider().background(Theme.outlineVariant.opacity(0.4))
                    VStack(spacing: 2) {
                        Text(String(format: "%.1f", abs(data.power)))
                            .font(.metric(30, weight: .semibold))
                            .foregroundColor(data.power >= 0 ? Theme.primaryContainer : Theme.error)
                            .minimumScaleFactor(0.5)
                        Text("W")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(Theme.onSurfaceVariant)
                        Text(data.power >= 0 ? "充电输入" : "放电输出")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(Theme.onSurfaceVariant)
                    }
                }
                .frame(width: 118)

                // 右：功率表
                AutomotiveGauge(value: abs(data.power),
                                minValue: 0,
                                maxValue: 2000,
                                redFrom: 1800,
                                majorStep: 250,
                                title: "功率",
                                titleColor: Theme.primaryContainer)
                    .frame(width: side, height: side)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .padding(.horizontal, 8)
    }
}

/// 汽车风格圆表盘：带刻度间隔、指针、红区；打开时先最小值→最大值扫表再回落到实际值
struct AutomotiveGauge: View {
    var value: Double
    var minValue: Double
    var maxValue: Double
    var redFrom: Double
    var redTo: Double? = nil
    var majorStep: Double
    var title: String
    var titleColor: Color

    @State private var displayed: Double?
    @State private var sweeping = true

    private static let startAngle: Double = 135   // 左下
    private static let sweepAngle: Double = 270   // 经顶部到右下

    private var shown: Double { displayed ?? value }

    /// 红区数值范围（支持 minValue > maxValue 的反向刻度）
    private var redRange: (lower: Double, upper: Double) {
        let to = redTo ?? maxValue
        return (min(redFrom, to), max(redFrom, to))
    }

    /// 红区对应的起始角与扫过角
    private var redArc: (start: Double, sweep: Double) {
        let a0 = angle(for: redFrom)
        let a1 = angle(for: redTo ?? maxValue)
        return (min(a0, a1), abs(a1 - a0))
    }

    private func angle(for v: Double) -> Double {
        // 兼容反向刻度（minValue > maxValue）：先在数值区间内钳制
        let lo = min(minValue, maxValue)
        let hi = max(minValue, maxValue)
        let t = (min(hi, max(lo, v)) - minValue) / (maxValue - minValue)
        return Self.startAngle + Self.sweepAngle * t
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let r = size / 2
            ZStack {
                // 表盘底
                Circle()
                    .fill(Theme.surfaceLowest)
                    .overlay(Circle().stroke(Theme.outlineVariant.opacity(0.9), lineWidth: 1))
                    .padding(size * 0.01)

                // 外圈刻度轨道（完整扫描弧）
                GaugeArcShape(startAngle: Self.startAngle, sweep: Self.sweepAngle, radiusFraction: 0.92)
                    .stroke(Theme.onSurfaceVariant.opacity(0.9), style: StrokeStyle(lineWidth: 5, lineCap: .butt))
                // 红区弧
                GaugeArcShape(startAngle: redArc.start,
                              sweep: redArc.sweep,
                              radiusFraction: 0.92)
                    .stroke(Theme.error, style: StrokeStyle(lineWidth: 5, lineCap: .butt))

                // 主刻度（红区段为红色）
                GaugeTickShape(minValue: minValue, maxValue: maxValue, majorStep: majorStep,
                               startAngle: Self.startAngle, sweep: Self.sweepAngle,
                               radiusFraction: 0.92, major: true)
                    .stroke(Theme.onSurfaceVariant.opacity(0.85),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round))
                GaugeTickShape(minValue: redRange.lower, maxValue: redRange.upper, majorStep: majorStep,
                               startAngle: redArc.start,
                               sweep: redArc.sweep,
                               radiusFraction: 0.92, major: true)
                    .stroke(Theme.error, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                // 细分刻度
                GaugeTickShape(minValue: minValue, maxValue: maxValue, majorStep: majorStep,
                               startAngle: Self.startAngle, sweep: Self.sweepAngle,
                               radiusFraction: 0.92, major: false)
                    .stroke(Theme.onSurfaceVariant.opacity(0.6),
                            style: StrokeStyle(lineWidth: 1, lineCap: .round))
                GaugeTickShape(minValue: redRange.lower, maxValue: redRange.upper, majorStep: majorStep,
                               startAngle: redArc.start,
                               sweep: redArc.sweep,
                               radiusFraction: 0.92, major: false)
                    .stroke(Theme.error.opacity(0.8),
                            style: StrokeStyle(lineWidth: 1, lineCap: .round))

                // 刻度数字
                ForEach(majorValues, id: \.self) { v in
                    let a = angle(for: v) * Double.pi / 180
                    Text(label(for: v))
                        .font(.system(size: size > 200 ? 11 : 9, weight: .medium, design: .monospaced))
                        .foregroundColor(v >= redRange.lower && v <= redRange.upper ? Theme.error : Theme.onSurfaceVariant)
                        .position(x: size / 2 + cos(a) * r * 0.68,
                                  y: size / 2 + sin(a) * r * 0.68)
                }

                // 标题
                Text(title)
                    .font(.system(size: size > 200 ? 13 : 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(titleColor)
                    .position(x: size / 2, y: size * 0.32)

                // 指针
                GaugeNeedleShape(angleDegrees: angle(for: shown), lengthFraction: 0.88)
                    .fill(titleColor)
                    .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)

                // 中心轴帽
                Circle()
                    .fill(RadialGradient(colors: [Theme.onSurface, Theme.onSurfaceVariant],
                                         center: .topLeading, startRadius: 0, endRadius: 14))
                    .frame(width: size * 0.075, height: size * 0.075)
                    .overlay(Circle().stroke(Theme.outlineVariant, lineWidth: 1))
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .onAppear(perform: startSweep)
        .onChange(of: value) { v in
            guard !sweeping else { return }
            withAnimation(.easeInOut(duration: 0.4)) { displayed = v }
        }
    }

    private var majorValues: [Double] {
        let step = maxValue >= minValue ? majorStep : -majorStep
        var values: [Double] = []
        var v = minValue
        while (step > 0 ? v <= maxValue + 1e-9 : v >= maxValue - 1e-9) {
            values.append((v * 1000).rounded() / 1000)
            v += step
        }
        return values
    }

    private func label(for v: Double) -> String {
        majorStep >= 1 ? String(format: "%.0f", v) : String(format: "%.1f", v)
    }

    /// 打开时：从最小值扫到最大值，再回落到实际值
    private func startSweep() {
        displayed = minValue
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.easeInOut(duration: 0.9)) { displayed = maxValue }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.easeOut(duration: 0.8)) { displayed = value }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                    sweeping = false
                    displayed = value
                }
            }
        }
    }
}

/// 表盘弧线（radiusFraction 相对可用半径）
struct GaugeArcShape: Shape {
    var startAngle: Double
    var sweep: Double
    var radiusFraction: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: rect.midX, y: rect.midY),
                 radius: min(rect.width, rect.height) / 2 * radiusFraction,
                 startAngle: .degrees(startAngle),
                 endAngle: .degrees(startAngle + sweep),
                 clockwise: false)
        return p
    }
}

/// 刻度线：主刻度 / 细分刻度（每主格分 5 小格）
struct GaugeTickShape: Shape {
    var minValue: Double
    var maxValue: Double
    var majorStep: Double
    var startAngle: Double
    var sweep: Double
    var radiusFraction: CGFloat
    var major: Bool

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2 * radiusFraction
        let ascending = maxValue >= minValue
        let minorStep = ascending ? majorStep / 5 : -majorStep / 5
        var v = minValue
        while ascending ? v <= maxValue + 1e-9 : v >= maxValue - 1e-9 {
            let idx = abs((v - minValue) / (majorStep / 5))
            let isMajor = abs(idx.rounded() - idx) < 1e-6 && Int(idx.rounded()) % 5 == 0
            if isMajor == major {
                let t = (v - minValue) / (maxValue - minValue)
                let a = (startAngle + sweep * t) * Double.pi / 180
                let outer = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
                let len = major ? r * 0.14 : r * 0.07
                let inner = CGPoint(x: c.x + cos(a) * (r - len), y: c.y + sin(a) * (r - len))
                p.move(to: outer)
                p.addLine(to: inner)
            }
            v += minorStep
        }
        return p
    }
}

/// 指针：从中心指向 angleDegrees 方向，可动画
struct GaugeNeedleShape: Shape {
    var angleDegrees: Double
    var lengthFraction: CGFloat

    var animatableData: Double {
        get { angleDegrees }
        set { angleDegrees = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let len = r * lengthFraction
        let a = angleDegrees * Double.pi / 180
        let ux = cos(a), uy = sin(a)
        let px = -uy, py = ux
        let halfW: CGFloat = 3.5
        let tip = CGPoint(x: c.x + ux * len, y: c.y + uy * len)
        let base = CGPoint(x: c.x + ux * len * 0.12, y: c.y + uy * len * 0.12)
        let tail = CGPoint(x: c.x - ux * len * 0.14, y: c.y - uy * len * 0.14)
        var p = Path()
        p.move(to: tip)
        p.addLine(to: CGPoint(x: base.x + px * halfW, y: base.y + py * halfW))
        p.addLine(to: tail)
        p.addLine(to: CGPoint(x: base.x - px * halfW, y: base.y - py * halfW))
        p.closeSubpath()
        return p
    }
}

/// 总电压全屏：大数值 + 串数 + 极值摘要
struct TotalVoltageDetailView: View {
    let data: BMSData

    var body: some View {
        HStack(spacing: 24) {
            VStack(spacing: 10) {
                Text(String(format: "%.2f", data.totalVoltage))
                    .font(.metric(58, weight: .semibold))
                    .foregroundColor(Theme.primary)
                Text("V · \(data.cellVoltages.count)S 串联")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 10) {
                DetailStatRow(label: "最高单体", value: data.maxCell.map { String(format: "%.3f V · C%02d", $0.value, $0.index) } ?? "--", color: Theme.primary)
                DetailStatRow(label: "最低单体", value: data.minCell.map { String(format: "%.3f V · C%02d", $0.value, $0.index) } ?? "--", color: Theme.onSurface)
                DetailStatRow(label: "最大压差", value: data.deltaCell.map { String(format: "%.3f V", $0) } ?? "--", color: Theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }
}

/// 功率全屏：功率大数值 + 电压/电流来源换算
struct PowerDetailView: View {
    let data: BMSData

    var body: some View {
        HStack(spacing: 24) {
            VStack(spacing: 10) {
                Text(String(format: "%.1f", abs(data.power)))
                    .font(.metric(58, weight: .semibold))
                    .foregroundColor(data.power >= 0 ? Theme.secondary : Theme.error)
                Text("W · \(data.power >= 0 ? "充电输入" : "放电输出")")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 10) {
                DetailStatRow(label: "总电压 ×", value: String(format: "%.2f V", data.totalVoltage), color: Theme.primaryContainer)
                DetailStatRow(label: "电流 ×", value: String(format: "%+.2f A", data.current), color: Theme.primaryContainer)
                DetailStatRow(label: "等效千瓦", value: String(format: "%.3f kW", abs(data.power) / 1000), color: Theme.onSurface)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }
}

/// SOC 全屏：立体电池容器 + 容量 + 循环次数
struct SOCDetailView: View {
    let data: BMSData

    var body: some View {
        HStack(spacing: 32) {
            BatteryContainer(soc: data.soc)
                .frame(height: 220)

            VStack(spacing: 10) {
                DetailStatRow(label: "荷电状态", value: "\(data.soc) %", color: Theme.secondary)
                DetailStatRow(label: "剩余容量", value: data.remainingAh > 0 ? String(format: "%.1f Ah", data.remainingAh) : "--", color: Theme.onSurface)
                DetailStatRow(label: "满充容量", value: data.fullAh > 0 ? String(format: "%.1f Ah", data.fullAh) : "--", color: Theme.onSurface)
                DetailStatRow(label: "循环次数", value: data.cycleCount > 0 ? "\(data.cycleCount) 次" : "--", color: Theme.primary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 40)
    }
}

/// 立体电池容器（填充随 SOC，带液面呼吸高光）
struct BatteryContainer: View {
    var soc: Int

    private var level: CGFloat { CGFloat(max(0, min(100, soc))) / 100 }

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3)
                .fill(Theme.secondary.opacity(0.8))
                .frame(width: 52, height: 10)
            RoundedRectangle(cornerRadius: 14)
                .stroke(Theme.secondary.opacity(0.6), lineWidth: 2)
                .frame(width: 130)
                .frame(maxHeight: .infinity)
                .background(Theme.surfaceLowest)
                .cornerRadius(14)
                .overlay(
                    GeometryReader { geo in
                        VStack {
                            Spacer(minLength: 0)
                            Rectangle()
                                .fill(Theme.secondary.opacity(0.85))
                                .frame(height: geo.size.height * level)
                                .overlay(
                                    Rectangle()
                                        .fill(Color.white.opacity(0.35))
                                        .frame(height: 2),
                                    alignment: .top
                                )
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .animation(.easeInOut(duration: 0.6), value: soc)
                    }
                )
                .overlay(
                    VStack(spacing: 2) {
                        Text("\(soc)%")
                            .font(.metric(30, weight: .semibold))
                            .foregroundColor(Theme.onSurface)
                        Text("SOC")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(Theme.secondary)
                    }
                )
        }
    }
}

/// 剩余容量全屏：容量计量柱 + 折算
struct CapacityDetailView: View {
    let data: BMSData

    private var pct: Double {
        guard data.fullAh > 0 else { return 0 }
        return min(1, data.remainingAh / data.fullAh)
    }

    var body: some View {
        HStack(spacing: 32) {
            VStack(spacing: 8) {
                GeometryReader { geo in
                    let h = geo.size.height
                    VStack {
                        Spacer(minLength: 0)
                        RoundedRectangle(cornerRadius: 10)
                            .fill(LinearGradient(colors: [Theme.secondary, Theme.secondary.opacity(0.75)],
                                                 startPoint: .bottom, endPoint: .top))
                            .frame(height: h * CGFloat(pct))
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.outlineVariant, lineWidth: 1.5)
                            .background(Theme.surfaceLowest)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .animation(.easeInOut(duration: 0.6), value: data.remainingAh)
                }
                .frame(width: 110)
                Text(data.fullAh > 0 ? String(format: "标称 %.1f Ah", data.fullAh) : "标称 --")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
            }
            .frame(height: 220)

            VStack(spacing: 10) {
                DetailStatRow(label: "剩余容量", value: data.remainingAh > 0 ? String(format: "%.1f Ah", data.remainingAh) : "--", color: Theme.secondary)
                DetailStatRow(label: "容量占比", value: data.fullAh > 0 ? String(format: "%.1f %%", pct * 100) : "--", color: Theme.onSurface)
                DetailStatRow(label: "SOC", value: "\(data.soc) %", color: Theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 40)
    }
}

/// 最高/最低电压 + 最大压差 共用全屏视图（三项入口同一窗口）
struct CellTriadDetailView: View {
    let data: BMSData

    /// 电芯电压展示范围：实际数据向上下各留 50 mV
    private var range: ClosedRange<Double> {
        let vs = data.cellVoltages
        guard !vs.isEmpty else { return 2.8...3.4 }
        return (vs.min()! - 0.05)...(vs.max()! + 0.05)
    }

    var body: some View {
        HStack(spacing: 24) {
            // 三个大值
            VStack(spacing: 14) {
                TriadRow(title: "最高电压", icon: "arrow.up",
                         value: data.maxCell.map { String(format: "%.3f V", $0.value) } ?? "--",
                         sub: data.maxCell.map { "电芯 C\($0.index)" } ?? "",
                         color: Theme.primary)
                TriadRow(title: "最低电压", icon: "arrow.down",
                         value: data.minCell.map { String(format: "%.3f V", $0.value) } ?? "--",
                         sub: data.minCell.map { "电芯 C\($0.index)" } ?? "",
                         color: Theme.onSurface)
                TriadRow(title: "最大压差", icon: "arrow.left.arrow.right",
                         value: data.deltaCell.map { String(format: "%.3f V", $0) } ?? "--",
                         sub: data.deltaCell.map { String(format: "%.0f mV", $0 * 1000) } ?? "",
                         color: Theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 刻度线：最低 — 平均 — 最高 在电压轴上的位置
            VStack(alignment: .leading, spacing: 6) {
                Text("电芯电压分布")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
                GeometryReader { geo in
                    let w = geo.size.width
                    let pos = { (v: Double) -> CGFloat in
                        CGFloat((v - range.lowerBound) / (range.upperBound - range.lowerBound)) * w
                    }
                    ZStack(alignment: .top) {
                        Capsule().fill(Theme.surfaceHighest).frame(height: 6).offset(y: 30)
                        if let maxCell = data.maxCell {
                            VStack(spacing: 2) {
                                Text("最高").font(.system(size: 9, design: .monospaced)).foregroundColor(Theme.primary)
                                Circle().fill(Theme.primary).frame(width: 12, height: 12)
                            }
                            .position(x: pos(maxCell.value), y: 40)
                        }
                        if let minCell = data.minCell {
                            VStack(spacing: 2) {
                                Circle().fill(Theme.onSurface).frame(width: 12, height: 12)
                                Text("最低").font(.system(size: 9, design: .monospaced)).foregroundColor(Theme.onSurface)
                            }
                            .position(x: pos(minCell.value), y: 100)
                        }
                        if let avg = avgCell {
                            VStack(spacing: 2) {
                                Text("平均").font(.system(size: 9, design: .monospaced)).foregroundColor(Theme.onSurfaceVariant)
                                Rectangle().fill(Theme.onSurfaceVariant).frame(width: 2, height: 18)
                            }
                            .position(x: pos(avg), y: 12)
                        }
                    }
                }
                .frame(height: 130)
                HStack {
                    Text(String(format: "%.2f V", range.lowerBound))
                    Spacer()
                    Text(String(format: "%.2f V", range.upperBound))
                }
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(Theme.onSurfaceVariant)

                if let avg = avgCell {
                    DetailStatRow(label: "单体平均", value: String(format: "%.3f V", avg), color: Theme.onSurfaceVariant)
                        .padding(.top, 4)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    private var avgCell: Double? {
        guard !data.cellVoltages.isEmpty else { return nil }
        return data.cellVoltages.reduce(0, +) / Double(data.cellVoltages.count)
    }
}

/// 电池温度全屏：双探头温标 + 温差
struct PackTempDetailView: View {
    let data: BMSData

    private var t1: Double? { data.temps.first }
    private var t2: Double? { data.temps.count > 1 ? data.temps.last : nil }

    var body: some View {
        HStack(spacing: 32) {
            ThermometerBar(temp: data.temps.last)
                .frame(height: 210)

            VStack(spacing: 10) {
                DetailStatRow(label: "探头 1 (T1)", value: t1.map { String(format: "%.1f °C", $0) } ?? "--", color: Theme.onSurface)
                DetailStatRow(label: "探头 2 (T2)", value: t2.map { String(format: "%.1f °C", $0) } ?? "--", color: Theme.tertiaryContainer)
                DetailStatRow(label: "探头温差",
                              value: (t1 != nil && t2 != nil) ? String(format: "%.1f °C", abs(t2! - t1!)) : "--",
                              color: Theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 40)
    }
}

/// 温度计条（0–65 °C 量程，色带渐变 + 水银柱）
struct ThermometerBar: View {
    var temp: Double?
    private let lo = 0.0, hi = 65.0

    private var level: CGFloat {
        guard let t = temp else { return 0 }
        return CGFloat(max(0, min(1, (t - lo) / (hi - lo))))
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let h = geo.size.height
                let barW: CGFloat = 26
                HStack(spacing: 12) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(Theme.surfaceHighest).frame(width: barW)
                        // 底部水银球
                        Circle()
                            .fill(barColor)
                            .frame(width: barW + 10, height: barW + 10)
                            .offset(y: 10)
                        Capsule()
                            .fill(barColor)
                            .frame(width: barW, height: max(0, h * level))
                            .animation(.easeInOut(duration: 0.6), value: temp)
                    }
                    .frame(width: barW + 10)
                    // 刻度文字
                    VStack(alignment: .leading, spacing: 0) {
                        scaleLabel("65 °C 高温保护", Theme.error)
                        Spacer(minLength: 0)
                        scaleLabel("45 °C 高温警告", Theme.tertiaryContainer)
                        Spacer(minLength: 0)
                        scaleLabel(temp.map { String(format: "%.1f °C 实时", $0) } ?? "-- °C", barColor)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        Spacer(minLength: 0)
                        scaleLabel("0 °C 低温禁充", Theme.primaryContainer)
                    }
                    .frame(height: h - barW)
                }
            }
            Text("电池温度探头")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(Theme.onSurfaceVariant)
        }
    }

    private var barColor: Color {
        guard let t = temp else { return Theme.onSurfaceVariant }
        if t >= 45 { return Theme.error }
        if t >= 35 { return Theme.tertiaryContainer }
        return Theme.secondary
    }

    private func scaleLabel(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, design: .monospaced))
            .foregroundColor(color)
    }
}

/// MOS 温度全屏：结温弧形仪表 + 安全裕度
struct MOSTempDetailView: View {
    let data: BMSData
    private let limit = 85.0

    private var fraction: Double {
        max(0, min(1, data.mosTemp / limit))
    }

    var body: some View {
        HStack(spacing: 24) {
            VStack(spacing: 6) {
                ZStack {
                    GaugeArc(fraction: 1)
                        .stroke(Theme.surfaceHighest, style: StrokeStyle(lineWidth: 16, lineCap: .butt))
                    GaugeArc(fraction: fraction)
                        .stroke(data.mosTemp >= 60 ? Theme.error : Theme.tertiaryContainer,
                                style: StrokeStyle(lineWidth: 16, lineCap: .butt))
                    VStack(spacing: 2) {
                        Text(String(format: "%.1f", data.mosTemp))
                            .font(.metric(40, weight: .semibold))
                            .foregroundColor(data.mosTemp >= 60 ? Theme.error : Theme.tertiaryContainer)
                        Text("°C")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(Theme.onSurfaceVariant)
                    }
                    .offset(y: 22)
                }
                .frame(height: 140)
                HStack {
                    Text("25°C").foregroundColor(Theme.onSurfaceVariant)
                    Spacer()
                    Text("85°C 保护").foregroundColor(Theme.error)
                }
                .font(.system(size: 10, design: .monospaced))
            }
            .frame(maxWidth: 320)

            VStack(spacing: 10) {
                DetailStatRow(label: "MOS 实时温度", value: String(format: "%.1f °C", data.mosTemp), color: Theme.tertiaryContainer)
                DetailStatRow(label: "距保护裕度", value: String(format: "%.1f °C", max(0, limit - data.mosTemp)), color: Theme.secondary)
                DetailStatRow(label: "状态", value: data.mosTemp >= 60 ? "偏热" : "正常", color: data.mosTemp >= 60 ? Theme.error : Theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }
}

// MARK: - 小部件

struct DetailStatRow: View {
    var label: String
    var value: String
    var color: Color

    var body: some View {
        VStack(spacing: 3) {
            HStack {
                Text(label)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
                Spacer()
                Text(value)
                    .font(.metric(15, weight: .semibold))
                    .foregroundColor(color)
            }
            Rectangle().fill(Theme.surfaceHighest).frame(height: 1)
        }
    }
}

struct TriadRow: View {
    var title: String
    var icon: String
    var value: String
    var sub: String
    var color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Theme.onSurfaceVariant)
                Text(value)
                    .font(.metric(24, weight: .semibold))
                    .foregroundColor(color)
                if !sub.isEmpty {
                    Text(sub)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(Theme.onSurfaceVariant)
                }
            }
            Spacer()
        }
        .padding(10)
        .background(Theme.surfaceContainer)
        .cornerRadius(10)
    }
}

extension MetricDetail {
    /// 标题 / 图标 / 徽标 元信息
    func meta(_ d: BMSData) -> (icon: String, iconColor: Color, title: String, badge: String, subtitle: String) {
        switch self {
        case .current:
            let state = d.isCharging ? "充电中" : d.isDischarging ? "放电中" : "静置"
            let color = d.isCharging ? Theme.secondary : Theme.error
            return ("arrow.left.arrow.right", color, "电流遥测", state, "本次连接峰值记录 · 2s 轮询")
        case .totalVoltage:
            return ("bolt.fill", Theme.primaryContainer, "总电压", "正常", "\(d.cellVoltages.count)S 串联电池组")
        case .power:
            let dir = d.power >= 0 ? "充电" : "放电"
            return ("speedometer", Theme.primaryContainer, "实时功率", dir, "总电压 × 电流 换算")
        case .soc:
            return ("battery.100", Theme.secondary, "荷电状态 SOC", "\(d.soc)%", "安时积分估算 · \(d.cycleCount) 次循环")
        case .capacity:
            return ("battery.50", Theme.secondary, "剩余容量", d.remainingAh > 0 ? String(format: "%.1f Ah", d.remainingAh) : "--", "满充 \(String(format: "%.1f", d.fullAh)) Ah 标称")
        case .cellTriad:
            return ("waveform.path.ecg", Theme.secondary, "电芯电压极值与压差", "16S", "最高 / 最低 / 压差 联合视图")
        case .packTemp:
            return ("thermometer", Theme.tertiaryContainer, "电池温度", "双探头", "NTC T1 / T2 采集")
        case .mosTemp:
            let hot = d.mosTemp >= 60
            return ("cpu", hot ? Theme.error : Theme.tertiaryContainer, "MOS 温度", hot ? "偏热" : "正常", "功率管结温 · 85°C 保护点")
        }
    }
}
