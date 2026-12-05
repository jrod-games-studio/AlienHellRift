extends Node
# Rewarded ads through the "GodotAdMob" Android plugin (built from the separate
# GodotAndroidPlugins Android Studio project, installed to res://addons/GodotAdMob).
#
# Without the plugin (editor, desktop, headless tests, plugin not enabled) every
# "ad" is granted at once, exactly like the old stub, so the game never blocks.
#
# The AdMob *app* id lives in project.godot -> [admob] android_app_id and is
# written into the Android manifest by the plugin's export script.

const PLUGIN = "GodotAdMob"

# Google's official TEST ad unit. Keep USE_TEST_ADS = true until release, then
# put your own rewarded ad unit id into REWARDED_ID and set USE_TEST_ADS = false.
const USE_TEST_ADS = true
const REWARDED_ID_TEST = "ca-app-pub-3940256099942544/5224354917"
const REWARDED_ID = ""

var _admob = null
var _ready_for_ads = false
var _earned = false
var _on_reward = null     # Callable waiting for the current ad
var _on_fail = Callable()
var _grant_if_unavailable = true
var _showing = false


func _ready():
	if not Engine.has_singleton(PLUGIN):
		print("[Ads] GodotAdMob plugin not found - revives are free")
		return
	print("[Ads] GodotAdMob plugin found")
	_admob = Engine.get_singleton(PLUGIN)
	# Plugin signals already arrive on Godot's thread; deferred keeps us safe
	# from changing scenes in the middle of a callback.
	_admob.initialized.connect(_on_initialized, CONNECT_DEFERRED)
	_admob.rewarded_loaded.connect(func(): print("[Ads] rewarded ad loaded"), CONNECT_DEFERRED)
	_admob.rewarded_failed_to_load.connect(_on_failed_to_load, CONNECT_DEFERRED)
	_admob.rewarded_failed_to_show.connect(_on_failed_to_show, CONNECT_DEFERRED)
	_admob.rewarded_earned.connect(_on_earned, CONNECT_DEFERRED)
	_admob.rewarded_closed.connect(_on_closed, CONNECT_DEFERRED)
	# Shows Google's consent form first where required (EU/UK), then starts the SDK.
	_admob.initialize(USE_TEST_ADS)


func has_plugin() -> bool:
	return _admob != null


func rewarded_ready() -> bool:
	return _admob != null and _ready_for_ads and _admob.isRewardedLoaded()


# Shows a rewarded ad and calls on_reward only if the player watched it.
# grant_if_unavailable: when no ad can be served (no fill, ad blocker, offline) call on_reward
#   anyway (true, used for revives) or call on_fail instead (false, used for unlocks).
# Without the plugin (editor, desktop, tests) on_reward is always called right away.
func show_rewarded(on_reward: Callable, grant_if_unavailable := true, on_fail := Callable()):
	if _admob == null:
		print("[Ads] no plugin - reward granted")
		on_reward.call()
		return
	if not _ready_for_ads or not _admob.isRewardedLoaded():
		print("[Ads] no ad to show (sdk ready=%s)" % _ready_for_ads)
		_preload()
		if grant_if_unavailable:
			on_reward.call()
		elif on_fail.is_valid():
			on_fail.call()
		return
	if _showing:
		return
	_showing = true
	_earned = false
	_on_reward = on_reward
	_on_fail = on_fail
	_grant_if_unavailable = grant_if_unavailable
	_admob.showRewarded()


# For a "Privacy settings" button (required by Google's consent rules in the EU
# when privacy_options_required() is true).
func privacy_options_required() -> bool:
	return _admob != null and _admob.isPrivacyOptionsRequired()


func show_privacy_options():
	if _admob != null:
		_admob.showPrivacyOptions()


func _ad_unit() -> String:
	return REWARDED_ID_TEST if USE_TEST_ADS or REWARDED_ID == "" else REWARDED_ID


func _preload():
	if _admob != null and _ready_for_ads:
		print("[Ads] loading rewarded ad ", _ad_unit())
		_admob.loadRewarded(_ad_unit())


func _on_initialized(can_request_ads: bool):
	print("[Ads] initialized, can request ads: ", can_request_ads)
	_ready_for_ads = can_request_ads
	_preload()


func _on_failed_to_load(error: String):
	print("[Ads] rewarded ad FAILED to load: ", error)
	push_warning("Rewarded ad failed to load: " + error)


func _on_earned(_type: String, _amount: int):
	_earned = true


func _on_failed_to_show(error: String):
	print("[Ads] rewarded ad FAILED to show: ", error)
	push_warning("Rewarded ad failed to show: " + error)
	_finish(_grant_if_unavailable)


func _on_closed():
	_finish(_earned)


func _finish(grant: bool):
	_showing = false
	var cb = _on_reward
	var fail = _on_fail
	_on_reward = null
	_on_fail = Callable()
	if grant and cb != null and cb.is_valid():
		cb.call()
	elif not grant and fail.is_valid():
		fail.call()
	_preload()
