package app.talktofit.exerciseplayer

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.viewinterop.AndroidView

/**
 * The player for Jetpack Compose.
 *
 * [mistake] moves the camera to that part of the body. With [wrong] false it stays there and shows the good form.
 * [frame] is where an exercise starts. It also goes there whenever it changes, best while the player is not [playing].
 * [side] is where an exercise is seen from at first.
 * [muscle] shows only one muscle: 1 is the first one, 0 shows all. Without it, a tap on the body chooses the muscle.
 */
@Composable
fun ExercisePlayer(
    exercise: Exercise,
    library: ExerciseLibrary,
    modifier: Modifier = Modifier,
    sex: ExerciseSex = ExerciseSex.MALE,
    playing: Boolean = true,
    speed: Float = 1f,
    frame: Int? = null,
    mistake: Exercise.Mistake? = null,
    wrong: Boolean = true,
    muscle: Int? = null,
    theme: ExerciseTheme = ExerciseTheme.SOFT_BLUE,
    accent: Color = Color(0xffff5a4e),
    side: ExerciseSide? = null,
    onMuscle: (Int) -> Unit = {},
    onFrame: (Int) -> Unit = {},
    onError: (Exception) -> Unit = {},
) {
    AndroidView(
        factory = { ExercisePlayerView(it).apply { tag = Shown() } },
        // Before Android 12 the view erases all that is drawn behind it, not only its own place.
        modifier = modifier.clipToBounds(),
        update = { view ->
            val shown = view.tag as Shown
            view.onMuscle = onMuscle
            view.onFrame = onFrame
            view.onError = onError
            view.theme = theme
            view.accent = accent.toArgb()
            view.playing = playing
            view.speed = speed
            if (shown.mistake != mistake || shown.wrong != wrong) {
                shown.mistake = mistake
                shown.wrong = wrong
                view.compare(mistake, wrong)
            }
            if (shown.exercise != exercise.id || shown.sex != sex) {
                shown.exercise = exercise.id
                shown.sex = sex
                view.load(exercise, sex, library, frame ?: 0, side)
            } else if (shown.frame != frame) {
                frame?.let(view::seek)
            }
            shown.frame = frame
            if (muscle != null) view.muscle = muscle
        },
    )
}

/** Compose calls the update for every change, but only a new exercise may load. */
private class Shown {
    var exercise: String? = null
    var sex: ExerciseSex? = null
    var mistake: Exercise.Mistake? = null
    var wrong = true
    var frame: Int? = null
}
