package dev.flutter.formApp.form_app

import android.os.Bundle
import io.cobrowse.CobrowseIO
import io.flutter.embedding.android.FlutterActivity

class MainActivity: FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        CobrowseIO.instance().api("https://cobrowse.io")
        CobrowseIO.instance().license("trial")
        CobrowseIO.instance().start()
    }
}
