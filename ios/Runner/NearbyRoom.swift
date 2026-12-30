import CoreBluetooth
import Flutter
import Foundation
import NearbyConnections

final class NearbyRoom: NSObject, CBCentralManagerDelegate, AdvertiserDelegate, DiscovererDelegate, ConnectionManagerDelegate {
  private let bridge: FlutterMethodChannel
  private var bluetooth: CBCentralManager?
  private var permission: FlutterResult?
  private var manager: ConnectionManager?
  private var advertiser: Advertiser?
  private var discoverer: Discoverer?
  private var label = Data()
  private var pending = Set<EndpointID>()
  private var active = Set<EndpointID>()
  private var sends = 0
  private let media: Set<Medium> = [.ble, .wifiLAN, .wifiHotspot]

  init(messenger: FlutterBinaryMessenger) {
    bridge = FlutterMethodChannel(name: "tour/nearby", binaryMessenger: messenger)
    super.init()
    bridge.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(FlutterMethodNotImplemented); return }
      self.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "permissions":
      if let bluetooth, bluetooth.state != .unknown && bluetooth.state != .resetting {
        result(bluetooth.state == .poweredOn)
      } else if permission == nil {
        permission = result
        bluetooth = CBCentralManager(delegate: self, queue: .main)
      } else {
        result(false)
      }
    case "start":
      guard let name = args?["label"] as? String, name.range(of: "^Tour-[a-f0-9]{16}$", options: .regularExpression) != nil,
            bluetooth?.state == .poweredOn else {
        result(FlutterError(code: "nearby", message: "Bật Bluetooth và cấp quyền Mạng cục bộ.", details: nil))
        return
      }
      stop()
      label = Data(name.utf8)
      let room = ConnectionManager(serviceID: "vn.tour.tour_ride.intercom.v1", strategy: .star)
      manager = room
      room.delegate = self
      let started: (Error?) -> Void = { [weak self, weak room] error in
        DispatchQueue.main.async {
          guard let self, let room, self.manager === room, error != nil else { return }
          self.bridge.invokeMethod("lost", arguments: nil)
        }
      }
      if args?["host"] as? Bool == true {
        let publisher = Advertiser(connectionManager: room)
        advertiser = publisher
        publisher.delegate = self
        publisher.startAdvertising(using: label, mediums: media, completionHandler: started)
      } else {
        let finder = Discoverer(connectionManager: room)
        discoverer = finder
        finder.delegate = self
        finder.startDiscovery(mediums: media, completionHandler: started)
      }
      result(nil)
    case "frame":
      if let bytes = args?["bytes"] as? FlutterStandardTypedData, (39...988).contains(bytes.data.count),
         let room = manager, sends < 16 {
        let excluded = args?["except"] as? String
        let targets = active.filter { $0 != excluded }
        if !targets.isEmpty {
          sends += 1
          _ = room.send(bytes.data, to: Array(targets)) { [weak self, weak room] _ in
            DispatchQueue.main.async {
              guard let self, let room, self.manager === room else { return }
              self.sends -= 1
            }
          }
        }
      }
      result(nil)
    case "stop":
      stop()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func stop() {
    let room = manager
    manager = nil
    room?.delegate = nil
    advertiser?.delegate = nil
    discoverer?.delegate = nil
    advertiser = nil
    discoverer = nil
    for endpoint in active.union(pending) { room?.disconnect(from: endpoint) }
    pending.removeAll()
    active.removeAll()
    sends = 0
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    guard central.state != .unknown && central.state != .resetting else { return }
    permission?(central.state == .poweredOn)
    permission = nil
    if central.state != .poweredOn, manager != nil {
      stop()
      bridge.invokeMethod("lost", arguments: nil)
    }
  }

  func discoverer(_ discoverer: Discoverer, didFind endpointID: EndpointID, with context: Data) {
    guard discoverer === self.discoverer, context == label, pending.isEmpty, active.isEmpty else { return }
    pending.insert(endpointID)
    discoverer.requestConnection(to: endpointID, using: label, mediums: media) { [weak self, weak discoverer] error in
      DispatchQueue.main.async {
        guard let self, let discoverer, self.discoverer === discoverer, error != nil else { return }
        self.bridge.invokeMethod("lost", arguments: nil)
      }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self, weak discoverer] in
      guard let self, let discoverer, self.discoverer === discoverer, self.pending.contains(endpointID) else { return }
      self.bridge.invokeMethod("lost", arguments: nil)
    }
  }

  func discoverer(_ discoverer: Discoverer, didLose endpointID: EndpointID) {}

  func advertiser(_ advertiser: Advertiser, didReceiveConnectionRequestFrom endpointID: EndpointID,
                  with context: Data, connectionRequestHandler: @escaping (Bool) -> Void) {
    guard advertiser === self.advertiser, context == label, active.count + pending.count < 11 else {
      connectionRequestHandler(false)
      return
    }
    pending.insert(endpointID)
    connectionRequestHandler(true)
  }

  func connectionManager(_ manager: ConnectionManager, didReceive verificationCode: String,
                         from endpointID: EndpointID, verificationHandler: @escaping (Bool) -> Void) {
    verificationHandler(manager === self.manager && pending.contains(endpointID))
  }

  func connectionManager(_ manager: ConnectionManager, didChangeTo state: ConnectionState, for endpointID: EndpointID) {
    guard manager === self.manager else { return }
    switch state {
    case .connecting: break
    case .connected:
      guard pending.remove(endpointID) != nil else { manager.disconnect(from: endpointID); return }
      active.insert(endpointID)
      discoverer?.stopDiscovery()
      bridge.invokeMethod("up", arguments: endpointID)
    case .disconnected, .rejected:
      let waiting = pending.remove(endpointID) != nil
      let attached = active.remove(endpointID) != nil
      if attached { bridge.invokeMethod("down", arguments: endpointID) }
      if discoverer != nil && (waiting || attached) { bridge.invokeMethod("lost", arguments: nil) }
    }
  }

  func connectionManager(_ manager: ConnectionManager, didReceive data: Data, withID payloadID: PayloadID,
                         from endpointID: EndpointID) {
    guard manager === self.manager, active.contains(endpointID), (39...988).contains(data.count) else { return }
    bridge.invokeMethod("frame", arguments: ["from": endpointID, "bytes": FlutterStandardTypedData(bytes: data)])
  }

  func connectionManager(_ manager: ConnectionManager, didReceive stream: InputStream, withID payloadID: PayloadID,
                         from endpointID: EndpointID, cancellationToken token: CancellationToken) { token.cancel() }

  func connectionManager(_ manager: ConnectionManager, didStartReceivingResourceWithID payloadID: PayloadID,
                         from endpointID: EndpointID, at localURL: URL, withName name: String,
                         cancellationToken token: CancellationToken) { token.cancel() }

  func connectionManager(_ manager: ConnectionManager, didReceiveTransferUpdate update: TransferUpdate,
                         from endpointID: EndpointID, forPayload payloadID: PayloadID) {}
}
