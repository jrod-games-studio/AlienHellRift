# AlienHellRift

A Brotato-style arena survivor for Android, made with **Godot 4.7.2** (GL Compatibility renderer).
Pick a hero, survive 20 waves of hell aliens, shop between waves, beat the two bosses, escape the Rift.

## Story

Four friends - **estrag0n, jrxd, donjimbo, voozaah** - open an interdimensional rift at a midnight
gathering when JRXD's track *Rift Protocol* resonates with the brain rhythms Estrag0n had been measuring.
Behind the tear is hell: a farm where the Hell Aliens harvest suffering. They won't let anybody leave.
Full text: `Singletons/Content/story.gd` (intro, per-wave lines, per-hero endings, defeat text).

Looks are conveyed by the sprites only; the texts hold personality and lore.

| Hero | Background | Playstyle |
|---|---|---|
| **estrag0n** - The Mind-Walker | neuroscientist, ayahuasca / shamanic power, handpan player | long range, lucky, elemental |
| **jrxd** - Dark Frequency | psytrance producer, neuroscientist, alien fan | glass cannon: damage, crits, fast fire |
| **donjimbo** - The Acrobat | drum and bass fan, bass guitarist | very fast, dodgy, melee bonus |
| **voozaah** - Gunhead Brute | horror-rap listener, loves the dark vibe | huge HP + armor, ranged power, slow |
| **VMaschine** - The Soul Inhaler | plays samples on her hardware synth, dancer | melee expert, fast, dodgy, weak with guns |

VMaschine (hero id 5) is **locked** until the player watches a rewarded ad in the hero selection
(`GameData.LOCKED_HEROES`, only for one run: the main menu locks her again, so after dying, winning or restarting the app the ad has to be watched again). When no ad can be shown she stays locked
(`Ads.show_rewarded(cb, false, on_fail)`); without the AdMob plugin (editor/desktop) she unlocks at once.
She is not part of the story (no intro portrait, only the common ending).

## Content (all data-driven, edit the tables)

* `Singletons/Content/heroes.gd` - hero stats and bios
* `Singletons/Content/weapons.gd` - 14 guns (shotgun pellets, piercing, burning, explosive...) and 14 melee weapons (12-14: flower sticks)
* `Singletons/Content/items.gd` - 46 passive items in 4 tiers
* `Singletons/Content/enemies.gd` - 13 enemy types (chasers, chargers, shooters, splitters, summoner) + 2 bosses (waves 10 and 20), wave spawn pools
* `Singletons/Content/story.gd` - all text

Other systems:

* **Levels & super powers** - XP comes from coins. Every level gives +1 max HP and one pick on the screen after the wave, but the pick only upgrades the hero's **super power** (range, interval, duration, ... max 8 picks per stat). Powers (`Singletons/Content/powers.gd`, `Scenes/Players/hero_power.gd`): estrag0n *Handpan Trance* (aura freezes enemies), jrxd *Alien Sympathy* (aura charms enemies to fight for him), donjimbo *Breakdance Whirl* (spinning damage), voozaah *Horror Rap* (enemies in hearing range explode), VMaschine *Soul Inhale* (the nearest souls fly into her: the enemies die and heal her; bosses only lose HP).
* **Weapon levels** - weapons have 4 levels (damage x1/1.5/2.25/3.4, faster, longer range; price rises per level). Buying a weapon you own levels it up instead of using a slot. With free slots the shop offers new weapons or upgrades; with all 6 slots full it only offers upgrades (`GameData.pick_weapon_offer`). Level shows as a coloured slot + badge.
* **Power-ups** - enemies (always bosses) drop Rage (fire rate), Haste (speed), Shield (absorbs damage), Heal. Active boosts tint the hero, add a glowing aura and show on the HUD (`Scenes/Collectibles/powerup.gd`).
* **Floors** - each wave recolours the floor/walls through `Scenes/Maps/palette.gdshader` (`Singletons/Content/palettes.gd`).
* **Bosses** - boss HP scales with the player's estimated DPS (wave 10 ~22 s, final boss ~100 s of full damage) and both enrage in stages at 66% / 33% HP. Wave 10 lasts 150 s (ends early when the boss dies). Wave 20 is endless: kill the Tech Billionaire (a spider mech piloted by a cartoon head in a glass dome), then a portal opens where he died; walking into it plays the ending.
* **Gore / juice** - `Singletons/Fx.gd`: pooled blood, gib and spark particles, floor splatter decals, screen shake, floating text.
* **Audio** - `Singletons/AudioManager.gd` plays generated sounds from `Assets/Audio`. Every Button clicks automatically.
* The "Secondary" tab in the stats screen is still an empty placeholder (unused secondary stats are a later decision).

