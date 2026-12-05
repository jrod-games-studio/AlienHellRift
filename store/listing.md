# AlienHellRift – Google Play store listing

Everything you need for **Play Console › Grow users › Store presence › Main store listing**, plus answers for
the other forms. Limits: title 30, short description 80, full description 4000 characters.

---

## English (en-US) – default language

**App name** (28/30)

    AlienHellRift: Rift Survivor

**Short description** (74/80)

    Pick a hero, survive 20 waves of hell aliens, gear up and escape the Rift!

**Full description**

```
It started as a joke at a midnight gathering. A dark psytrance track, tuned to the rhythms of the brain, tore a hole in reality – and four friends fell through. Behind the Rift lies a hell where aliens harvest suffering. They won't let anyone leave.

Pick your hero, survive 20 waves of hell aliens, break the Wardens and find the way out.

FIVE HEROES, FIVE SUPER POWERS
• estrag0n – the Mind-Walker: his handpan trance freezes every alien around him.
• jrxd – Dark Frequency: his psy-signal makes aliens fight for him.
• donjimbo – the Acrobat: a breakdance whirl that smashes everything nearby.
• voozaah – Gunhead Brute: horror rap so brutal that enemies explode.
• VMaschine – the Soul Inhaler: breathes in alien souls and heals herself. Unlock her for a run with a short video.

SURVIVE THE WAVES
• 20 waves with randomly built levels: halls, churches, groves and BSP rooms
• 13 kinds of aliens – chargers, shooters, splitters, summoners – and two bosses
• Destroyable alien props, power-ups for rage, speed, shield and healing
• Level up and upgrade your hero's super power

GEAR UP IN THE SHOP
• Over 30 guns and melee weapons with four upgrade levels each – from the Rift Repeater to the Hellbloom Flower Sticks
• Over 40 items that change your stats
• Live stat bars show what every purchase does to your hero

AND MORE
• Dress room: recolour your hero and add crowns, shades, rubber ducks and more
• Google Play Games leaderboard and a local highscore list
• Hand-made pixel art, juicy effects, music by CXMD JRXD
• Short sessions, playable offline

Free to play. Optional rewarded videos give you an extra revive or let you play VMaschine. No in-app purchases.
```

---

## Deutsch (de-DE) – translation

**App-Name** (28/30)

    AlienHellRift: Rift-Survivor

**Kurzbeschreibung** (75/80)

    Wähle einen Helden, überlebe 20 Wellen Höllen-Aliens und entkomme dem Riss!

**Vollständige Beschreibung**

```
Es fing als Witz auf einer Mitternachtsparty an. Ein düsterer Psytrance-Track, abgestimmt auf die Rhythmen des Gehirns, riss ein Loch in die Wirklichkeit – und vier Freunde fielen hindurch. Hinter dem Riss liegt eine Hölle, in der Aliens Leid ernten. Sie lassen niemanden gehen.

Wähle deinen Helden, überlebe 20 Wellen Höllen-Aliens, besiege die Wächter und finde den Ausgang.

FÜNF HELDEN, FÜNF SUPERKRÄFTE
• estrag0n – der Geistwanderer: seine Handpan-Trance friert jedes Alien in der Nähe ein.
• jrxd – Dark Frequency: sein Psy-Signal lässt Aliens für ihn kämpfen.
• donjimbo – der Akrobat: ein Breakdance-Wirbel, der alles in der Nähe zerschmettert.
• voozaah – Gunhead Brute: Horror-Rap, so brutal, dass Gegner explodieren.
• VMaschine – die Seelentrinkerin: atmet Alien-Seelen ein und heilt sich damit. Mit einem kurzen Video für einen Durchgang freischalten.

ÜBERLEBE DIE WELLEN
• 20 Wellen mit zufällig gebauten Levels: Hallen, Kirchen, Haine und Raumlabyrinthe
• 13 Alien-Arten – Stürmer, Schützen, Spalter, Beschwörer – und zwei Bosse
• Zerstörbare Alien-Pflanzen, Power-ups für Wut, Tempo, Schild und Heilung
• Steige im Level auf und verbessere die Superkraft deines Helden

RÜSTE DICH IM SHOP AUS
• Über 30 Schuss- und Nahkampfwaffen mit je vier Stufen – vom Rift Repeater bis zu den Hellbloom Flower Sticks
• Über 40 Gegenstände, die deine Werte verändern
• Live-Wertebalken zeigen sofort, was jeder Kauf bewirkt

UND MEHR
• Umkleide: färbe deinen Helden um und gib ihm Kronen, Sonnenbrillen, Quietscheentchen und mehr
• Google-Play-Games-Bestenliste und lokale Highscore-Liste
• Handgemachte Pixel-Art, satte Effekte, Musik von CXMD JRXD
• Kurze Runden, offline spielbar

Kostenlos spielbar. Freiwillige Belohnungsvideos geben dir eine zusätzliche Wiederbelebung oder schalten VMaschine frei. Keine In-App-Käufe.
```

