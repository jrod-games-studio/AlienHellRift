@tool
extends EditorPlugin

# Packages the GodotPlayGames Android plugin into Godot's Gradle export.
# The Play Games project id comes from project.godot:  [play_games] project_id="95614444483"
# Needs: Project > Install Android Build Template, and "Use Gradle Build" in the export preset.

var export_plugin: AndroidExportPlugin


func _enter_tree():
	export_plugin = AndroidExportPlugin.new()
	add_export_plugin(export_plugin)


func _exit_tree():
	remove_export_plugin(export_plugin)
	export_plugin = null


class AndroidExportPlugin extends EditorExportPlugin:
	const PLUGIN_NAME = "GodotPlayGames"
	const IDS_FILE = "res://android/build/res/values/play_games_ids.xml"

	func _supports_platform(platform):
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(platform, debug):
		if debug:
			return PackedStringArray([PLUGIN_NAME + "/bin/debug/" + PLUGIN_NAME + "-debug.aar"])
		return PackedStringArray([PLUGIN_NAME + "/bin/release/" + PLUGIN_NAME + "-release.aar"])

	# Same version as playgames/build.gradle.kts in the Android Studio project.
	func _get_android_dependencies(platform, debug):
		return PackedStringArray(["com.google.android.gms:play-services-games-v2:22.1.0"])

	# Google wants the id as a string resource (a plain number in the manifest would be read as a number)
	func _export_begin(features, is_debug, path, flags):
		if not features.has("android"):
			return
		var pid = str(ProjectSettings.get_setting("play_games/project_id", ""))
		if pid == "":
			push_warning("GodotPlayGames: set play_games/project_id in project.godot")
			return
		if not DirAccess.dir_exists_absolute(IDS_FILE.get_base_dir()):
			push_warning("GodotPlayGames: no Android build template - Project > Install Android Build Template")
			return
		var f = FileAccess.open(IDS_FILE, FileAccess.WRITE)
		f.store_string('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n' +
			'    <string name="game_services_project_id" translatable="false">' + pid + '</string>\n</resources>\n')
		f.close()

	func _get_android_manifest_application_element_contents(platform, debug):
		return '<meta-data android:name="com.google.android.gms.games.APP_ID" android:value="@string/game_services_project_id"/>\n'

	func _get_name():
		return PLUGIN_NAME
