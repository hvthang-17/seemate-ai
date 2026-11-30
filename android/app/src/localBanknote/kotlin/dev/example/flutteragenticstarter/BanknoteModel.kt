package dev.example.flutteragenticstarter

import ai.onnxruntime.OnnxJavaType
import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import ai.onnxruntime.TensorInfo
import java.nio.FloatBuffer
import java.security.MessageDigest
import kotlin.math.max
import kotlin.math.min

/** Pinned best.onnx contract; fail closed if artifact/tensors do not match audit. */
internal class BanknoteModel(bytes: ByteArray) : AutoCloseable {
    val inputSize = 640
    private val environment = OrtEnvironment.getEnvironment()
    private val session: OrtSession
    private val inputShape = longArrayOf(1, 3, inputSize.toLong(), inputSize.toLong())
    private val denominations = intArrayOf(1000, 10000, 100000, 2000, 20000, 200000, 5000, 50000, 500000)

    init {
        val hash = MessageDigest.getInstance("SHA-256").digest(bytes)
            .joinToString("") { "%02x".format(it.toInt() and 255) }
        require(hash == "d1783669c864c1b2e93cb75ee261c0cd53bdbe7be0530f156bc142c78c7802a9")
        val options = OrtSession.SessionOptions()
        try {
            options.setIntraOpNumThreads(2)
            options.setInterOpNumThreads(1)
            session = environment.createSession(bytes, options)
        } finally { options.close() }
        try {
            require(session.inputNames == setOf("images") && session.outputNames == setOf("output0"))
            val input = session.inputInfo["images"]?.info as? TensorInfo ?: throw IllegalArgumentException()
            val output = session.outputInfo["output0"]?.info as? TensorInfo ?: throw IllegalArgumentException()
            require(input.type == OnnxJavaType.FLOAT && input.shape.contentEquals(inputShape))
            require(output.type == OnnxJavaType.FLOAT && output.shape.contentEquals(longArrayOf(1, 13, 8400)))
        } catch (failure: Exception) { session.close(); throw failure }
    }

    private fun infer(input: FloatBuffer): Array<FloatArray> {
        OnnxTensor.createTensor(environment, input, inputShape).use { tensor ->
            session.run(mapOf("images" to tensor)).use { output ->
                @Suppress("UNCHECKED_CAST")
                val rows = output[0].value as Array<Array<FloatArray>>
                return rows[0]
            }
        }
    }

    fun detect(input: BanknoteInput, threshold: Float): List<Map<String, Any>> {
        val rows = infer(input.pixels)
        val candidates = ArrayList<Candidate>()
        for (index in 0 until 8400) {
            var classId = 0
            var score = rows[4][index]
            for (id in 1 until denominations.size) {
                if (rows[4 + id][index] > score) { classId = id; score = rows[4 + id][index] }
            }
            if (!score.isFinite() || score < threshold || score > 1f) continue
            val x = rows[0][index]
            val y = rows[1][index]
            val width = rows[2][index]
            val height = rows[3][index]
            if (!x.isFinite() || !y.isFinite() || !width.isFinite() || !height.isFinite() ||
                width <= 0f || height <= 0f) continue
            val left = ((x - width / 2 - input.left) / input.scaledWidth).coerceIn(0f, 1f)
            val top = ((y - height / 2 - input.top) / input.scaledHeight).coerceIn(0f, 1f)
            val right = ((x + width / 2 - input.left) / input.scaledWidth).coerceIn(0f, 1f)
            val bottom = ((y + height / 2 - input.top) / input.scaledHeight).coerceIn(0f, 1f)
            if (left >= right || top >= bottom) continue
            candidates.add(Candidate(classId, score, left, top, right, bottom))
        }
        val kept = ArrayList<Candidate>()
        // Preserve conflicting classes so the domain can abstain instead of guessing a denomination.
        for (candidate in candidates.sortedByDescending { it.score }) {
            if (kept.none { it.classId == candidate.classId && overlap(it, candidate) > 0.5f }) kept.add(candidate)
            if (kept.size >= 20) break
        }
        return kept.map { candidate -> mapOf(
            "denomination" to denominations[candidate.classId], "confidence" to candidate.score,
            "left" to candidate.left, "top" to candidate.top,
            "right" to candidate.right, "bottom" to candidate.bottom,
        ) }
    }

    /** Deterministic smoke test only; no camera content or classification guarantee. */
    fun smoke(): Map<String, Any> {
        val start = System.nanoTime()
        val rows = infer(FloatBuffer.wrap(FloatArray(3 * inputSize * inputSize)))
        val milliseconds = (System.nanoTime() - start) / 1_000_000.0
        return mapOf("inputShape" to inputShape.toList(), "outputShape" to listOf(1, 13, 8400),
            "finite" to rows.all { row -> row.all { it.isFinite() } }, "inferenceMs" to milliseconds,
            "denominationsByClassId" to denominations.toList())
    }

    override fun close() = session.close()

    private data class Candidate(val classId: Int, val score: Float, val left: Float,
        val top: Float, val right: Float, val bottom: Float)
    private fun overlap(a: Candidate, b: Candidate): Float {
        val intersection = max(0f, min(a.right, b.right) - max(a.left, b.left)) *
            max(0f, min(a.bottom, b.bottom) - max(a.top, b.top))
        val union = (a.right - a.left) * (a.bottom - a.top) +
            (b.right - b.left) * (b.bottom - b.top) - intersection
        return if (union > 0) intersection / union else 0f
    }
}