---

## Graphics (folder `store/`)

| Play Console field | File | Format |
|---|---|---|
| App icon | `store/icon/icon_512.png` | 512×512 PNG |
| Feature graphic | `store/feature_graphic_1024x500.png` | 1024×500 PNG, no transparency |
| Phone screenshots (2–8) | `store/screenshots/01…08_*.png` | 1920×1080 PNG (16:9 landscape), no transparency |
| 7" and 10" tablet screenshots (optional) | the same files | |

Vector icon: `store/icon/icon.svg`. More sizes: `icon_256.png`, `icon_1024.png`. The launcher icons inside the app
(`Assets/Icon/`) are set in the Android export preset. Regenerate everything with
`python3 tools/art/store_assets.py`; screenshots with `tools/screenshot.tscn` (see README).

---

## Other Play Console settings

**App category:** Game › Action (alternative: Arcade).
**Tags:** Roguelike, Shooter, Pixel art, Arcade, Offline.
**Contact details:** e-mail (required), website `https://jrod-games-studio.github.io/AlienHellRift/`.
**Privacy policy:** `https://jrod-games-studio.github.io/AlienHellRift/privacy.html`
**Ads:** Yes, the app contains ads. **In-app purchases:** none.

**Content rating (IARC questionnaire)** – answer truthfully; for this game:
violence = yes, fantasy/cartoon violence against non-human creatures, with blood/gore effects (splatter, gibs);
no sexual content, no gambling, no drugs, no user-generated content, no chat; shares no location; rewarded ads.

**Target audience:** 13 and older (not designed for children). This matches the privacy policy.

**Data safety form** (what the Google SDKs in the app do):

| Question | Answer |
|---|---|
| Does your app collect or share user data? | Yes (through Google AdMob and Google Play Games Services) |
| Data encrypted in transit? | Yes |
| Can users request deletion? | Data is held by Google; local data is deleted with the app. Answer according to your process (e.g. requests by e-mail) |
| **Device or other IDs** (advertising ID) | Collected **and shared**, purposes: Advertising or marketing, Analytics, Fraud prevention/security. Not optional (ads), processed ephemerally: no |
| **App activity › App interactions** (ad interactions) | Collected, purposes: Advertising, Analytics |
| **App activity › Other user-generated content / In-game scores** | Collected (leaderboard scores via Play Games), purpose: App functionality |
| **Personal info › User IDs** (Play Games player ID) | Collected, purpose: App functionality (leaderboard) |
| **App info and performance › Crash logs / Diagnostics** | Collected by AdMob, purposes: Analytics, Fraud prevention |
| Location | Approximate location is derived from the IP address by AdMob → *Approximate location*, purposes: Advertising, Fraud prevention |

Google's guidance for apps with AdMob: https://support.google.com/admob/answer/11019749 – check it when you fill in the
form, Google updates it now and then.
