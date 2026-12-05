@tool
extends EditorPlugin

# Packages the GodotAdMob Android plugin into Godot's Gradle export.
# Needs: Project > Install Android Build Template, and "Use Gradle Build" in the export preset.

var export_plugin: AndroidExportPlugin


func _enter_tree():
	export_plugin = AndroidExportPlugin.new()
	add_export_plugin(export_plugin)


func _exit_tree():
	remove_export_plugin(export_plugin)
	export_plugin = null


class AndroidExportPlugin extends EditorExportPlugin:
	const PLUGIN_NAME = "GodotAdMob"
	# Google's sample AdMob app id. Set your own in project.godot:
	# [admob] android_app_id="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"
	const TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"

	func _supports_platform(platform):
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(platform, debug):
		if debug:
			return PackedStringArray([PLUGIN_NAME + "/bin/debug/" + PLUGIN_NAME + "-debug.aar"])
		return PackedStringArray([PLUGIN_NAME + "/bin/release/" + PLUGIN_NAME + "-release.aar"])

	# Same versions as admob/build.gradle.kts in the Android Studio project.
	func _get_android_dependencies(platform, debug):
		return PackedStringArray([
			"com.google.android.gms:play-services-ads:24.0.0",
			"com.google.android.ump:user-messaging-platform:3.1.0",
		])

	func _get_android_manifest_application_element_contents(platform, debug):
		var app_id = str(ProjectSettings.get_setting("admob/android_app_id", TEST_APP_ID))
		if app_id == "":
			app_id = TEST_APP_ID
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % app_id

	func _get_name():
		return PLUGIN_NAME
