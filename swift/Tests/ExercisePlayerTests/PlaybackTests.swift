import RealityKit
import Testing
import UIKit
@testable import ExercisePlayer

private let library = ExerciseLibrary(folder: URL(filePath: #filePath)
  .deletingLastPathComponent().appending(path: "../../../data").standardizedFileURL)

@Suite @MainActor struct PlaybackTests {
  @Test(arguments: ExerciseSex.allCases)
  func playsEveryExerciseAndMistake(_ sex: ExerciseSex) async throws {
    let texture = try await TextureResource(contentsOf: library.skin(sex), options: .init(semantic: .color))
    let exercises = try library.exercises()
    #expect(exercises.count == 685)
    // GitHub only tries every 20th exercise, which is a lot faster.
    let step = ProcessInfo.processInfo.environment["CI"] == nil ? 1 : 20
    for exercise in stride(from: 0, to: exercises.count, by: step).map({ exercises[$0] }) {
      let assets = try library.assets(for: "\(exercise.id)-\(sex.rawValue)")
      let clip = try ExerciseClip(assets.clip, rig: assets.rig, shading: texture)
      #expect(clip.depth.count == exercise.frames, "\(exercise.id)")
      #expect(clip.body.counts.count == exercise.muscles.count + 1, "\(exercise.id)")
      for mistake in exercise.mistakes {
        #expect(assets.clip.header.guides?[mistake.id] != nil, "\(exercise.id) \(mistake.id)")
      }
      for mode in ["good"] + exercise.mistakes.map(\.id) {
        _ = clip.pose(exercise.frames / 2, weights: [mode: 1])
        #expect(clip.isIntact, "\(exercise.id) \(mode)")
      }
    }
  }

  @Test(.timeLimit(.minutes(1))) func startsAtAFrame() async throws {
    let exercise = try #require(try library.exercises().first { $0.id == "barbell-bench-press" })
    for (frame, expected) in [(0, 0), (30, 30), (9999, exercise.frames - 1)] {
      let player = ExercisePlayerView()
      player.load(exercise, .male, from: library, frame: frame)
      while player.frameCount == 0 { try await Task.sleep(for: .milliseconds(20)) }
      #expect(player.currentFrame == expected)
    }
  }

  @Test(.timeLimit(.minutes(1))) func aFrameWhileLoadingIsForTheNextExercise() async throws {
    let exercises = try library.exercises()
    let player = ExercisePlayerView()
    player.playing = false
    func finish(_ exercise: Exercise) async throws {
      while player.frameCount != exercise.frames { try await Task.sleep(for: .milliseconds(20)) }
    }
    let first = try #require(exercises.first { $0.id == "barbell-bench-press" })
    let next = try #require(exercises.first { $0.frames != first.frames })
    player.load(first, .male, from: library)
    player.currentFrame = 40
    try await finish(first)
    #expect(player.currentFrame == 40)
    // This one was for the exercise that is on the screen.
    player.currentFrame = 50
    player.load(next, .male, from: library)
    #expect(player.currentFrame == 50)
    try await finish(next)
    #expect(player.currentFrame == 0)
  }

  @Test(.timeLimit(.minutes(1))) func startsAtASide() async throws {
    let exercise = try #require(try library.exercises().first { $0.id == "barbell-bench-press" })
    let player = ExercisePlayerView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
    let view = try #require(player.subviews.first as? ARView)
    let camera = try #require(view.scene.anchors.first?.children.first { $0 is PerspectiveCamera })
    player.playing = false
    player.load(exercise, .male, from: library, side: ExerciseSide(yaw: 90))
    while player.frameCount == 0 { try await Task.sleep(for: .milliseconds(20)) }
    #expect(simd_distance(camera.orientation.act([0, 0, 1]), [1, 0, 0]) < 0.001)
  }

  @Test func refusesDamagedClips() {
    #expect(throws: (any Error).self) { try ExerciseAsset(clip: Data("TTF1 but not really a clip".utf8)) }
    #expect(throws: (any Error).self) { try ExerciseAsset(clip: Data()) }
  }
}
