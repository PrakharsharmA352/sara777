package com.gamezone.game_zone

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Opens a UPI app and hands its answer, which holds the UTR, to lib/services/upi_service.dart. */
class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sara777/upi")
            .setMethodCallHandler { call, result ->
                if (call.method == "pay") {
                    pay(call.argument<String>("uri").orEmpty(), call.argument<String>("package"), result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun pay(uri: String, app: String?, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "A payment is already open", null)
            return
        }
        val view = Intent(Intent.ACTION_VIEW, Uri.parse(uri))
        val intent = if (app != null) view.setPackage(app) else Intent.createChooser(view, "Pay with")
        pending = result
        try {
            startActivityForResult(intent, UPI_REQUEST)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("no_app", "The UPI app could not be opened", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != UPI_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val answer = pending
        pending = null
        answer?.success(data?.getStringExtra("response"))
    }

    private companion object {
        const val UPI_REQUEST = 7177
    }
}
