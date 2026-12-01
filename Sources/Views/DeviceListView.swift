import SwiftUI

/// 设备扫描与连接管理
struct DeviceListView: View {
    @EnvironmentObject private var bms: BMSService

    var body: some View {
        List {
            Section("连接状态") {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(bms.connectedDeviceName ?? "未连接设备")
                            .font(.system(size: 14, weight: .medium))
                        Text(statusText)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.onSurfaceVariant)
                    }
                    Spacer()
                    if bms.state == .connected {
                        Button("断开", role: .destructive) {
                            if bms.isDemoMode { bms.stopDemo() } else { bms.disconnect() }
                        }
                    } else {
                        Button {
                            if bms.state == .scanning { bms.stopScan() } else { bms.startScan() }
                        } label: {
                            Label(bms.state == .scanning ? "停止" : "扫描",
                                  systemImage: bms.state == .scanning ? "stop.circle" : "dot.radiowaves.left.and.right")
                        }
                    }
                }
                if let err = bms.errorMessage {
                    Text(err).font(.system(size: 11)).foregroundColor(Theme.error)
                }
            }

            Section("演示模式") {
                Button {
                    bms.startDemo()
                } label: {
                    Label("加载模拟数据 (16S LiFePO4)", systemImage: "play.circle")
                }
            }

            Section("发现的设备 (FFE0)") {
                if bms.devices.isEmpty {
                    Text(bms.state == .scanning ? "正在扫描…" : "未发现设备，点击右上角扫描")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.onSurfaceVariant)
                }
                ForEach(bms.devices) { device in
                    Button {
                        bms.connect(device)
                    } label: {
                        HStack {
                            Image(systemName: "memorychip").foregroundColor(Theme.primaryContainer)
                            VStack(alignment: .leading) {
                                Text(device.name).font(.system(size: 14))
                                Text("RSSI \(device.rssi) dBm").font(.system(size: 10)).foregroundColor(Theme.onSurfaceVariant)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(Theme.onSurfaceVariant)
                        }
                    }
                }
            }
        }
        .onAppear {
            if bms.state == .idle { bms.startScan() }
        }
    }

    private var statusText: String {
        var text = bms.state.label
        if let last = bms.data.lastUpdate {
            text += " · 更新 " + DateFormatter.localizedString(from: last, dateStyle: .none, timeStyle: .medium)
        }
        return text
    }
}
