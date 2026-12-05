extends Node
# Google Play Games leaderboard through the "GodotPlayGames" Android plugin (built in the
# GodotAndroidPlugins Android Studio project, installed to res://addons/GodotPlayGames).
# The ids live in project.godot:  [play_games] project_id / leaderboard_id
#
# Play Games signs the player in automatically when the game starts. Scores are always kept in
# the local top 10 (Singletons/Leaderboard.gd) as well; the best local score is sent to Google
# as soon as the player is signed in, so runs played before the sign-in are not lost.
# Without the plugin (editor, desktop, tests) everything here does nothing.

const PLUGIN = "GodotPlayGames"

var _pg = null
var signed_in := false
var _pending := 0


func _ready():
	if not Engine.has_singleton(PLUGIN):
		return
	_pg = Engine.get_singleton(PLUGIN)
	_pg.sign_in_result.connect(_on_sign_in, CONNECT_DEFERRED)
	_pg.score_submitted.connect(func(ok): print("[PlayGames] score submitted: ", ok), CONNECT_DEFERRED)
	_pg.leaderboard_failed.connect(func(err): print("[PlayGames] leaderboard failed: ", err), CONNECT_DEFERRED)
	print("[PlayGames] plugin found")
	_pg.checkSignIn()


func available() -> bool:
	return _pg != null


func leaderboard_id() -> String:
	return str(ProjectSettings.get_setting("play_games/leaderboard_id", ""))


# called once per finished run (GameData.submit_score)
func submit_score(score: int):
	if _pg == null or score <= 0 or leaderboard_id() == "":
		return
	if signed_in:
		_pg.submitScore(leaderboard_id(), score)
	else:
		_pending = max(_pending, score)


# Google's own leaderboard screen (asks the player to sign in first when needed)
func show_leaderboard():
	if _pg == null or leaderboard_id() == "":
		return
	_pending = max(_pending, Leaderboard.best)
	_pg.showLeaderboard(leaderboard_id())


func _on_sign_in(ok: bool):
	signed_in = ok
	print("[PlayGames] signed in: ", ok)
	if ok:
		var best = max(_pending, Leaderboard.best)
		if best > 0 and leaderboard_id() != "":
			_pg.submitScore(leaderboard_id(), best)
		_pending = 0
