# Silver Empire — Civilization VI Mod

> A fan-made Civilization VI mod introducing the **Silver Empire** of the elves from the Chinese web novel *Sword of Dawnbreaker (黎明之剑)*.

[![Steam Workshop](https://img.shields.io/badge/Steam-Workshop-blue?logo=steam)](https://steamcommunity.com/sharedfiles/filedetails/?id=3853790478)
![Civ VI](https://img.shields.io/badge/Civilization_VI-Gathering_Storm-green)
![Lua](https://img.shields.io/badge/language-Lua-blue)

---

## Overview

This mod adds the **Silver Empire**, led by Empress **Belsetia Morningstar**. It is a diplomatic and cultural civilization that lives in the forest: Woods and Rainforest feed its cities, the Ancestral Forest turns them into Faith, and Forest Rangers raise Watchtowers abroad that earn Diplomatic Favor. Late in the game the empire can repair the Sacred Stars Temple, an ancient floating fortress.

It belongs to the Sword of Dawnbreaker series. See the [series collection](https://steamcommunity.com/workshop/filedetails/?id=3830009835) on the Steam Workshop.

---

## Civilization Features

### Civilization Ability: *Lost Legacy of the Primordial Elves*

- **+1 Food** and **+1 Culture** on Woods and Rainforest.
- Districts and wonders do not remove Woods or Rainforest. Those built on Woods give **+1 Amenity**.
- **-30% growth** in cities whose City Center is not on Woods or Rainforest.
- Builders can plant Woods after Mysticism.
- Starts with 2 random technologies and 2 random civics of the current era, plus 1 of each from the next era.

---

### Unique District: Ancestral Forest

| Attribute | Value |
|---|---|
| Replaces | Holy Site |
| Unlock | Astrology |
| Cost | 27 base, half the Holy Site |
| Adjacency | Standard Faith bonus from Woods and Rainforest |
| Purchase | The city can buy civilian units with Faith |
| After Conservation | +4 Tourism from each adjacent Woods and Rainforest tile |

---

### Unique Unit: Forest Ranger

| Attribute | Value |
|---|---|
| Role | Ranged recon unit |
| Unlock | Archery |
| Strength | 15 melee, 25 ranged, range 2 |
| Upgrades with technology | +15 ranged after Machinery, +20 after Rifling, +15 after Ballistics |
| Purchase | Can be bought with Faith, up to the number of finished Ancestral Forests |
| Movement | No extra cost in Woods and Rainforest |
| Silver Hair | Wounds do not lower strength, and +5 Combat Strength below 40% health |
| Watchtower | Each Ranger can build one outside Silver territory |

---

### Unique Unit: Sacred Stars Temple

| Attribute | Value |
|---|---|
| Obtained | Project *Retrofit Deep Power Chamber* after Machinery, once per game |
| Strength | 50 melee, 60 ranged, range 2, 1 Movement |
| After Ballistics | 70 / 85 |
| After Advanced Ballistics | 100 / 90 |
| While it stands | Ancestral Forest cities +5% / 10% / 15% Faith, and a random Eureka every 20 / 15 / 10 turns |
| Twilight of the Stars | Crash it: a one-tile blast without fallout, as strong as a nuclear strike, then +5 Combat Strength for all Silver military units for 10 turns |

---

### Unique Improvements

| Improvement | Effect |
|---|---|
| Ancient Fabricator | Unlocked by Masonry, replaces the Lumber Mill. +2 Production on Woods or Rainforest |
| Watchtower | Built by Forest Rangers abroad. Gives vision. A garrisoned unit gets +2 Sight and sees through forests. Neighbouring civilizations count as observed |

---

### Wonders

| Wonder | Effect |
|---|---|
| Tranquil Garden (Silver only) | Available after the Temple falls. All Ancestral Forests +2 Culture and +2 Faith |
| Oath Stone Circle (any civilization) | Diplomatic Service. +2 Diplomatic Victory Points, +1 diplomatic policy slot, +0.25 Alliance Points per turn, +6 opinion from every leader |

---

### Leader: Belsetia Morningstar

#### Ability: *Sacred Alliance*

- **+1 Diplomatic Favor** per turn per declared friend, **+2 more** per ally.
- Each major civilization observed by a foreign Watchtower: **+1 Favor** per turn, +1 Diplomatic Visibility after Diplomatic Service, **+8% Tourism** after Conservation.
- Cannot start wars of aggression. **+1 Diplomatic Victory Point** for each just, defensive or emergency war joined.

#### Agenda: *Keeper of the Sacred Alliance*

- **Likes** civilizations willing to form lasting alliances.
- **Dislikes** those that attack or denounce her friends and allies.

---

### Optional Religion and Hero

- **God of Nature Faith**: a religion any civilization can found.
- **Soldrin Frostleaf** (Heroes & Legends mode): a three-form ranged hero, summonable by the Silver and Cecil Empires only.

### Also Included

The Silver Ledger screen under Reports, loading screen narration in English and Chinese, 20 city names, diplomacy lines from the novel and Civilopedia entries.

---

## Recommended Victory Paths

| Victory Type | Strategy |
|---|---|
| **Diplomatic** | Keep friends and allies, send Rangers to raise Watchtowers, join just wars |
| **Culture** | Let Ancestral Forests and observed civilizations raise Tourism after Conservation |

**Early game tip:** expand into Woods and Rainforest for the extra base yields.

---

## Installation

### Steam Workshop *(recommended)*

1. Subscribe on the [Steam Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3853790478).
2. Launch Civilization VI → **Additional Content** → enable **Silver Empire**.

### Manual Installation

1. Build `src/TSODSilverEmpire.civ6proj` with the Civ VI SDK (ModBuddy or MSBuild). The `src/` folder itself is not a ready-to-play mod folder.
2. Copy the built `TSODSilverEmpire` folder to your Civ VI mods directory:
   - **Windows:** `%USERPROFILE%\Documents\My Games\Sid Meier's Civilization VI\Mods\`
   - **macOS:** `~/Library/Application Support/Sid Meier's Civilization VI/Mods/`
3. Launch Civilization VI → **Additional Content** → enable **Silver Empire**.

### Requirements

- **Gathering Storm** ruleset and **Rise and Fall**.
- Soldrin also needs the **Heroes & Legends** mode (Babylon Pack).

---

## Compatibility

- **Cecil Empire:** Belsetia and Gawain Cecil get +6 opinion of each other, and she has her own lines for a Gawain player.
- **Sorin Giant Tree:** Belsetia favors the wonder, and woods under Silver districts and wonders get the tree's woods bonus.
- **Heroes & Legends:** the mod replaces the hero popup and unit flag scripts in that mode. Better Builder Charges Tracking is compatible.
- Multiplayer is untested.

If you find a conflict, please open an issue with your mod list and the `Database.log` and `Lua.log` files.

---

## Credits

| Contribution | Source |
|---|---|
| Source material & lore | Original novelist of *Sword of Dawnbreaker* (Yuantong) |
| Base game assets | Firaxis Games / 2K. Unit, district and improvement models reuse or are assembled from official assets |
| Custom models | Sacred Stars Temple, Oath Stone Circle, Tranquil Garden |
| Artwork | Emblem from official setting art. Portraits, backgrounds, moment art, icons, loading screen and narration generated with AI, then processed. Reuse and AI creation permitted by the novel's author |
| Modding tutorials | Hemmelfort, Sukritact, QQ group 711403691 |
| Reference material | Civilopedia, Civilization Fandom |
| Development assistance | The Claude and Gemini model families |

---

## License

This mod is fan-made and non-commercial. All original game assets remain property of Firaxis Games / 2K. Lore and characters are inspired by *Sword of Dawnbreaker* — all credit to the original author.

---

## Feedback & Contributing

Found a bug or have a balance suggestion? [Open an issue](https://github.com/xhw994/tsod-civ6-series/issues).

---

*Also see: [README (中文)](./README_CN.md) · [README (English, Workshop)](./README_EN.md)*
