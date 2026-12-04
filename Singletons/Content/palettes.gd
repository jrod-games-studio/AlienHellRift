extends RefCounted
# Floor colour scheme per wave. Zones set the base hue, every wave nudges it, so no two waves look alike.
# Applied through Scenes/Maps/palette.gdshader on the hell_floor / wall art.

# [first wave of zone, hue shift (turns), saturation, brightness, tint]
const ZONE_LOOKS := [
	[1,  0.00, 1.00, 1.00, Color(1.00, 1.00, 1.00)],   # Ember Fields: classic crimson + lava
	[5,  0.13, 0.75, 0.95, Color(1.00, 1.00, 0.85)],   # Bone Orchard: sickly olive
	[10, 0.58, 0.90, 0.90, Color(0.90, 0.95, 1.10)],   # Warden's Gate: cold steel-blue
	[11, 0.84, 1.10, 1.00, Color(1.05, 0.90, 1.10)],   # Screaming Veins: violet / magenta
	[15, 0.30, 1.15, 0.92, Color(0.90, 1.05, 0.90)],   # Hollow Cathedral: toxic green
	[20, 0.97, 1.30, 0.70, Color(1.15, 0.85, 0.85)],   # Billionaire boss: bruised black-red
]

static func for_wave(wave: int) -> Dictionary:
	var look = ZONE_LOOKS[0]
	for z in ZONE_LOOKS:
		if wave >= z[0]:
			look = z
	var k = wave - int(look[0])
	return {
		"hue_shift": fposmod(float(look[1]) + 0.022 * float(k), 1.0),
		"saturation": float(look[2]) * (1.0 + 0.06 * sin(float(wave) * 1.7)),
		"brightness": float(look[3]) * (1.0 + 0.07 * cos(float(wave) * 1.3)),
		"tint": look[4],
	}

static func apply(canvas_item: CanvasItem, wave: int) -> void:
	var look = for_wave(wave)
	var mat = ShaderMaterial.new()
	mat.shader = load("res://Scenes/Maps/palette.gdshader")
	mat.set_shader_parameter("hue_shift", look["hue_shift"])
	mat.set_shader_parameter("saturation", look["saturation"])
	mat.set_shader_parameter("brightness", look["brightness"])
	var t: Color = look["tint"]
	mat.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	canvas_item.material = mat
