package dev.example.flutteragenticstarter

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.FileNotFoundException
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/** Evaluation-only channel; a single request owns inference and its buffers. */
internal class BanknoteChannel(context: Context, messenger: BinaryMessenger) {
    private val applicationContext = context.applicationContext
    private val channel = MethodChannel(messenger, "seemate/banknote")
    private val worker = Executors.newSingleThreadExecutor()
    private val busy = AtomicBoolean(false)
    @Volatile private var closed = false
    private var model: BanknoteModel? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when {
                closed -> result.error("disposed", null, null)
                call.method == "dispose" -> worker.execute {
                    try {
                        releaseModel()
                        result.success(null)
                    } catch (_: Exception) {
                        result.error("inference_failed", null, null)
                    }
                }
                call.method != "detect" && call.method != "smoke" -> result.notImplemented()
                !busy.compareAndSet(false, true) -> result.error("busy", null, null)
                else -> worker.execute {
                    try {
                        val threshold = call.argument<Double>("confidenceThreshold") ?: 0.75
                        require(threshold.isFinite() && threshold in 0.0..1.0)
                        val input = if (call.method == "detect") BanknoteFrame.from(call) else null
                        val detector = model ?: loadModel().also { model = it }
                        val output = if (input == null) detector.smoke() else
                            detector.detect(input.prepare(detector.inputSize), threshold.toFloat())
                        if (closed) result.error("disposed", null, null) else result.success(output)
                    } catch (_: FileNotFoundException) {
                        result.error("model_unavailable", null, null)
                    } catch (_: BanknoteModelException) {
                        result.error("model_init_failed", null, null)
                    } catch (_: IllegalArgumentException) {
                        result.error("unsupported_input", null, null)
                    } catch (_: Exception) {
                        result.error("inference_failed", null, null)
                    } catch (_: LinkageError) {
                        result.error("model_init_failed", null, null)
                    } finally { busy.set(false) }
                }
            }
        }
    }

    private fun loadModel(): BanknoteModel {
        val bytes = applicationContext.assets.open("best.onnx").use { it.readBytes() }
        return try { BanknoteModel(bytes) } catch (_: Exception) {
            throw BanknoteModelException()
        }
    }
    private fun releaseModel() {
        try { model?.close() } finally { model = null }
    }
    fun close() {
        if (closed) return
        closed = true
        channel.setMethodCallHandler(null)
        worker.execute {
            try { releaseModel() } catch (_: Exception) {
                // Engine is detaching; no callback or image content to retain.
            }
        }
        worker.shutdown()
    }
}

internal class BanknoteModelException : Exception()
