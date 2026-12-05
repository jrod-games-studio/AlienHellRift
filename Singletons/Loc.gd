extends Node
# Game text translation through Google Play's automatic app-string translation.
#
# * All English game text is collected into localization/strings.xml (Android string
#   resources) by tools/extract_strings.gd. Never edit that file by hand.
# * addons/game_strings copies strings.xml into the Android build on export, so it ends
#   up in the app bundle. Google Play translates it and adds values-de/, values-fr/... .
# * At start on Android this script asks Android for every string in the phone's
#   language and feeds the result to Godot's TranslationServer. From then on Godot
#   translates Label/Button texts by itself, and text built in code uses Loc.t().
#
# Loc.t("English text") returns the translation (or the English text).
# Placeholders use the Android style %1$s, %2$s ... : Loc.t("Wave %1$s survived", [3])
# Loc.n("text") only marks a text for the extractor (translate it later with Loc.t(var)).
#
# After adding or changing game text run:
#   godot --headless --path . --script tools/extract_strings.gd

const Strings = preload("res://localization/strings_en.gd")

var language := "en"     # the language the game text is shown in
var translated := 0      # how many strings Android had a translation for


func _ready():
	_load_android_translation()


static func key_for(text: String) -> String:
	return "t_" + text.md5_text().substr(0, 12)


# Marks a text for tools/extract_strings.gd without translating it yet (for tables of
# texts that are translated later with Loc.t(variable)).
func n(text: String) -> String:
	return text


func t(text: String, args: Array = []) -> String:
	var s := String(TranslationServer.translate(text)) if text != "" else ""
	for i in range(args.size()):
		s = s.replace("%" + str(i + 1) + "$s", str(args[i]))
	return s


func _load_android_translation():
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	var t0 = Time.get_ticks_msec()
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null:
		return
	var res = ctx.getResources()
	var pkg = str(ctx.getPackageName())
	var tr := Translation.new()
	tr.locale = OS.get_locale()
	for key in Strings.STRINGS:
		var id = int(res.getIdentifier(key, "string", pkg))
		if id == 0:
			continue
		var en: String = Strings.STRINGS[key]
		var local := str(res.getString(id))
		if local != "" and local != en:
			tr.add_message(en, local)
			translated += 1
	if translated > 0:
		TranslationServer.add_translation(tr)
		TranslationServer.set_locale(tr.locale)
		language = tr.locale
	print("[Loc] locale ", OS.get_locale(), ": ", translated, " of ", Strings.STRINGS.size(),
		" strings translated (", Time.get_ticks_msec() - t0, " ms)")
