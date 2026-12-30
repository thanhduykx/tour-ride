import AVFoundation
import Flutter
import UIKit

final class RadioAudio {
  private let bridge: FlutterMethodChannel
  private let session = AVAudioSession.sharedInstance()
  private let engine = AVAudioEngine()
  private let player = AVAudioPlayerNode()
  private let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true)!
  private var observing = [NSObjectProtocol]()
  private var active = false
  private var queued = 0
  private var generation = 0

  init(messenger: FlutterBinaryMessenger) {
    bridge = FlutterMethodChannel(name: "tour/radio", binaryMessenger: messenger)
    engine.attach(player)
    bridge.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(FlutterMethodNotImplemented); return }
      switch call.method {
      case "enable": self.enable(result)
      case "disable": self.stop(); result(nil)
      case "audio":
        if let bytes = call.arguments as? FlutterStandardTypedData { self.play(bytes.data) }
        result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
    let center = NotificationCenter.default
    observing.append(center.addObserver(forName: AVAudioSession.routeChangeNotification,
                                        object: session, queue: .main) { [weak self] _ in
      guard let self, self.active, !self.hasHeadset else { return }
      self.end()
    })
    observing.append(center.addObserver(forName: AVAudioSession.interruptionNotification,
                                        object: session, queue: .main) { [weak self] note in
      let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
      if kind == AVAudioSession.InterruptionType.began.rawValue { self?.end() }
    })
  }

  deinit {
    observing.forEach { NotificationCenter.default.removeObserver($0) }
  }

  private var hasHeadset: Bool {
    let route = session.currentRoute
    return route.inputs.contains { $0.portType == .bluetoothHFP } &&
      route.outputs.contains { $0.portType == .bluetoothHFP || $0.portType == .bluetoothLE }
  }

  private func enable(_ result: @escaping FlutterResult) {
    if active { result(true); return }
    let request = generation
    session.requestRecordPermission { [weak self] allowed in
      DispatchQueue.main.async {
        guard let self, self.generation == request, UIApplication.shared.applicationState == .active else {
          result(FlutterError(code: "cancelled", message: "Mở Tour để bật bộ đàm.", details: nil))
          return
        }
        guard allowed else {
          result(FlutterError(code: "mic", message: "Cấp quyền mic cho Tour.", details: nil))
          return
        }
        do {
          try self.session.setCategory(.playAndRecord, mode: .voiceChat, options: [.allowBluetooth, .mixWithOthers])
          try self.session.setActive(true)
          if let headset = self.session.availableInputs?.first(where: { $0.portType == .bluetoothHFP }) {
            try self.session.setPreferredInput(headset)
          }
          self.checkRoute(request, attempts: 16, result: result)
        } catch {
          self.stop()
          result(FlutterError(code: "audio", message: "Không mở được âm thanh Bluetooth.", details: nil))
        }
      }
    }
  }

  private func checkRoute(_ request: Int, attempts: Int, result: @escaping FlutterResult) {
    guard request == generation else {
      result(FlutterError(code: "cancelled", message: "Đã dừng bộ đàm.", details: nil))
      return
    }
    if hasHeadset {
      do {
        engine.connect(player, to: engine.mainMixerNode, format: nil)
        try engine.start()
        player.play()
        active = true
        result(true)
        return
      } catch { /* Surface a single audio error below. */ }
    } else if attempts > 0 {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
        self.checkRoute(request, attempts: attempts - 1, result: result)
      }
      return
    }
    stop()
    result(FlutterError(code: "headset", message: "Cần tai nghe Bluetooth hỗ trợ thoại và mic.", details: nil))
  }

  private func play(_ data: Data) {
    guard active, hasHeadset, queued < 8, data.count > 0, data.count <= 960, data.count % 2 == 0,
          let source = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(data.count / 2)),
          let samples = source.int16ChannelData?[0] else { return }
    source.frameLength = source.frameCapacity
    _ = data.copyBytes(to: UnsafeMutableBufferPointer(start: samples, count: data.count / 2))
    let targetFormat = player.outputFormat(forBus: 0)
    guard targetFormat.sampleRate > 0, let converter = AVAudioConverter(from: format, to: targetFormat),
          let output = AVAudioPCMBuffer(pcmFormat: targetFormat,
              frameCapacity: AVAudioFrameCount(ceil(Double(source.frameLength) * targetFormat.sampleRate / 16000)) + 32) else { return }
    var provided = false
    var error: NSError?
    converter.convert(to: output, error: &error) { _, status in
      status.pointee = provided ? .endOfStream : .haveData
      if provided { return nil }
      provided = true
      return source
    }
    guard error == nil, output.frameLength > 0 else { return }
    queued += 1
    let request = generation
    player.scheduleBuffer(output, completionCallbackType: .dataPlayedBack) { [weak self] _ in
      DispatchQueue.main.async {
        guard let self, self.generation == request else { return }
        self.queued -= 1
      }
    }
  }

  private func end() {
    guard active else { return }
    stop()
    bridge.invokeMethod("ended", arguments: nil)
  }

  private func stop() {
    generation += 1
    active = false
    player.stop()
    engine.stop()
    engine.disconnectNodeOutput(player)
    queued = 0
    try? session.setPreferredInput(nil)
    try? session.setActive(false, options: .notifyOthersOnDeactivation)
    try? session.setCategory(.playback)
  }
}