Shop rarity depends on the wave and on Luck. Sprites are in `Assets/` (heroes: `Assets/Heroes/<name>/sheet.png`,
6x3 grid of 64x64 frames: idle x4, walk x6, attack x4).

## Regenerating sprites and sounds

All graphics (heroes, enemies, weapons, items, GUI, icon) and all sound effects are procedural.
Edit the generators and run (needs Python with Pillow + numpy):

    python3 tools/art/build_assets.py
    python3 tools/audio/gen_sfx.py

The only non-generated art is the JRod Games studio splash logo (`Assets/Logo`).

## Testing without a display

    godot --headless --fixed-fps 60 --path . tools/smoke_test.tscn -- <hero 1-4> <weapon id> <gun|melee> [frames]
    godot --headless --fixed-fps 60 --path . tools/full_run.tscn -- <hero> <start wave> <seconds per wave>

`full_run` plays waves back to back, shops and fights the bosses until the ending screen.
`tools/screenshot.tscn` renders any screen to a PNG (needs a display, e.g. `xvfb-run`).

## Godot 4.7 notes

* Ported from 4.6.3 to **4.7.2**. No script or scene changes were needed: none of the 4.7 breaking
  changes (RichTextLabel image units, AudioEffectSpectrumAnalyzer, input device ids, typed-return
  overrides, antialiased lines) are used here. `smoke_test`, `full_run` (wave 1 to the ending),
  `revive_test` and `stress_test` give the same results on 4.6.3 and 4.7.2.
* The old Godot Git plugin was removed (git is used from the terminal).
* The stale 4.1.1 Gradle template in `android/` was removed. Android plugins need the Gradle build:
  in the editor use **Project > Install Android Build Template...** (creates a fresh 4.7.2 `android/`),
  then enable **Use Gradle Build** in the Android export preset.
* `AlienHellRift.apk` is an old build; re-export it with Godot 4.7.2.

## Ads (AdMob)

* `Singletons/Ads.gd` (autoload `Ads`) wraps the `GodotAdMob` Android plugin, which is built in the separate
  `GodotAndroidPlugins` Android Studio project and installed to `res://addons/GodotAdMob/`
  (enable it in Project Settings > Plugins).
* `GameLost.gd::_watch_ad_then()` calls `Ads.show_rewarded()`. The revive is granted only after the ad was
  watched; without the plugin (editor, desktop, tests) or when no ad is available it is granted at once.
* On start the plugin shows Google's consent form where the law requires it (EU/UK), then loads a rewarded ad.
* Test ids are active. Before release: put your AdMob app id in `project.godot` > `[admob] android_app_id`,
  your rewarded unit id in `Ads.REWARDED_ID`, and set `Ads.USE_TEST_ADS = false`.

## Translation (Google Play automatic app-string translation)

* All English game text lives in `localization/strings.xml` (Android string resources). It is **generated** -
  never edit it by hand. After adding or changing any text run:

      godot --headless --path . --script tools/extract_strings.gd

  It collects every `Loc.t("...")` / `Loc.n("...")` in the scripts, `text = "..."` in the scenes and the
  display texts of the content tables (heroes, weapons, items, enemies, powers, story, dress, credits,
  stat labels, power-ups) and also writes `localization/strings_en.gd`.
* Text built in code goes through `Loc.t("English text")`; placeholders use the Android form
  `Loc.t("Wave %1$s survived", [wave])`. Content texts are translated where they are shown: `Loc.t(hero["bio"])`.
  Hero names and the game title are never translated.
* The editor plugin `addons/game_strings` copies `strings.xml` into the Android build on every export, so it is
  in the app bundle. In Play Console: Grow users > Translations > App strings > add languages, upload a bundle to a
  draft release, turn on automatic translations. Google adds `values-de/`, `values-fr/` ... to the bundle.
* At start on Android, `Singletons/Loc.gd` (autoload `Loc`) reads every string in the phone's language through
  Android and feeds Godot's TranslationServer; Labels and Buttons then translate by themselves.

## Waves

* When the wave timer reaches 0 no more enemies spawn, the timer disappears and "CLEAR THE WAVE! / N enemies left"
  blinks at the top. The wave is won when every enemy is dead (`game_scene.gd` `_start_clearing` / `_update_clearing`).
  The final wave (20) still ends through the boss and the portal.

## Shop

