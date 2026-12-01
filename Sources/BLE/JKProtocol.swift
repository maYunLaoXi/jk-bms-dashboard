import CoreBluetooth
import Foundation

/// 极空经典 BLE 协议常量（参考 syssi/esphome-jk-bms 与实测 demo）
enum JKProtocol {
    static let serviceUUID = CBUUID(string: "FFE0")
    static let characteristicUUID = CBUUID(string: "FFE1")

    /// 请求指令帧
    static let cmdDeviceInfo = Data(hex: "AA5590EB97000000000000000000000000000011")
    static let cmdCellInfo = Data(hex: "AA5590EB96000000000000000000000000000010")

    /// 响应帧头 55 AA EB 90
    static let frameHeader: [UInt8] = [0x55, 0xAA, 0xEB, 0x90]
    /// 完整数据帧长度（字节）
    static let frameLength = 300
    /// 0x02 = 实时电芯与状态数据帧
    static let cellFrameType: UInt8 = 0x02
    /// 轮询间隔
    static let pollInterval: TimeInterval = 2.0
}

extension Data {
    init(hex: String) {
        var bytes = [UInt8]()
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            bytes.append(UInt8(hex[index..<next], radix: 16) ?? 0)
            index = next
        }
        self.init(bytes)
    }
}
