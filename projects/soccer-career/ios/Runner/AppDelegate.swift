import AVFoundation
import Accelerate
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let film = FilmWriter()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FilmWriter") {
      let channel = FlutterMethodChannel(
        name: "soccer_career/film", binaryMessenger: registrar.messenger())
      let film = self.film
      channel.setMethodCallHandler { call, result in film.handle(call, result: result) }
    }
  }
}

/// 記録映像を1枚ずつ受け取って mp4 にする（Dart 側は lib/share/film_writer.dart）。
///
/// 失敗は必ず FlutterError で返す。Dart 側はそれを見て画像を送る。
final class FilmWriter {
  private struct Failure: Error {
    let reason: String
  }

  private let queue = DispatchQueue(label: "soccer_career.film")
  private var writer: AVAssetWriter?
  private var input: AVAssetWriterInput?
  private var adaptor: AVAssetWriterInputPixelBufferAdaptor?
  private var width = 0
  private var height = 0
  private var fps: Int32 = 24
  private var count: Int64 = 0

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let reply: (Any?) -> Void = { value in DispatchQueue.main.async { result(value) } }
    queue.async {
      do {
        switch call.method {
        case "start":
          guard let args = call.arguments as? [String: Any],
            let width = args["width"] as? Int, let height = args["height"] as? Int,
            let fps = args["fps"] as? Int
          else { throw Failure(reason: "arguments") }
          try self.start(width: width, height: height, fps: Int32(fps))
          reply(nil)
        case "frame":
          guard let data = call.arguments as? FlutterStandardTypedData else {
            throw Failure(reason: "arguments")
          }
          try self.append(data.data)
          reply(nil)
        case "finish":
          self.finish(reply)
        case "cancel":
          self.reset()
          reply(nil)
        default:
          reply(FlutterMethodNotImplemented)
        }
      } catch {
        self.reset()
        reply(FlutterError(code: "film", message: "\(error)", details: nil))
      }
    }
  }

  private func start(width: Int, height: Int, fps: Int32) throws {
    reset()
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("career.mp4")
    try? FileManager.default.removeItem(at: url)
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
      ])
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
      ])
    guard writer.canAdd(input) else { throw Failure(reason: "input") }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? Failure(reason: "start") }
    writer.startSession(atSourceTime: .zero)
    self.writer = writer
    self.input = input
    self.adaptor = adaptor
    self.width = width
    self.height = height
    self.fps = fps
    count = 0
  }

  private func append(_ data: Data) throws {
    guard let writer = writer, let input = input, let adaptor = adaptor,
      let pool = adaptor.pixelBufferPool
    else { throw Failure(reason: "not started") }
    guard data.count == width * height * 4 else { throw Failure(reason: "size") }

    // 書き手が追いつくまで待つ。5秒で諦める。
    let limit = Date().addingTimeInterval(5)
    while !input.isReadyForMoreMediaData {
      guard writer.status == .writing, Date() < limit else {
        throw writer.error ?? Failure(reason: "stalled")
      }
      usleep(2000)
    }

    var created: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &created)
    guard let buffer = created else { throw Failure(reason: "buffer") }
    CVPixelBufferLockBaseAddress(buffer, [])
    let copied: Bool = data.withUnsafeBytes { raw in
      guard let from = raw.baseAddress, let to = CVPixelBufferGetBaseAddress(buffer) else {
        return false
      }
      var source = vImage_Buffer(
        data: UnsafeMutableRawPointer(mutating: from),
        height: vImagePixelCount(height), width: vImagePixelCount(width), rowBytes: width * 4)
      var target = vImage_Buffer(
        data: to, height: vImagePixelCount(height), width: vImagePixelCount(width),
        rowBytes: CVPixelBufferGetBytesPerRow(buffer))
      // Flutter は RGBA、書き手は BGRA。
      let map: [UInt8] = [2, 1, 0, 3]
      return vImagePermuteChannels_ARGB8888(
        &source, &target, map, vImage_Flags(kvImageNoFlags)) == kvImageNoError
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    guard copied else { throw Failure(reason: "copy") }
    guard adaptor.append(buffer, withPresentationTime: CMTime(value: count, timescale: fps))
    else { throw writer.error ?? Failure(reason: "append") }
    count += 1
  }

  private func finish(_ reply: @escaping (Any?) -> Void) {
    guard let writer = writer, let input = input else {
      reply(FlutterError(code: "film", message: "not started", details: nil))
      return
    }
    input.markAsFinished()
    writer.endSession(atSourceTime: CMTime(value: count, timescale: fps))
    writer.finishWriting {
      self.queue.async {
        self.clear()
        if writer.status == .completed {
          reply(writer.outputURL.path)
        } else {
          let message = writer.error.map { "\($0)" } ?? "finish"
          reply(FlutterError(code: "film", message: message, details: nil))
        }
      }
    }
  }

  private func reset() {
    if let writer = writer, writer.status == .writing { writer.cancelWriting() }
    clear()
  }

  private func clear() {
    writer = nil
    input = nil
    adaptor = nil
  }
}
