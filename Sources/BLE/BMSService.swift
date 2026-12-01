import Combine
import CoreBluetooth
import Foundation

enum ConnectionState: String {
    case idle, scanning, connecting, connected, disconnected, failed

    var label: String {
        switch self {
        case .idle: return "未连接"
        case .scanning: return "扫描中"
        case .connecting: return "连接中"
        case .connected: return "在线"
        case .disconnected: return "已断开"
        case .failed: return "连接失败"
        }
    }
}

struct DiscoveredDevice: Identifiable, Equatable {
    let id: UUID
    var name: String
    var rssi: Int
}

/// BMS 数据源：CoreBluetooth 实机连接 + 模拟数据（演示模式）
final class BMSService: NSObject, ObservableObject {
    @Published var state: ConnectionState = .idle
    @Published var data = BMSData()
    @Published var devices: [DiscoveredDevice] = []
    @Published var connectedDeviceName: String?
    @Published var errorMessage: String?
    /// 本次连接记录的最大充电电流 (A)
    @Published var maxChargeCurrent: Double = 0
    /// 本次连接记录的最大放电电流 (A)
    @Published var maxDischargeCurrent: Double = 0

    var isDemoMode = false

    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var characteristic: CBCharacteristic?
    private var assembler = FrameAssembler()
    private var pollTimer: Timer?

    // MARK: - 公共接口

    func startScan() {
        devices = []
        state = .scanning
        if central == nil {
            central = CBCentralManager(delegate: self, queue: nil)
        } else if central!.state == .poweredOn {
            central!.scanForPeripherals(withServices: [JKProtocol.serviceUUID], options: nil)
        }
    }

    func stopScan() {
        central?.stopScan()
        if state == .scanning { state = .idle }
    }

    func connect(_ device: DiscoveredDevice) {
        if let old = peripheral { old.delegate = nil }
        stopPolling()
        assembler.reset()
        resetPeaks()
        state = .connecting
        connectedDeviceName = device.name
        guard let p = central?.retrievePeripherals(withIdentifiers: [device.id]).first else {
            errorMessage = "无法恢复该设备"
            state = .failed
            return
        }
        peripheral = p
        p.delegate = self
        central?.connect(p, options: nil)
    }

    func disconnect() {
        if let p = peripheral {
            central?.cancelPeripheralConnection(p)
        }
        stopPolling()
        state = .disconnected
        connectedDeviceName = nil
    }

    /// 演示模式：不连接蓝牙，使用模拟数据
    func startDemo() {
        isDemoMode = true
        state = .connected
        connectedDeviceName = "演示模式 (16S LiFePO4)"
        resetPeaks()
        startPolling()
    }

    func stopDemo() {
        isDemoMode = false
        stopPolling()
        state = .idle
    }

    // MARK: - 轮询

    private func startPolling() {
        stopPolling()
        pollTimer = Timer.scheduledTimer(withTimeInterval: JKProtocol.pollInterval, repeats: true) { [weak self] _ in
            self?.pollOnce()
        }
        pollOnce()
    }

    private func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    /// 重新连接时清零峰值记录
    private func resetPeaks() {
        maxChargeCurrent = 0
        maxDischargeCurrent = 0
    }

    /// 记录本次连接的充放电峰值
    private func recordPeaks() {
        let c = data.current
        if c > maxChargeCurrent { maxChargeCurrent = c }
        if -c > maxDischargeCurrent { maxDischargeCurrent = -c }
    }

    private func pollOnce() {
        if isDemoMode {
            data = MockDataProvider.next(previous: data)
            recordPeaks()
            return
        }
        guard let characteristic else { return }
        peripheral?.writeValue(JKProtocol.cmdCellInfo, for: characteristic, type: .withoutResponse)
    }
}

// MARK: - CBCentralManagerDelegate

extension BMSService: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn && state == .scanning {
            central.scanForPeripherals(withServices: [JKProtocol.serviceUUID], options: nil)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = peripheral.name
            ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? "未知设备"
        let device = DiscoveredDevice(id: peripheral.identifier, name: name, rssi: RSSI.intValue)
        if let i = devices.firstIndex(where: { $0.id == device.id }) {
            devices[i] = device
        } else {
            devices.append(device)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([JKProtocol.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        errorMessage = error?.localizedDescription ?? "连接失败"
        state = .failed
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        stopPolling()
        characteristic = nil
        state = .disconnected
        connectedDeviceName = nil
    }
}

// MARK: - CBPeripheralDelegate

extension BMSService: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == JKProtocol.serviceUUID }) else {
            errorMessage = "未找到 FFE0 服务，请检查设备型号"
            state = .failed
            return
        }
        peripheral.discoverCharacteristics([JKProtocol.characteristicUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let ch = service.characteristics?.first(where: { $0.uuid == JKProtocol.characteristicUUID }) else {
            errorMessage = "未找到 FFE1 特征值，请检查设备型号"
            state = .failed
            return
        }
        characteristic = ch
        peripheral.setNotifyValue(true, for: ch)
        // 协议握手：先请求一次设备信息激活数据流
        peripheral.writeValue(JKProtocol.cmdDeviceInfo, for: ch, type: .withoutResponse)
        state = .connected
        startPolling()
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let chunk = characteristic.value else { return }
        for frame in assembler.append(chunk) {
            if let parsed = JKFrameParser.parse(frame) {
                var d = parsed
                d.frameCount = data.frameCount + 1
                d.lastUpdate = Date()
                data = d
                recordPeaks()
            }
        }
    }
}
