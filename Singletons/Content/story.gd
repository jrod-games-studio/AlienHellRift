extends RefCounted
# All story text lives here so it is easy to edit.

const TITLE := "ALIENHELLRIFT"

const INTRO := [
	"It started as a joke at a midnight gathering.\n\nJRXD dropped his darkest track yet: a ninety-minute sequence called RIFT PROTOCOL. Estrag0n had tuned it to the same brain rhythms he spent years measuring in the lab.",
	"The dancefloor went quiet.\n\nThe bass folded the air. The sky tore open like wet paper, and something looked back through the gap.",
	"Behind the tear was an interdimensional hell: ember fields, bone orchards, screaming veins. It is a farm. The Hell Aliens harvest suffering, and they just found four new livestock.",
	"Voozaah. Donjimbo. Estrag0n. JRXD.\n\nThe Rift swallowed them one by one and scattered them across the pit.",
	"The aliens will not let anyone leave. Every pulse of the Rift sends a new wave to keep you inside and keep you suffering.\n\nSurvive the waves. Break the Wardens. Find the exit.\n\nChoose your hero.",
]

const ZONES := [
	[1, "The Ember Fields"], [5, "The Bone Orchard"], [10, "The Warden's Gate"],
	[11, "The Screaming Veins"], [15, "The Hollow Cathedral"], [20, "The Billionaire's Lair"],
]

# Short line shown on the wave banner / wave-won screen (falls back to a generic one)
const WAVE_LINES := {
	1: "The ground is warm. Too warm. Something is already circling.",
	2: "Souls drift like ash. The shards you collect still hum with other people's pain.",
	3: "The Rift pulses. Another wave of hell-spawn answers.",
	5: "Bones crunch underfoot. This is where the aliens bury their mistakes.",
	8: "Something larger moves in the dark between the pulses.",
	9: "The Warden's Gate is close. You can hear it screaming.",
	10: "THE WARDEN OF SCREAMS guards the gate. Break it.",
	11: "Past the gate. The walls are alive here, and they bleed.",
	15: "A cathedral of ribs. The aliens sing in a frequency you almost recognize.",
	19: "One more pulse. The exit is right behind the spider mech.",
	20: "He sold the aliens their power plant and pilots a spider mech from a glass dome. End him.",
}
const GENERIC_WAVE_LINES := [
	"Hold the line. The Rift is watching.",
	"Keep moving. Hell does not stop.",
	"More of them. Always more of them.",
	"Every shard you grab is a little less profit for the Billionaire.",
]

const ENDINGS := {
	"1": "Estrag0n closed his eyes and listened. Beneath the screaming he found the exit frequency, a single clean tone. He walked into it, and woke up on a quiet dancefloor with the sky whole again. Somewhere in a notebook, a new theory was already forming.",
	"2": "JRXD laughed as the spider mech collapsed. Then he put his headphones on and played the Rift its own song, backwards. The tear folded shut behind him. His next track is going to be unreasonable.",
	"3": "Donjimbo vaulted the last wall, flipped over the dying spider mech and landed in a patch of real moonlight. He checked his hair, shrugged, and went to find the others. Shirtless, naturally.",
	"4": "Voozaah dropped the last empty weapon and sat down in the ashes, grinning. Best fight of his life. Then the exit opened, and he waddled through it like he owned the place. In a way, he did.",
}
const ENDING_COMMON := "The Tech Billionaire's spider mech is a smoking wreck, and his glass dome has cracked. The Rift is open for one last breath, and you step through.\n\nBut somewhere deeper in hell, the Hell Aliens are already listening for the next beat..."

const DEFEAT := "The Rift keeps you. For now.\n\nThe aliens' song grows louder as they drag you back to the ember fields. But suffering is also a kind of fuel."

static func zone_name(wave: int) -> String:
	var name = ZONES[0][1]
	for z in ZONES:
		if wave >= z[0]:
			name = z[1]
	return Loc.t(name)

static func wave_line(wave: int) -> String:
	if WAVE_LINES.has(wave):
		return Loc.t(WAVE_LINES[wave])
	return Loc.t(GENERIC_WAVE_LINES[wave % GENERIC_WAVE_LINES.size()])

static func ending_for(hero_id: String) -> String:
	# heroes without an own ending (VMaschine is not part of the story) only get the common one
	if not ENDINGS.has(hero_id):
		return Loc.t(ENDING_COMMON)
	return Loc.t(ENDINGS[hero_id]) + "\n\n" + Loc.t(ENDING_COMMON)
