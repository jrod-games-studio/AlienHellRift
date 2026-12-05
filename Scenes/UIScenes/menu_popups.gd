extends RefCounted
# About / credits / donation and highscore popups of the main menu.

const UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")

static func show_about(parent):
	var pop = UIKit.popup(parent, Loc.t("About"), Vector2(940, 700))
	var box = pop["box"]
	var S = GameData.SupportData
	box.add_child(UIKit.label(Loc.t(S.ABOUT_TEXT), 22, Color(0.9, 0.78, 0.7)))
	box.add_child(UIKit.label(Loc.t("Version %1$s", [S.GAME_VERSION]), 22, Color(0.7, 0.6, 0.6)))
	var credits = GridContainer.new()
	credits.columns = 2
	credits.add_theme_constant_override("h_separation", 30)
	credits.add_theme_constant_override("v_separation", 4)
	credits.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for c in S.CREDITS:
		var k = UIKit.label(Loc.t(c[0]), 24, Color(1.0, 0.7, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
		k.custom_minimum_size.x = 300
		credits.add_child(k)
		var v
		if c.size() > 2:
			# entry with a link (e.g. the music artist): tap opens it in the browser
			v = LinkButton.new()
			v.text = c[1]
			v.uri = c[2]
			v.underline = LinkButton.UNDERLINE_MODE_ALWAYS
			v.add_theme_font_size_override("font_size", 24)
			v.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
			v.add_theme_color_override("font_hover_color", Color(0.8, 0.95, 1.0))
			v.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.5))
			v.add_theme_color_override("font_outline_color", Color(0.15, 0.0, 0.04))
			v.add_theme_constant_override("outline_size", 4)
			v.tooltip_text = c[2]
		else:
			v = UIKit.label(Loc.t(c[1]), 24)
		if c.size() > 2:
			var holder = CenterContainer.new()      # centred like the other names
			holder.custom_minimum_size.x = 420
			holder.add_child(v)
			v = holder
		v.custom_minimum_size.x = 420
		credits.add_child(v)
	box.add_child(credits)
	# privacy policy link + Google's ad consent settings (required in the EEA / UK)
	var prow = HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_theme_constant_override("separation", 30)
	box.add_child(prow)
	if S.PRIVACY_URL != "":
		var pl = LinkButton.new()
		pl.text = Loc.t("Privacy policy")
		pl.uri = S.PRIVACY_URL
		pl.underline = LinkButton.UNDERLINE_MODE_ALWAYS
		pl.add_theme_font_size_override("font_size", 22)
		pl.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
		prow.add_child(pl)
	if Ads.privacy_options_required():
		var ap = LinkButton.new()
		ap.text = Loc.t("Ad privacy settings")
		ap.underline = LinkButton.UNDERLINE_MODE_ALWAYS
		ap.add_theme_font_size_override("font_size", 22)
		ap.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
		ap.pressed.connect(func(): Ads.show_privacy_options())
		prow.add_child(ap)
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var status = UIKit.label(Loc.t("Enjoying the game? Support the development!"), 24, Color(1.0, 0.9, 0.5))
	box.add_child(status)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var b1 = UIKit.button(Loc.t("Donate (PayPal)"), Vector2(290, 66), 26)
	b1.pressed.connect(func(): _open_url(S.DONATE_URL_PAYPAL, status))
	row.add_child(b1)
	var b2 = UIKit.button(Loc.t("Other ways"), Vector2(250, 66), 26)
	b2.pressed.connect(func(): _open_url(S.DONATE_URL_OTHER, status))
	row.add_child(b2)
	var b3 = UIKit.button("Google Play", Vector2(250, 66), 26)
	b3.pressed.connect(func(): _on_donate_google(status))
	row.add_child(b3)
	var close = UIKit.button(Loc.t("Close"), Vector2(240, 66), 28)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): pop["root"].queue_free())
	box.add_child(close)

static func _open_url(url, status):
	if url == "":
		status.text = Loc.t("Not connected yet")
		status.add_theme_color_override("font_color", Color(0.9, 0.6, 0.55))
	else:
		OS.shell_open(url)

# TEMPLATE: connect Google Play Billing here (e.g. query + launch a one-time "donation" product
# with SupportData.GOOGLE_PLAY_DONATION_SKU) and show the result in `status`.
static func _on_donate_google(status):
	if GameData.SupportData.GOOGLE_PLAY_DONATION_SKU == "":
		status.text = Loc.t("Google Play donation not connected yet")
		status.add_theme_color_override("font_color", Color(0.9, 0.6, 0.55))
		return
	status.text = Loc.t("Coming soon")

static func _col_w(h):
	return {"#": 60, "Hero": 170, "Date": 190}.get(h, 140)

static func show_leaderboard(parent):
	var pop = UIKit.popup(parent, Loc.t("Highscores"), Vector2(940, 700))
	var box = pop["box"]
	var entries = Leaderboard.entries
	if entries.is_empty():
		box.add_child(UIKit.label(Loc.t("No scores yet.\nSurvive the Rift to set the first one!"), 28, Color(0.9, 0.78, 0.7)))
	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not entries.is_empty():
		for h in ["#", Loc.n("Hero"), Loc.n("Wave"), Loc.n("Score"), Loc.n("Date")]:
			var hl = UIKit.label(Loc.t(h) if h != "#" else h, 24, Color(1.0, 0.6, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
			hl.custom_minimum_size.x = _col_w(h)
			grid.add_child(hl)
	var i = 1
	for e in entries:
		var hero = GameData.player_data.get(str(e["hero"]), {"name": "?"})
		var col = Color(1.0, 0.9, 0.5) if i == 1 else Color(0.96, 0.88, 0.8)
		var wave_txt = Loc.t("WON") if e.get("won", false) else str(e["wave"])
		for t in [str(i), hero["name"], wave_txt, str(e["score"]), str(e.get("date", ""))]:
			var l = UIKit.label(t, 26, col, HORIZONTAL_ALIGNMENT_LEFT)
			l.custom_minimum_size.x = _col_w("#" if t == str(i) else ("Date" if t == str(e.get("date", "")) else ("Hero" if t == hero["name"] else "x")))
			grid.add_child(l)
		i += 1
	box.add_child(grid)
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var status = UIKit.label(Loc.t("Local top 10 on this device"), 22, Color(0.7, 0.6, 0.6))
	box.add_child(status)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	if PlayGames.available():
		var gp = UIKit.button(Loc.t("Google Play leaderboard"), Vector2(400, 66), 26)
		gp.pressed.connect(func(): PlayGames.show_leaderboard())
		row.add_child(gp)
	var close = UIKit.button(Loc.t("Close"), Vector2(240, 66), 28)
	close.pressed.connect(func(): pop["root"].queue_free())
	row.add_child(close)
