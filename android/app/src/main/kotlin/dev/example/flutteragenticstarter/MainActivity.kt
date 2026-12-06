package dev.example.flutteragenticstarter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var banknoteChannel: BanknoteChannel? = null
    private var objectDetectionChannel: ObjectDetectionChannel? = null
    private var onlineNetworkChannel: OnlineNetworkChannel? = null
    private var speechChannel: SpeechChannel? = null
    private var textRecognitionChannel: TextRecognitionChannel? = null
    private var voiceCommandChannel: VoiceCommandChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        onlineNetworkChannel = OnlineNetworkChannel(
            applicationContext, flutterEngine.dartExecutor.binaryMessenger,
        )
        banknoteChannel = BanknoteChannel(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        objectDetectionChannel = ObjectDetectionChannel(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        speechChannel = SpeechChannel(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        textRecognitionChannel = TextRecognitionChannel(
            flutterEngine.dartExecutor.binaryMessenger,
        )
        voiceCommandChannel = VoiceCommandChannel(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        onlineNetworkChannel?.close()
        onlineNetworkChannel = null
        banknoteChannel?.close()
        banknoteChannel = null
        objectDetectionChannel?.close()
        objectDetectionChannel = null
        textRecognitionChannel?.close()
        textRecognitionChannel = null
        speechChannel?.close()
        speechChannel = null
        voiceCommandChannel?.close()
        voiceCommandChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
