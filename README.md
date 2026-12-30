> [!CAUTION]
> # 🛑 DO NOT CONTACT ME IN GAME ABOUT THIRD-PARTY CONTENT OR ADD-ONS 🛑
> **This means no tells, no party chat, no linkshell chat. Do not bring it up in game at all.**

# Omen

Omen tracker for Windower 4 (FFXI): floor objective, omen count, bonus-objective timer and live progress bars, with an EnemyBar2-style look.

**Version:** 2.0.0
**Original authors:** Braden, Sechs (Omen 1.5, 2017)
**Modernized by:** Linktri @ Asura

## What it shows

Inside Reisenjima Henge (Omen):

- **Floor objective**, turning green when the floor is cleared ("A spectral light flares up")
- **Omens** collected and the **bonus-objective timer** (yellow under 1 minute, red at 0:00)
- **Each bonus objective** with a progress bar:
  - Count objectives (kills, crits, spells, magic bursts, skillchains, WS counts, 500 HP cures) fill as you go: `1. Kills  4/6`
  - Damage objectives (WS, magic burst, non-MB nuke, melee round) are single-hit thresholds: `2. WS Damage  15000+`, full and green once you hit it
  - Green = done, red = failed or time ran out
- Boss and treasure floors (Kin, Gin, Kei, Kyou, Fu, Ou, Craver, Gorger, Thinker, Treasure) hide the bonus list, since they have none

The window only shows in Omen unless you turn on `//omen anywhere`.

## Commands

| Command | What it does |
|---|---|
| `//omen` | Show or hide the window |
| `//omen setup` | Show sample data and drag the window anywhere; run again to save the position |
| `//omen anywhere` | Also show outside Omen (on/off) |
| `//omen size <n>` | Font size (the header is one larger) |
| `//omen width <n>` | Bar width in pixels |
| `//omen sound` | Floor-clear sounds on/off |
| `//omen reset` | Clear the tracked objectives |
| `//omen help` | List the commands in game |

## Sounds

Drop `big_clear.wav` (floor cleared) and/or `small_clear.wav` (a bonus objective completed) into the addon folder to hear them. Missing files are skipped silently.

## Settings

`data/settings.xml` is created on first load: position, font (Grammara by default, like EnemyBar2), sizes, bar width, `show_anywhere`, `sounds`, and colors (header, text, good, bad, warn, bar, bar_bg) as red/green/blue values.

## Changes from Omen 1.5

- EnemyBar2-style display: bold stroked text, textured progress bars per objective, colored timer
- Failed objectives are detected from the game's "You have failed to..." messages (1.5 only went red when time ran out)
- Each message is matched once and the window redraws once (1.5 redrew up to 14 times per message)
- Objective numbers outside 1–10 no longer crash the addon; numbers with commas (15,000) are read correctly
- Only Omen's own message channel is read, and only while in Omen
- Window position is saved after dragging; settings are grouped (pos, colors) instead of separate R/G/B keys
- Boss-floor detection matches whole words, so "Fu" can't match inside another word
- Sounds only play if the files exist; new `sound` toggle
- No globals; commands and help added

## Credits

Original Omen by Braden and Sechs (BSD 3-Clause, see `LICENSE`). Bar textures from EnemyBar2.
