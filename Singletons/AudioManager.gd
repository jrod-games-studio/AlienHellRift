extends Node
# Plays the generated sound effects (res://Assets/Audio/*.wav, made by tools/audio/gen_sfx.py).
# AudioManager.play("coin") - short, pooled, throttled so big fights do not clip.

const NAMES = ["shoot", "shoot2", "shoot_heavy", "shoot_shotgun", "shoot_laser", "melee_swing", "hit", "hit_crit", "splat",
	"enemy_die", "boss_die", "explosion", "moan1", "moan2", "moan3", "growl", "boss_roar", "spawn", "player_hurt", "player_die",
	"click", "back", "coin", "buy", "denied", "powerup", "levelup", "wave_start", "wave_end", "portal_open", "portal_hum",
	"heal", "shield", "victory", "defeat", "portal_player", "portal_enemy", "power_trance", "power_trance1", "power_trance2", "power_trance3", "power_trance4", "power_charm", "power_spin", "power_rap", "power_inhale", "blast", "jrxd_hehe", "jrxd_welcome", "donjimbo_yeah", "donjimbo_woo"]
const POOL_SIZE = 20
const MIN_GAP = 0.045   # seconds between two plays of the same sound

var sfx_enabled = true
var music_enabled = true
var music_player = null
var music_current = ""
const SETTINGS_PATH = "user://settings.cfg"
const MUSIC_DIR = "res://Assets/Music/"   # drop menu.ogg / game.ogg / boss.ogg here (see README), they are picked up automatically
var master_db = -4.0
var streams = {}
var players = []
var last_play = {}
var _next = 0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = 0.0     # music was -8 dB and sounded about half as loud as the effects
	add_child(music_player)
	for n in NAMES:
		var s = load("res://Assets/Audio/" + n + ".wav")
		if s != null:
			streams[n] = s
	for i in range(POOL_SIZE):
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	# every button in the game clicks
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node):
	if node is TextureButton:
		call_deferred("_center_button_label", node)
	if node is BaseButton:
		node.pressed.connect(func(): play("click", -2.0))

func play(sound, vol_db = 0.0, pitch = 1.0, pitch_var = 0.08):
	if not sfx_enabled or not streams.has(sound):
		return
	var now = Time.get_ticks_msec() / 1000.0
	if last_play.get(sound, -9.0) + MIN_GAP > now:
		return
	last_play[sound] = now
	var p = players[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = streams[sound]
	p.volume_db = vol_db + master_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	p.play()

func play_random(list, vol_db = 0.0):
	play(list[randi() % list.size()], vol_db)

func shoot_sound_for(data):
	if data.get("pellets", 1) > 1:
		return "shoot_shotgun"
	if data.get("explode", 0) > 0 or data.get("damage", 0) >= 12:
		return "shoot_heavy"
	if data.get("burn", 0) > 0 or str(data.get("bullet", "")) in ["b1", "b8"]:
		return "shoot_laser"
	return "shoot" if randf() < 0.5 else "shoot2"

# ------------------------------------------------------------ settings --
func load_settings():
	var cf = ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		sfx_enabled = bool(cf.get_value("audio", "sfx", true))
		music_enabled = bool(cf.get_value("audio", "music", true))

func save_settings():
	var cf = ConfigFile.new()
	cf.set_value("audio", "sfx", sfx_enabled)
	cf.set_value("audio", "music", music_enabled)
	cf.save(SETTINGS_PATH)

func set_sfx_enabled(v):
	sfx_enabled = v
	save_settings()

func set_music_enabled(v):
	music_enabled = v
	if music_player != null:
		if v:
			if music_current != "":
				play_music(music_current, true)
		else:
			music_player.stop()
	save_settings()

# ------------------------------------------------------------------ music --
# AudioManager.play_music("menu") plays res://Assets/Music/menu.ogg (or .mp3/.wav) in a loop.
# A track without its own file falls back to res://Assets/Music/music.ogg, so one file is enough
# for the whole game. Switching to a track that resolves to the same file keeps it playing.
const DEFAULT_TRACK = "music"
var music_path = ""

func _music_file(track):
	for name in [track, DEFAULT_TRACK]:
		for ext in [".ogg", ".mp3", ".wav"]:
			var path = MUSIC_DIR + name + ext
			if ResourceLoader.exists(path):
				return path
	return ""

func play_music(track, force = false):
	music_current = track
	if not music_enabled:
		return
	var path = _music_file(track)
	if path == "":
		music_player.stop()
		music_path = ""
		return
	if path == music_path and music_player.playing and not force:
		return
	var st = load(path)
	if st is AudioStreamOggVorbis or st is AudioStreamMP3:
		st.loop = true
	music_player.stream = st
	music_player.play()
	music_path = path

# Victory: the music runs backwards from where it is right now (like the Rift rewinding).
# Needs <track>_reversed.ogg next to the track (made with: ffmpeg -i music.ogg -af areverse -c:a libvorbis -q:a 1 music_reversed.ogg).
func play_music_reversed():
	if not music_enabled or music_path == "" or not music_player.playing or music_path.contains("_reversed"):
		return
	var rpath = music_path.get_basename() + "_reversed." + music_path.get_extension()
	if not ResourceLoader.exists(rpath):
		return
	var pos = music_player.get_playback_position()
	var length = music_player.stream.get_length()
	var st = load(rpath)
	if st is AudioStreamOggVorbis or st is AudioStreamMP3:
		st.loop = false
	music_player.stream = st
	music_player.play(clamp(length - pos, 0.0, max(0.0, st.get_length() - 0.05)))
	music_path = rpath

# the labels baked into the button scenes sit a bit too high: stretch them over the button and centre them
func _center_button_label(btn):
	if not is_instance_valid(btn):
		return
	for c in btn.get_children():
		if c is RichTextLabel:
			var l = Label.new()
			l.text = c.text
			var fs = c.get_theme_font_size("normal_font_size")
			l.add_theme_font_size_override("font_size", fs)
			l.name = c.name
			btn.remove_child(c)
			c.queue_free()
			btn.add_child(l)
			c = l
		if c is Label:
			# cover the visible art of the button (a TextureButton can be bigger than its texture)
			var sz = btn.size
			if btn.stretch_mode == TextureButton.STRETCH_KEEP and btn.texture_normal != null and not btn.ignore_texture_size:
				sz = btn.texture_normal.get_size()
			c.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			c.position = Vector2.ZERO
			c.size = sz
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
