package app.talktofit.exerciseplayer

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.io.IOException
import kotlin.math.abs

private val library = ExerciseLibrary(File("../../data"))

private fun skin(id: String, sex: ExerciseSex) = library.files(id, sex).let { Skin(it.clip, it.rig) }

class PlaybackTest {
    @Test
    fun playsEveryExerciseAndMistakeMale() = playEverything(ExerciseSex.MALE)

    @Test
    fun playsEveryExerciseAndMistakeFemale() = playEverything(ExerciseSex.FEMALE)

    private fun playEverything(sex: ExerciseSex) {
        val exercises = library.exercises()
        assertEquals(685, exercises.size)
        // GitHub only tries every 20th exercise, which is a lot faster.
        val step = if (System.getenv("CI") == null) 1 else 20
        val problems = exercises.filterIndexed { i, _ -> i % step == 0 }.parallelStream().map { exercise ->
            runCatching {
                val skin = skin(exercise.id, sex)
                check(skin.frames == exercise.frames && skin.header.fps == exercise.fps) { "has another length than the catalog" }
                check(skin.header.counts.size == exercise.muscles.size + 1) { "has other muscles than the catalog" }
                check(skin.jointCount <= Shaders.MAX_JOINTS) { "has too many joints" }
                for (mistake in exercise.mistakes) {
                    check(mistake.id in skin.modes) { "cannot show ${mistake.id}" }
                    check(mistake.id in skin.header.guides) { "has no view for ${mistake.id}" }
                }
                for (mode in listOf("good") + exercise.mistakes.map { it.id }) {
                    skin.pose(skin.frames / 2, mapOf(mode to 1f))
                    skin.bend()
                    check((skin.points + skin.ends + skin.places).all { abs(it) < 6 }) { "falls apart in $mode" }
                }
            }.exceptionOrNull()?.let { "${exercise.id}: $it" }.orEmpty()
        }.filter(String::isNotEmpty).toList()
        assertEquals(emptyList<String>(), problems)
    }

    @Test
    fun keepsTheBodyTogetherWhileItChangesForm() {
        val skin = skin("barbell-bench-press", ExerciseSex.MALE)
        skin.pose(20)
        skin.bend()
        val good = skin.points.copyOf()
        skin.pose(20, mapOf("good" to 0.999f, "flare" to 0.001f))
        skin.bend()
        val step = good.indices.maxOf { abs(good[it] - skin.points[it]) }
        assertTrue("$step", step > 0 && step < 0.002f)
    }

    @Test
    fun paintsOnlyTheChosenMuscle() {
        val skin = skin("barbell-bench-press", ExerciseSex.MALE)
        val all = paintMuscles(skin, listOf(0.8f, 0.4f, 0.4f)).sum()
        val chest = paintMuscles(skin, listOf(0.8f, 0.4f, 0.4f), 1).sum()
        assertTrue(chest > 0 && chest < all)
        assertEquals(0f, paintMuscles(skin, listOf(0f, 0f, 0f)).sum())
    }

    @Test
    fun findsTheMuscleInTheMiddleOfTheChest() {
        val skin = skin("barbell-bench-press", ExerciseSex.MALE)
        skin.pose(0)
        skin.bend()
        val chest = 3 * skin.triangles[skin.header.counts[0]]
        val above = floatArrayOf(skin.points[chest], 5f, skin.points[chest + 2])
        assertTrue(skin.hit(above, floatArrayOf(0f, -1f, 0f)) > 0)
        assertEquals(0, skin.hit(above, floatArrayOf(0f, 1f, 0f)))
    }

    @Test
    fun goesToAMistakeAndBack() {
        val exercise = library.exercises().first { it.id == "barbell-bench-press" }
        val playback = Playback().apply { show(skin(exercise.id, ExerciseSex.MALE)) }
        fun wait() = repeat(60) { playback.tick(1 / 60f) }
        playback.camera.place(1f)
        val far = playback.camera.distance
        playback.compare(exercise.mistakes.first { it.id == "flare" }, wrong = true)
        wait()
        assertEquals(mapOf("flare" to 1f), playback.weights)
        playback.camera.place(1f)
        assertTrue(playback.camera.distance < far)
        playback.compare(null, wrong = true)
        wait()
        assertEquals(GOOD, playback.weights)
        playback.playing = false
        val frame = playback.frame
        wait()
        assertEquals(frame, playback.frame)
        assertTrue(!playback.active)
    }

    @Test
    fun startsAtAFrameAndASide() {
        val skin = skin("barbell-bench-press", ExerciseSex.MALE)
        val playback = Playback()
        fun load(frame: Int, side: ExerciseSide?) {
            playback.expect(frame)
            playback.show(skin, side)
        }
        load(30, ExerciseSide(yaw = 90f))
        fun direction() = playback.camera.run {
            place(1f)
            direction.copyOf()
        }
        assertEquals(30, playback.frame)
        assertArrayEquals(floatArrayOf(1f, 0f, 0f), direction(), 0.001f)
        load(9999, ExerciseSide(yaw = 0f, pitch = 90f))
        assertEquals(skin.frames - 1, playback.frame)
        assertEquals(1f, direction()[1], 0.001f)
        load(0, null)
        assertEquals(0, playback.frame)
        assertTrue(direction()[1] < 0.9f)
    }

    @Test
    fun aSeekWhileLoadingIsForTheNextExercise() {
        val skin = skin("barbell-bench-press", ExerciseSex.MALE)
        val playback = Playback().apply { playing = false }
        playback.expect(0)
        playback.seek(40)
        playback.show(skin)
        assertEquals(40, playback.frame)

        // A seek from before the load was for the exercise that is on the screen, and so is one after a failed load.
        playback.seek(50)
        playback.expect(0)
        assertEquals(50, playback.frame)
        playback.expect(null)
        playback.seek(20)
        assertEquals(20, playback.frame)
        playback.show(skin)
        assertEquals(0, playback.frame)
    }

    @Test
    fun comesBackFromAMistakeToTheChosenSide() {
        val exercise = library.exercises().first { it.id == "barbell-bench-press" }
        val playback = Playback().apply {
            playing = false
            show(skin(exercise.id, ExerciseSex.MALE), ExerciseSide(yaw = 90f))
        }
        fun eye(): List<Float> {
            playback.camera.place(1f)
            return playback.camera.eye.toList()
        }
        val first = eye()
        playback.compare(exercise.mistakes.first { it.id == "flare" }, wrong = true)
        repeat(60) { playback.tick(1 / 60f) }
        assertTrue(first != eye())
        playback.compare(null, wrong = true)
        repeat(60) { playback.tick(1 / 60f) }
        eye().forEachIndexed { i, value -> assertEquals(first[i], value, 0.01f) }
    }

    @Test
    fun refusesDamagedClips() {
        assertThrows(IOException::class.java) { Asset.clip("TTF1 but not really a clip".toByteArray()) }
        assertThrows(IOException::class.java) { Asset.clip(ByteArray(0)) }
    }
}
