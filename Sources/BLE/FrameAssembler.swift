import Foundation

/// 处理 BLE 20 字节分包：粘包与断包拼接，输出完整 300 字节帧
struct FrameAssembler {
    private var buffer = Data()

    /// 追加收到的分包，返回所有完整帧
    mutating func append(_ chunk: Data) -> [Data] {
        let header = Data(JKProtocol.frameHeader)
        if let range = chunk.range(of: header), range.lowerBound == chunk.startIndex {
            buffer = chunk
        } else {
            buffer.append(chunk)
        }

        var frames = [Data]()
        while buffer.count >= JKProtocol.frameLength {
            frames.append(buffer.prefix(JKProtocol.frameLength))
            buffer.removeFirst(JKProtocol.frameLength)
        }
        return frames
    }

    mutating func reset() { buffer = Data() }
}
