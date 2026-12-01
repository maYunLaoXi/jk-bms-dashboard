import Foundation

/// 解析 0x02 实时状态帧（JK-BD6A20S6PD 硬件版本 V11/V14/V15）
enum JKFrameParser {
    static func parse(_ frame: Data) -> BMSData? {
        let bytes = [UInt8](frame)
        guard bytes.count >= JKProtocol.frameLength,
              bytes[4] == JKProtocol.cellFrameType else { return nil }

        // 校验和：前 299 字节累加和低 8 位
        var checksum: UInt8 = 0
        for i in 0..<(JKProtocol.frameLength - 1) {
            checksum = checksum &+ bytes[i]
        }
        guard checksum == bytes[JKProtocol.frameLength - 1] else { return nil }

        var data = BMSData()

        // 单体电压：偏移 6 起，每串 2 字节 uint16 LE，单位 mV；读到 0 即结束
        var cells = [Double]()
        for i in 0..<24 {
            let mv = readUInt16LE(bytes, offset: 6 + i * 2)
            guard mv > 0 else { break }
            cells.append(Double(mv) / 1000.0)
        }
        data.cellVoltages = cells

        data.totalVoltage = Double(readUInt32LE(bytes, offset: 150)) * 0.001
        data.power = Double(readUInt32LE(bytes, offset: 154)) * 0.001
        data.current = Double(Int32(bitPattern: readUInt32LE(bytes, offset: 158))) * 0.001
        data.mosTemp = Double(Int16(bitPattern: readUInt16LE(bytes, offset: 144))) * 0.1
        data.temps = [
            Double(Int16(bitPattern: readUInt16LE(bytes, offset: 162))) * 0.1,
            Double(Int16(bitPattern: readUInt16LE(bytes, offset: 164))) * 0.1,
        ]
        data.soc = Int(bytes[173])
        // 174: 剩余容量, 178: 标称/总容量（UInt32LE，单位 mAh），182: 循环次数
        let remaining = Double(readUInt32LE(bytes, offset: 174)) * 0.001
        let full = Double(readUInt32LE(bytes, offset: 178)) * 0.001
        if remaining > 0 { data.remainingAh = remaining }
        if full > 0 { data.fullAh = full }
        data.cycleCount = Int(readUInt32LE(bytes, offset: 182))
        return data
    }

    private static func readUInt16LE(_ bytes: [UInt8], offset: Int) -> UInt16 {
        UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
    }

    private static func readUInt32LE(_ bytes: [UInt8], offset: Int) -> UInt32 {
        UInt32(bytes[offset])
            | (UInt32(bytes[offset + 1]) << 8)
            | (UInt32(bytes[offset + 2]) << 16)
            | (UInt32(bytes[offset + 3]) << 24)
    }
}
