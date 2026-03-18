package dev.flutter.multipleflutters

import android.app.Activity
import android.util.Log
import io.cobrowse.CobrowseIO
import io.cobrowse.CobrowseIO.RemoteControlRequestDelegate
import io.cobrowse.CobrowseIO.SessionControlsDelegate
import io.cobrowse.CobrowseIO.SessionLoadDelegate
import io.cobrowse.CobrowseIO.SessionMetricsDelegate
import io.cobrowse.CobrowseIO.SessionRequestDelegate
import io.cobrowse.CobrowseIOPlugin
import io.cobrowse.Session
import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Each [io.flutter.embedding.android.FlutterView] runs its own engine,
 * and each engine has its own instance of [CobrowseIOPlugin].
 * Keeping a custom [GlobalCobrowseDelegate] that forwards events to all the plugin instances
 * allows us to have multiple instances of [io.flutter.embedding.android.FlutterView]
 * in the same app while still having all of them receive Cobrowse SDK events.
 */
class CustomCobrowseIOPlugin: CobrowseIOPlugin() {

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        super.onAttachedToEngine(flutterPluginBinding)
        Log.d(TAG, "CustomCobrowseIOPlugin attached to engine")
        GlobalCobrowseDelegate.remember(this)
        // Make sure GlobalCobrowseDelegate remains the global delegate.
        CobrowseIO.instance().setDelegate(GlobalCobrowseDelegate)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        super.onDetachedFromEngine(binding)
        Log.d(TAG, "CustomCobrowseIOPlugin detached from engine")
        GlobalCobrowseDelegate.forget(this)
        // Make sure GlobalCobrowseDelegate remains the global delegate.
        CobrowseIO.instance().setDelegate(GlobalCobrowseDelegate)
    }

    companion object {
        private const val TAG: String = "CustomCobrowseIOPlugin"
    }
}

/**
 * This is the global delegate that forwards events to all the instances of [CobrowseIOPlugin]
 * that are currently attached to an engine.
 */
private object GlobalCobrowseDelegate : CobrowseIO.Delegate,
    SessionLoadDelegate,
    SessionControlsDelegate,
    SessionRequestDelegate,
    RemoteControlRequestDelegate,
    SessionMetricsDelegate {

    private val plugins: MutableSet<CustomCobrowseIOPlugin> = mutableSetOf()

    fun remember(plugin: CustomCobrowseIOPlugin) {
        plugins.add(plugin)
    }

    fun forget(plugin: CustomCobrowseIOPlugin) {
        plugins.remove(plugin)
    }

    override fun sessionDidUpdate(s: Session) {
        for (plugin in plugins) plugin.sessionDidUpdate(s)
    }

    override fun sessionDidEnd(s: Session) {
        for (plugin in plugins) plugin.sessionDidEnd(s)
    }

    override fun sessionDidLoad(s: Session) {
        for (plugin in plugins) plugin.sessionDidLoad(s)
    }

    override fun showSessionControls(a: Activity?, s: Session) {
        for (plugin in plugins) plugin.showSessionControls(a, s)
    }

    override fun hideSessionControls(a: Activity?, s: Session) {
        for (plugin in plugins) plugin.hideSessionControls(a, s)
    }

    override fun handleSessionRequest(a: Activity?, s: Session) {
        for (plugin in plugins) plugin.handleSessionRequest(a, s)
    }

    override fun handleRemoteControlRequest(a: Activity?, s: Session) {
        for (plugin in plugins) plugin.handleRemoteControlRequest(a, s)
    }

    override fun sessionMetricsDidUpdate(s: Session) {
        for (plugin in plugins) plugin.sessionMetricsDidUpdate(s)
    }

}