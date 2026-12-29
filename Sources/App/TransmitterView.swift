import Combine
import RemoteCore
import SwiftUI

/// Visual feedback only. It has no reference to USB, the keyboard or AppModel.
final class ButtonPreview: ObservableObject {
  @Published var hover: TapAction?
  @Published private(set) var pressed: TapAction?
  @Published private(set) var demonstrating = false
  @Published var yaw: Float = MicPose().yaw
  @Published var pitch: Float = MicPose().pitch
  private var task: Task<Void, Never>?
  private var rotation: Task<Void, Never>?

  var highlight: TapAction? { pressed ?? (demonstrating ? nil : hover) }
  var atHome: Bool { yaw == MicPose().yaw && pitch == MicPose().pitch }

  func home() {
    interruptRotation()
    yaw = MicPose().yaw
    pitch = MicPose().pitch
  }

  func interruptRotation() {
    rotation?.cancel()
    rotation = nil
  }

  /// Animate the camera, not the bitmap. Manual dragging takes over immediately.
  func flip(reduced: Bool) {
    let target = atHome ? MicPose(yaw: .pi - 0.6, pitch: -0.38) : MicPose()
    interruptRotation()
    guard !reduced else {
      yaw = target.yaw
      pitch = target.pitch
      return
    }
    let x = yaw
    let y = pitch
    let arc = atan2(sin(target.yaw - x), cos(target.yaw - x))
    rotation = Task { [weak self] in
      let begin = ProcessInfo.processInfo.systemUptime
      while !Task.isCancelled {
        let u = min(1, Float((ProcessInfo.processInfo.systemUptime - begin) / 0.58))
        let amount = u * u * (3 - 2 * u)
        self?.yaw = u == 1 ? target.yaw : x + amount * arc
        self?.pitch = u == 1 ? target.pitch : y + amount * (target.pitch - y)
        if u == 1 { break }
        try? await Task.sleep(for: .milliseconds(16))
      }
    }
  }

  func stop() {
    task?.cancel()
    task = nil
    pressed = nil
    demonstrating = false
  }

  func play(_ actions: [TapAction], demo: Bool = false, reduced: Bool = false) {
    stop()
    guard !actions.isEmpty else { return }
    if demo { home() }
    demonstrating = demo
    task = Task { [weak self] in
      do {
        for (index, action) in actions.enumerated() {
          if index > 0 { try await Task.sleep(for: .milliseconds(540)) }
          let double = action == .undo && !reduced
          for step in 0..<(double ? 2 : 1) {
            try Task.checkCancellation()
            self?.pressed = action
            try await Task.sleep(for: .milliseconds(double ? 200 : demo ? 550 : 360))
            self?.pressed = nil
            if double && step == 0 { try await Task.sleep(for: .milliseconds(140)) }
          }
        }
        self?.demonstrating = false
      } catch { /* stop() cleared the previous visual sequence. */  }
    }
  }

  func pose(connected: Bool, moving: Bool, reduced: Bool) -> MicPose {
    let travel: Float = pressed == nil || reduced ? 0.48 : 1
    var pose = MicPose(yaw: yaw, pitch: pitch)
    pose.connected = connected ? 1 : 0
    pose.samples = moving ? 1 : 2
    if highlight == .dictate { pose.link = travel }
    if highlight == .send || highlight == .undo { pose.power = travel }
    return pose
  }
}

extension MicPose {
  /// Project a switch center with the same rotation and perspective as the Metal camera.
  /// Ignore the far side so a click on the housing never selects a hidden switch.
  func button(at point: CGPoint, size: CGFloat, double: Bool) -> TapAction? {
    guard -sin(yaw) * cos(pitch) > 0.27 else { return nil }
    for (y, action) in [(Float(0.194), TapAction.send), (-0.403, .dictate)] {
      let x = 1.06 * cos(yaw) + 0.01 * sin(yaw)
      let z = -1.06 * sin(yaw) + 0.01 * cos(yaw)
      let dy = cos(pitch) * y - sin(pitch) * z
      let depth = sin(pitch) * y + cos(pitch) * z
      let scale = Float(size) * 9 / (9 - depth) / span
      let u = Float(size) / 2 + (cos(roll) * x - sin(roll) * dy) * scale
      let v = Float(size) / 2 - (sin(roll) * x + cos(roll) * dy) * scale
      if hypot(Float(point.x) - u, Float(point.y) - v) <= 0.245 * scale {
        return action == .send && double ? .undo : action
      }
    }
    return nil
  }
}

