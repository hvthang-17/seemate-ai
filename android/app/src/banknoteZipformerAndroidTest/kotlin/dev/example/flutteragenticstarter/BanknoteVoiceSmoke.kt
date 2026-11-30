package dev.example.flutteragenticstarter

import android.content.Context
import com.k2fsa.sherpa.onnx.FeatureConfig
import com.k2fsa.sherpa.onnx.OfflineModelConfig
import com.k2fsa.sherpa.onnx.OfflineRecognizer
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig
import com.k2fsa.sherpa.onnx.OfflineTransducerModelConfig
import java.util.concurrent.atomic.AtomicBoolean

/** Synthetic silence only, no AudioRecord or microphone permission. */
internal object BanknoteVoiceSmoke {
    fun run(context: Context): String {
        val directory = ZipformerModelFiles(context).prepare(AtomicBoolean(false))
            ?: throw IllegalStateException()
        val config = OfflineRecognizerConfig(
            featConfig = FeatureConfig(sampleRate = 16000, featureDim = 80, dither = 0.0f),
            modelConfig = OfflineModelConfig(
                transducer = OfflineTransducerModelConfig(
                    encoder = directory.resolve("encoder.int8.onnx").path,
                    decoder = directory.resolve("decoder.onnx").path,
                    joiner = directory.resolve("joiner.int8.onnx").path,
                ),
                tokens = directory.resolve("tokens.txt").path,
                numThreads = 2, provider = "cpu", debug = false, modelType = "transducer",
            ), decodingMethod = "greedy_search",
        )
        val recognizer = OfflineRecognizer(config = config)
        var nonEmptySilence = false
        try {
            val stream = recognizer.createStream()
            try {
                stream.acceptWaveform(FloatArray(16000), 16000)
                recognizer.decode(stream)
                nonEmptySilence = recognizer.getResult(stream).text.isNotEmpty()
            } finally { stream.release() }
        } finally { recognizer.release() }
        return "passed_synthetic_decode;nonEmptySilence=$nonEmptySilence"
    }
}
