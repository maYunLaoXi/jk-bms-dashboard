import Foundation

/// 极空 BMS 实时状态数据（0x02 帧）
struct BMSData: Equatable {
    var cellVoltages: [Double] = []   // 单体电压 (V)
    var totalVoltage: Double = 0      // 总电压 (V)
    var power: Double = 0             // 功率 (W)
    var current: Double = 0           // 电流 (A, 正充负放)
    var mosTemp: Double = 0           // MOS 温度 (°C)
    var temps: [Double] = []          // 电池温度 (°C)
    var soc: Int = 0                  // 剩余电量 (%)
    var remainingAh: Double = 0       // 剩余容量 (Ah)
    var fullAh: Double = 0            // 标称总容量 (Ah)
    var cycleCount: Int = 0           // 循环次数
    var frameCount: Int = 0
    var lastUpdate: Date?

    var minCell: (index: Int, value: Double)? {
        guard !cellVoltages.isEmpty else { return nil }
        let m = cellVoltages.min()!
        return (cellVoltages.firstIndex(of: m)! + 1, m)
    }

    var maxCell: (index: Int, value: Double)? {
        guard !cellVoltages.isEmpty else { return nil }
        let m = cellVoltages.max()!
        return (cellVoltages.firstIndex(of: m)! + 1, m)
    }

    /// 最大单体压差 (V)
    var deltaCell: Double? {
        guard let minCell, let maxCell else { return nil }
        return maxCell.value - minCell.value
    }

    /// 是否在充电（电流为正）
    var isCharging: Bool { current > 0.05 }
    var isDischarging: Bool { current < -0.05 }

    var powerText: String {
        String(format: "%.1f W", abs(power))
    }
}
