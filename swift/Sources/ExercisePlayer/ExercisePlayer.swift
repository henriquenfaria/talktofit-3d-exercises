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
  private let turned: Binding<Bool>?

  /// `mistake` moves the camera to that part of the body. With `wrong` false it stays there and shows the good form.
  /// `turned` becomes true when somebody turns, zooms or stops the exercise away from its first view.
  /// Set it to false to go back.
  public init(_ exercise: Exercise, sex: ExerciseSex = .male, library: ExerciseLibrary, playing: Bool = true,
              mistake: Exercise.Mistake? = nil, wrong: Bool = true, theme: ExerciseTheme = .softBlue, accent: Color = .red,
              turned: Binding<Bool>? = nil) {
    self.exercise = exercise
    self.sex = sex
    self.library = library
    self.playing = playing
    self.mistake = mistake
    self.wrong = wrong
    self.theme = theme
    self.accent = accent
    self.turned = turned
  }

  public final class Coordinator {
    var shown: String?
    var turned = false
  }

  public func makeCoordinator() -> Coordinator { Coordinator() }

  public func makeUIView(context: Context) -> ExercisePlayerView {
    let view = ExercisePlayerView()
    // A new player starts at its first view, whatever the app remembers.
    if turned?.wrappedValue == true { DispatchQueue.main.async { view.onTurned?(false) } }
    return view
  }

  public func updateUIView(_ view: ExercisePlayerView, context: Context) {
    let model = "\(exercise.id)-\(sex.rawValue)"
    view.theme = theme
    view.onTurned = { [shown = context.coordinator] away in
      // The player is on its way back already, so this false does not ask for it again.
      if !away { shown.turned = false }
      turned?.wrappedValue = away
    }
    view.playing = playing
    view.wrong = wrong
    view.mistake = mistake
    if context.coordinator.shown != model {
      context.coordinator.shown = model
      view.load(exercise, sex, from: library, accent: UIColor(accent))
    }
    let away = turned?.wrappedValue ?? false
    if context.coordinator.turned != away {
      context.coordinator.turned = away
      if !away { view.resetView() }
    }
  }
}
