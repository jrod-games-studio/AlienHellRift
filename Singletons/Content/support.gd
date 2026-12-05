extends RefCounted
# Credits + donation TEMPLATE. Fill in the constants below; nothing else has to change.
#
# DONATE_URL_PAYPAL : e.g. "https://www.paypal.com/donate/?hosted_button_id=XXXXXXXX"  (opened in the browser)
# DONATE_URL_OTHER  : e.g. Ko-fi / Buy-me-a-coffee / GitHub Sponsors link
# GOOGLE_PLAY_DONATION_SKU : if you want an in-app "tip" instead, wire Google Play Billing in
#                            Scenes/UIScenes/menu_popups.gd -> _on_donate_google() (stub there).
# While a value is empty the matching button shows "not connected yet".

const GAME_VERSION = "0.3.0"
const DEVELOPER = "commanderjrod51"
const DONATE_URL_PAYPAL = ""
const DONATE_URL_OTHER = ""
const GOOGLE_PLAY_DONATION_SKU = ""
const PRIVACY_URL = "https://jrod-games-studio.github.io/AlienHellRift/privacy.html"
const CONTACT = ""

const CREDITS = [
	["Game design & story", "commanderjrod51"],
	["Programming", "Godot 4.7 / GDScript"],
	["Art & sound", "procedural pixel art + generated SFX"],
	["Heroes", "estrag0n, jrxd, donjimbo, voozaah, VMaschine"],
	["Music", "CXMD JRXD", "https://soundcloud.com/cxmd_jrxd"],     # optional 3rd value: link
	["Engine", "Godot Engine (MIT license)"],
]

const ABOUT_TEXT = "AlienHellRift - four heroes fall through a tear in reality into an interdimensional hell. Survive 20 waves, level up your super power and escape through the portal."