* `Scenes/UIScenes/ItemSelection.gd` builds the shop in code: left the hero (animated, dressed), his 13 primary
  stats as bars (`stat_bars.gd`: warm = the hero's own value incl. levels, green = what items add, red stripes =
  what items take away, number turns green / red when it differs from the hero's value), owned weapons (6 slots)
  and items; right a scrollable 3-column grid of compact offer cards (`ShopItem.gd`, `compact = true`) and "Go".
* Buying flies the icon in an arc to the hero (items) or into its weapon slot; then the bars animate, the change
  pops next to the bar ("+8" / "-5"), the hero flashes and sparkles. "Stats" still shows every stat as numbers.
* `tools/screenshot.tscn -- shop out.png <hero> <frames> buy` renders the shop with items and a purchase in flight.

## Store listing and website

* `store/` - everything for the Play Console: `listing.md` (title, short + full description in English and German,
  category, content rating, data safety answers), `icon/` (512 store icon, SVG, more sizes),
  `feature_graphic_1024x500.png` and eight 1920x1080 `screenshots/`. Regenerate icons and feature graphic with
  `python3 tools/art/store_assets.py`.
* `Assets/Icon/` - Android launcher icons (192 + adaptive 432 foreground / background / monochrome), set in the export preset.
* `docs/` - the website for GitHub Pages (Settings > Pages > Deploy from branch `main`, folder `/docs`):
  game page, privacy policy (English + German) and imprint. Fill in the `[placeholders]` (name, address, e-mail).
  The About popup links to `SupportData.PRIVACY_URL` and shows Google's "Ad privacy settings" where required.

## Menus, score and leaderboard

* **Fonts** - the pixel font is the project default (`gui/theme/custom_font`), so every label uses it.
* **Main menu** - Sound / Music toggles (saved in `user://settings.cfg`, see `AudioManager`), Highscores and About / Donate popups (`Scenes/UIScenes/menu_popups.gd`).
* **Music** - `Assets/Music/music.ogg` loops through the whole game (menu and waves, it keeps playing between screens). Optional own tracks: `menu.ogg` / `game.ogg` (.mp3/.wav also work) are used instead when present. On victory (escaping through the final portal) the music plays backwards from the current position: `music_reversed.ogg`, made with `ffmpeg -i music.ogg -af areverse -c:a libvorbis -q:a 1 music_reversed.ogg` (redo it when you change the track).
* **Donation template** - set `DONATE_URL_PAYPAL`, `DONATE_URL_OTHER` or wire Google Play Billing in `_on_donate_google()`; links live in `Singletons/Content/support.gd` and show "not connected yet" while empty.
* **Score** - every kill gives points (tougher enemies, later waves and quick kill chains are worth more, bosses give a big bonus), +100 x wave per cleared wave and +10000 for escaping through the portal. It is shown on the HUD, the death screen and the story screens.
* **Highscores** - submitted once per run when you die without reviving (Exit) or win wave 20. `Singletons/Leaderboard.gd` keeps a local top 10 on the device; the best score is shown in the menu.
* **Google Play leaderboard** - `Singletons/PlayGames.gd` (autoload `PlayGames`) sends every finished run to the Play Games leaderboard (`[play_games]` ids in project.godot) through the `GodotPlayGames` plugin, and the best local score as soon as the player is signed in. The Highscores popup gets a "Google Play leaderboard" button when the plugin is present.
* **Revives** - 3 free revives per run (hearts under the HP bar, `GameData.revives_left`); after that `GameLost.gd::_watch_ad_then()` shows a rewarded ad through `Ads` (see Ads above).
* **Revive** - respawns you at a random map position far from the enemies.


## Levels, performance and flow

* **Random levels** (`Singletons/map_gen.gd`) - every wave builds a new layout: `rooms` (BSP rooms with wide doors), `hall` (long floors with staggered gaps), `church` (4-fold symmetric nave with pillars and chapels) or `grove` (mirrored pillar clusters). Waves 10 and 20 are completely open arenas. Unreachable pockets are filled in, the spawn area is always free.
* **Destroyable props** (`Scenes/Props/prop.gd`, art in `tools/art/props.py`) - alien pods, hell blooms, tentacles, bone spikes, eye stalks and fungus block the way until shot or cut down; they drop coins and sometimes a heal. Weapons target them when no enemy is in range.
* **Cheap combat** - enemies, bullets, enemy bullets and coins are plain `Node2D`s (no physics bodies). `Scenes/MainScenes/world.gd` provides the tile wall grid, props and a spatial hash for enemies; enemies still bounce back when hit (knockback + contact back-off) and softly push each other apart. At most 110 enemies are alive, coins older than 24 s or beyond 130 are credited silently.
* **Boss levels** - wave 10 spawns few helpers, wave 20 has no timer; enemies are clamped to the arena so a boss can never leave it.
* **Flow** - hero -> weapon -> wave 1 (the shop opens after every cleared wave, no shop before the first wave).
* Tools: `tools/stress_test.tscn` (110 enemies + 130 coins, prints ms/frame), `tools/revive_test.tscn`, `tools/screenshot.tscn -- game out.png 2 100 "kind:church wide" 3` previews a layout.
