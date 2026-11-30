package dev.example.flutteragenticstarter

import android.app.Activity
import android.app.Instrumentation
import android.os.Bundle
import io.flutter.plugin.common.MethodCall
import kotlin.math.abs
import kotlin.math.ceil

/** Device-only model loading and black-tensor execution; no camera data. */
class BanknoteSmokeInstrumentation : Instrumentation() {
    override fun onCreate(arguments: Bundle?) {
        super.onCreate(arguments)
        start()
    }
    override fun onStart() {
        val report = Bundle()
        try {
            report.putString("stage", "preprocessing")
            checkPreprocessing()
            report.putString("preprocessingChecks", "passed")
            report.putString("stage", "model_load")
            val bytes = targetContext.assets.open("best.onnx").use { it.readBytes() }
            BanknoteModel(bytes).use { model ->
                report.putString("stage", "banknote_inference")
                val result = checkedSmoke(model)
                repeat(2) { checkedSmoke(model) }
                val timings = List(10) { checkedSmoke(model)["inferenceMs"] as Double }.sorted()
                report.putString("coldInferenceMs", result["inferenceMs"].toString())
                report.putString("warmupCount", "2")
                report.putString("measuredCount", timings.size.toString())
                report.putString("medianInferenceMs", ((timings[4] + timings[5]) / 2).toString())
                report.putString("p95InferenceMs", timings[ceil(timings.size * 0.95).toInt() - 1].toString())
                report.putString("minInferenceMs", timings.first().toString())
                report.putString("maxInferenceMs", timings.last().toString())
                report.putString("finite", "true")
                report.putString("stage", "zipformer")
                val voiceResult = BanknoteVoiceSmoke.run(targetContext)
                report.putString("zipformerSmoke", voiceResult)
                report.putString("stage", "banknote_after_zipformer")
                checkedSmoke(model)
                report.putString("banknoteAfterZipformer", "passed")
                report.putString("banknoteSmoke", "passed")
                report.putString("inputShape", result["inputShape"].toString())
                report.putString("outputShape", result["outputShape"].toString())
                report.putString("inferenceMs", result["inferenceMs"].toString())
                report.putString("denominationsByClassId", result["denominationsByClassId"].toString())
            }
            report.putString("stage", "complete")
            finish(Activity.RESULT_OK, report)
        } catch (failure: Exception) {
            report.putString("exceptionClass", failure.javaClass.simpleName)
            report.putString("banknoteSmoke", "failed")
            finish(Activity.RESULT_CANCELED, report)
        } catch (_: LinkageError) {
            report.putString("banknoteSmoke", "runtime_link_failed")
            finish(Activity.RESULT_CANCELED, report)
        }
    }

    private fun checkedSmoke(model: BanknoteModel): Map<String, Any> = model.smoke().also {
        check(it["finite"] == true)
        check(it["inputShape"] == listOf(1L, 3L, 640L, 640L))
        check(it["outputShape"] == listOf(1, 13, 8400))
        check((it["inferenceMs"] as Double).isFinite())
    }

    private fun checkPreprocessing() {
        // Non-square4x2 black YUV with row padding and interleaved chroma stride.
        for (rotation in listOf(0, 90, 180, 270)) {
            val arguments = mapOf("width" to 4, "height" to 2, "rotation" to rotation,
                "planes" to listOf(
                    mapOf("bytes" to ByteArray(12) { 16 }, "rowStride" to 6, "pixelStride" to 1),
                    mapOf("bytes" to ByteArray(4) { 128.toByte() }, "rowStride" to 4, "pixelStride" to 2),
                    mapOf("bytes" to ByteArray(4) { 128.toByte() }, "rowStride" to 4, "pixelStride" to 2)))
            val input = BanknoteFrame.from(MethodCall("detect", arguments)).prepare(8)
            val portrait = rotation == 90 || rotation == 270
            check(input.scaledWidth == if (portrait) 4 else 8)
            check(input.scaledHeight == if (portrait) 8 else 4)
            check(input.left == if (portrait) 2 else 0)
            check(input.top == if (portrait) 0 else 2)
            val tensor = input.pixels.array()
            check(tensor.size == 3 * 8 * 8)
            for (channel in 0..2) {
                check(abs(tensor[channel * 64] - 114f / 255f) < 0.0001f)
                check(tensor[channel * 64 + 4 * 8 + 4] == 0f)
            }
        }
    }

}
