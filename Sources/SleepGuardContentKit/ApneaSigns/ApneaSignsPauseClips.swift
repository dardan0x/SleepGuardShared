public import Foundation
import SleepGuardDesignKit
import SleepStrings
import SwiftUI

/// A recording of one breathing pause, as the sheet lists it.
public struct ApneaPauseClip: Identifiable, Equatable, Sendable {
  /// The clip's file name.
  public let id: String
  /// When the pause began.
  public let start: Date
  /// How long the quiet lasted.
  public let duration: TimeInterval

  public init(id: String, start: Date, duration: TimeInterval) {
    self.id = id
    self.start = start
    self.duration = duration
  }
}

/// "Listen to pauses": a few recordings from nights with many pauses
/// (ADR 0013, F30). One plays at a time; the app plays them.
struct ApneaSignsPauseClips: View {
  let clips: [ApneaPauseClip]
  let playing: String?
  let play: (String) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(Strings.apneaSignsClipsTitle)
        .font(theme.typography.font(size: 17, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
        .accessibilityAddTraits(.isHeader)
      Text(Strings.apneaSignsClipsMessage)
        .font(theme.typography.font(size: 13))
        .foregroundStyle(theme.palette.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
      VStack(spacing: 0) {
        ForEach(clips) { clip in
          ApneaSignsPauseClipRow(clip: clip, isPlaying: clip.id == playing, play: play)
          if clip.id != clips.last?.id {
            Divider().overlay(theme.palette.bgElevated)
          }
        }
      }
    }
    .modifier(ApneaSignsCardBackground())
  }
}

/// One pause: when, how long the quiet lasted, and play or stop.
struct ApneaSignsPauseClipRow: View {
  let clip: ApneaPauseClip
  let isPlaying: Bool
  let play: (String) -> Void
  @Environment(\.theme) private var theme

  private var when: String {
    clip.start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
  }

  private var quiet: String {
    String(
      format: Strings.apneaSignsClipsQuiet,
      Duration.seconds(clip.duration.rounded()).formatted(.units(allowed: [.seconds], width: .abbreviated)))
  }

  var body: some View {
    Button { play(clip.id) } label: {
      HStack(spacing: 14) {
        Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
          .font(.system(size: 30))
          .foregroundStyle(theme.palette.accent)
        VStack(alignment: .leading, spacing: 2) {
          Text(when)
            .font(theme.typography.font(size: 15, weight: .semibold))
            .foregroundStyle(theme.palette.textPrimary)
          Text(quiet)
            .font(theme.typography.font(size: 13))
            .foregroundStyle(theme.palette.textSecondary)
        }
        Spacer(minLength: 0)
      }
      .padding(.vertical, 10)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(when), \(quiet)")
    .accessibilityValue(isPlaying ? Strings.a11yApneaSignsClipsStop : Strings.a11yApneaSignsClipsPlay)
    .accessibilityAddTraits(.isButton)
  }
}