struct TransmitterView: View {
  @ObservedObject var feedback: ButtonPreview
  let language: AppLanguage
  let connected: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.displayScale) private var displayScale
  @State private var frame: CGImage?
  @State private var unavailable = false
  @State private var start: (Float, Float)?
  private let size: CGFloat = 296
  private static let poster: CGImage? = {
    guard let url = Bundle.main.url(forResource: "Transmitter", withExtension: "png"),
      let src = CGImageSourceCreateWithURL(url as CFURL, nil)
    else { return nil }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
  }()

  var body: some View {
    let pose = feedback.pose(connected: connected, moving: start != nil, reduced: reduced)
    ZStack(alignment: .topLeading) {
      Ellipse()
        .fill(EllipticalGradient(colors: [.black.opacity(0.76), .black.opacity(0.38), .clear]))
        .frame(width: 206, height: 48)
        .position(x: 158, y: 363.5)
        .allowsHitTesting(false)
      Group {
        if let image = frame ?? Self.poster {
          Image(decorative: image, scale: 2)
            .resizable()
            .interpolation(.high)
        } else {
          Image(systemName: "mic.fill").font(.system(size: 60)).foregroundStyle(Studio.silver)
        }
      }
      .frame(width: size, height: size)
      .contentShape(Rectangle())
      .gesture(drag, isEnabled: !unavailable)
      .simultaneousGesture(tap, isEnabled: !unavailable)
      .accessibilityElement()
      .accessibilityAddTraits(.isImage)
      .accessibilityLabel(language.text("DJI Mic Mini 2S 发射器", "DJI Mic Mini 2S transmitter", ja: "DJI Mic Mini 2S 送信機"))
      .accessibilityValue(language.text("旋转", "Rotation", ja: "回転") + " \(Int(pose.yaw * 180 / .pi))°")
      .accessibilityAdjustableAction { direction in
        guard !unavailable else { return }
        feedback.interruptRotation()
        feedback.yaw += direction == .increment ? 0.35 : -0.35
      }
      .position(x: 146, y: 244)
      .task(id: pose) {
        guard !unavailable else { return }
        let pixels = Int(size * min(2, max(1, displayScale)))
        let rendered = await MicFrames.shared.frame(pose, side: pixels)
        guard !Task.isCancelled else { return }
        if let rendered { frame = rendered } else { unavailable = true }
      }

      if !unavailable {
        let home = feedback.atHome
        Button {
          feedback.flip(reduced: reduced)
        } label: {
          HStack(spacing: 7) {
            Image(systemName: home ? "rotate.3d" : "arrow.counterclockwise")
              .font(.system(size: 15))
            Text(
              home ? language.text("拖动旋转", "Drag to rotate", ja: "ドラッグで回転") : language.text("视角复位", "Reset view", ja: "視点をリセット")
            )
            .font(.system(size: 12, weight: .medium))
          }
          .foregroundStyle(Studio.silver)
          .padding(.horizontal, 10)
          .frame(height: 30)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(
          home
            ? language.text("点击查看背面", "Click to view the back", ja: "クリックで背面を表示")
            : language.text("恢复初始视角", "Restore original view", ja: "初期視点に戻す")
        )
        .accessibilityIdentifier("transmitter.rotate")
        .position(x: 156, y: 409)
      }
    }
    .frame(width: Studio.stageWidth, height: Studio.size.height)
    .clipped()
  }

  private var drag: some Gesture {
    DragGesture(minimumDistance: 3)
      .onChanged { value in
        let origin = start ?? (feedback.yaw, feedback.pitch)
        if start == nil {
          feedback.interruptRotation()
          start = origin
        }
        feedback.yaw = (origin.0 + Float(value.translation.width) * 0.016)
          .truncatingRemainder(dividingBy: .pi * 2)
        feedback.pitch = max(-1.4, min(1.4, origin.1 + Float(value.translation.height) * 0.012))
      }
      .onEnded { _ in start = nil }
  }

  private var tap: some Gesture {
    SpatialTapGesture(count: 2).exclusively(before: SpatialTapGesture()).onEnded { value in
      let pose = feedback.pose(connected: connected, moving: false, reduced: reduced)
      let action: TapAction?
      switch value {
      case .first(let tap): action = pose.button(at: tap.location, size: size, double: true)
      case .second(let tap): action = pose.button(at: tap.location, size: size, double: false)
      }
      if let action { feedback.play([action], reduced: reduced) }
    }
  }
}
