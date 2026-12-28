package app.pace.pace

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.File

/**
 * 100% offline bundled on-device OCR powered by Google ML Kit Text Recognition.
 */
object ReceiptOcrHelper {

    fun extractText(
        context: Context,
        imagePath: String,
        onSuccess: (String) -> Unit,
        onError: (String) -> Unit
    ) {
        try {
            val image = if (imagePath.startsWith("content://") || imagePath.startsWith("file://")) {
                InputImage.fromFilePath(context, Uri.parse(imagePath))
            } else {
                InputImage.fromFilePath(context, Uri.fromFile(File(imagePath)))
            }
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            recognizer.process(image)
                .addOnSuccessListener { visionText ->
                    onSuccess(visionText.text)
                }
                .addOnFailureListener { e ->
                    onError(e.message ?: "OCR failed")
                }
        } catch (e: Exception) {
            onError(e.message ?: "Could not load image")
        }
    }
}
