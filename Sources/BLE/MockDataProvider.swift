import Foundation

/// 演示模式模拟数据（16S 磷酸铁锂，参考设计稿数值）
enum MockDataProvider {
    private static let baseCells: [Double] = [
        3.304, 3.306, 3.301, 3.312, 3.305, 3.298, 3.303, 3.308,
        3.302, 3.307, 3.304, 3.300, 3.309, 3.305, 3.302, 3.306,
    ]

    static func next(previous: BMSData) -> BMSData {
        var d = previous
        let jitter = { Double.random(in: -0.002...0.002) }
        d.cellVoltages = baseCells.map { min(3.65, max(2.8, $0 + jitter())) }
        d.current = Double.random(in: -13.0...(-11.8))   // 放电中
        d.totalVoltage = d.cellVoltages.reduce(0, +)
        d.power = abs(d.totalVoltage * d.current)
        d.mosTemp = 34.2 + Double.random(in: -0.5...0.5)
        d.temps = [28.5 + Double.random(in: -0.3...0.3), 28.1 + Double.random(in: -0.3...0.3)]
        d.soc = 84
        d.remainingAh = 25.2
        d.fullAh = 30.0
        d.cycleCount = 128
        d.frameCount += 1
        d.lastUpdate = Date()
        return d
    }
}
