extends Node
# Local highscores of this device only (user://leaderboard.json, top 10). No online service.

const SAVE_PATH = "user://leaderboard.json"
const MAX_LOCAL = 10

var entries = []     # [{score, hero, wave, won, date}]
var best = 0

func _ready():
	_load()

func _load():
	entries = []
	if FileAccess.file_exists(SAVE_PATH):
		var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Array:
			entries = parsed
	best = 0
	for e in entries:
		best = max(best, int(e.get("score", 0)))

func _save():
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(entries))

# called once per run: when the player dies without reviving, or beats wave 20
func submit(score, hero_id, wave, won):
	if score <= 0:
		return
	entries.append({"score": int(score), "hero": str(hero_id), "wave": int(wave), "won": won, "date": Time.get_date_string_from_system()})
	entries.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]))
	if entries.size() > MAX_LOCAL:
		entries.resize(MAX_LOCAL)
	best = max(best, int(score))
	_save()

func rank_of(score):
	var r = 1
	for e in entries:
		if int(e["score"]) > int(score):
			r += 1
	return r
