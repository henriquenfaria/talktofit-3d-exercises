import SwiftUI

/// The player for SwiftUI.
///
///     ExercisePlayer(exercise, sex: .female, library: library)
public struct ExercisePlayer: UIViewRepresentable {
  private let exercise: Exercise
  private let sex: ExerciseSex
  private let library: ExerciseLibrary
  private let playing: Bool
  private let mistake: Exercise.Mistake?
  private let wrong: Bool
  private let theme: ExerciseTheme
  private let accent: Color
  private let frame: Int?
  private let side: ExerciseSide?

  /// `mistake` moves the camera to that part of the body. With `wrong` false it stays there and shows the good form.
  /// `frame` is where an exercise starts. It also goes there whenever it changes, best while the player is not `playing`.
  /// `side` is where an exercise is seen from at first.
  public init(_ exercise: Exercise, sex: ExerciseSex = .male, library: ExerciseLibrary, playing: Bool = true,
              mistake: Exercise.Mistake? = nil, wrong: Bool = true, theme: ExerciseTheme = .softBlue, accent: Color = .red,
              frame: Int? = nil, side: ExerciseSide? = nil) {
    self.exercise = exercise
    self.sex = sex
    self.library = library
    self.playing = playing
    self.mistake = mistake
    self.wrong = wrong
    self.theme = theme
    self.accent = accent
    self.frame = frame
    self.side = side
  }

  public final class Coordinator {
    var shown: String?
    var frame: Int?
  }

  public func makeCoordinator() -> Coordinator { Coordinator() }

  public func makeUIView(context: Context) -> ExercisePlayerView { ExercisePlayerView() }

  public func updateUIView(_ view: ExercisePlayerView, context: Context) {
    let model = "\(exercise.id)-\(sex.rawValue)"
    view.theme = theme
    view.playing = playing
    view.wrong = wrong
    view.mistake = mistake
    if context.coordinator.shown != model {
      context.coordinator.shown = model
      view.load(exercise, sex, from: library, accent: UIColor(accent), frame: frame ?? 0, side: side)
    } else if let frame, context.coordinator.frame != frame {
      view.currentFrame = frame
    }
    context.coordinator.frame = frame
  }
}
