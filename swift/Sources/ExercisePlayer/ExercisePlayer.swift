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
  private let backdrop: Color?

  /// `mistake` moves the camera to that part of the body. With `wrong` false it stays there and shows the good form.
  /// `backdrop` is one opaque colour behind the exercise, in place of the glow of the `theme`.
  public init(_ exercise: Exercise, sex: ExerciseSex = .male, library: ExerciseLibrary, playing: Bool = true,
              mistake: Exercise.Mistake? = nil, wrong: Bool = true, theme: ExerciseTheme = .softBlue, accent: Color = .red,
              backdrop: Color? = nil) {
    self.exercise = exercise
    self.sex = sex
    self.library = library
    self.playing = playing
    self.mistake = mistake
    self.wrong = wrong
    self.theme = theme
    self.accent = accent
    self.backdrop = backdrop
  }

  public final class Coordinator {
    var shown: String?
  }

  public func makeCoordinator() -> Coordinator { Coordinator() }

  public func makeUIView(context: Context) -> ExercisePlayerView { ExercisePlayerView() }

  public func updateUIView(_ view: ExercisePlayerView, context: Context) {
    let model = "\(exercise.id)-\(sex.rawValue)"
    view.theme = theme
    view.backdrop = backdrop.map { UIColor($0) }
    view.playing = playing
    view.wrong = wrong
    view.mistake = mistake
    if context.coordinator.shown != model {
      context.coordinator.shown = model
      view.load(exercise, sex, from: library, accent: UIColor(accent))
    }
  }
}
