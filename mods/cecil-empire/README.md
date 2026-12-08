# Cecil Empire — Civilization VI Mod

> A fan-made Civilization VI mod introducing the **Cecil Empire** from the Chinese web novel *Sword of Dawnbreaker (黎明之剑)*.

<!-- Badges -->
[![Steam Workshop](https://img.shields.io/badge/Steam-Workshop-blue?logo=steam)](https://steamcommunity.com/sharedfiles/filedetails/?id=3251898146)
![Civ VI](https://img.shields.io/badge/Civilization_VI-compatible-green)
![Lua](https://img.shields.io/badge/language-Lua-blue)

---

## Overview

This mod adds the **Cecil Empire** civilization to Civilization VI, led by **Gawain Cecil**. Inspired by the web novel *Sword of Dawnbreaker*, the civilization is built around great person recruitment, scientific advancement, and strategic district planning. It suits players who enjoy snowballing through technology while maintaining a credible military threat.

It is one of the mods of the *Sword of Dawnbreaker* series, with the Typhon Empire and Dream City mods. The whole series is in the [Sword of Dawnbreaker series collection](https://steamcommunity.com/workshop/filedetails/?id=3830009835) on the Steam Workshop: subscribe to all of the mods with one click.

---

## Civilization Features

### Civilization Ability: *Quantifying the Truth*

- Quarries provide **+1 Science**.
- Mined Niter provides **+3 Faith**.
- The first time each specialty district or Campus building is completed, receive a **unique Great Person of Cecil** (13 in all; full list in [README_EN.md](README_EN.md)).

---

### Unique Unit: Gorgon Platform

| Attribute | Value |
|---|---|
| Replaces | Drone (support unit) |
| Range bonus to siege units within 1 tile | +1 Range |
| Bombard bonus to siege units within 1 tile | +5 Bombard Strength |
| Passive | Heals adjacent units each turn |

The Gorgon Platform supercharges siege warfare. Position it behind your frontline to amplify bombardment and keep units healthy during prolonged campaigns.

---

### Unique Building: Magic Obelisk

| Attribute | Value |
|---|---|
| Replaces | Monument |
| Unlock | Mathematics |
| Yields | +2 Science, +2 Production, +1 Culture, +1 Amenity, +1 Loyalty per turn; +1 more Culture at maximum Loyalty |
| Adjacency | All districts receive an additional standard adjacency bonus |
| Special | After researching **Electricity**, all buildings receive **doubled base yields** |
| City project | **Convert to Magic Obelisk** replaces an existing Monument after Mathematics, at 2/3 of the building's cost |

The Obelisk delays your early Monument but pays off dramatically in the mid-to-late game. Plan your city layout for maximum district adjacency from the start.

---

### Leader: Gawain Cecil

#### Ability: *Sword of Dawnbreaker*

- Recruiting a great person grants a **+20% yield bonus** in that great person's category.
- Each additional recruit of the **same type** adds another **+10%**, up to a **+100% cap**.
- **All** recruited great people provide a **+5% bonus** to every great person point yield.

The ability rewards committing to specific great person types early and stacking recruits of the same category for exponential returns.

#### Agenda: *Truth Seeker*

- **Likes** civilizations with high Science output.
- **Dislikes** civilizations neglecting Science.

---

## Recommended Victory Paths

| Victory Type | Strategy |
|---|---|
| **Science** | Rush districts → recruit Great Scientists → leverage Obelisk's doubled yields post-Electricity |
| **Domination** | Stack Great Generals + Gorgon Platforms for siege-focused armies; use Science lead for tech advantages |

**Early game tip:** Compensate for the delayed Monument (Obelisk requires Mathematics) by securing an early **Pantheon** with a faith-boosting belief, and settle near quarries or saltpeter for the civilization ability bonuses.

---

## Requirements

Requires the Gathering Storm ruleset, Rise and Fall, the Vietnam and Kublai Khan Pack and the Ethiopia Pack DLC.

---

## Installation

### Steam Workshop *(recommended)*

1. Subscribe on the [Steam Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3251898146).
2. Launch Civilization VI → **Additional Content** → enable **Cecil Empire**.

### Manual Installation

1. Download or clone this repository.
2. Copy the mod folder to your Civ VI mods directory:
   - **Windows:** `%USERPROFILE%\Documents\My Games\Sid Meier's Civilization VI\Mods\`
   - **macOS:** `~/Library/Application Support/Sid Meier's Civilization VI/Mods/`
3. Launch Civilization VI → **Additional Content** → enable **Cecil Empire**.

---

## Compatibility

**Secret Societies mode:** joining the Voidsingers turns Magic Obelisks into Old God Obelisks. The city project **Convert the Old God Obelisk** brings the Magic Obelisk back, at the same cost as the Monument conversion; a great work inside moves to another empty slot first, and with no empty slot the project is taken off the queue. The player has to ALWAYS build the Old God Obelisk first then upgrade; a city with the Magic Obelisk cannot build the Old God Obelisk again. However, it is not recommended to join Voidsingers due to immersion incompatibilities.

Tested against approximately **150 community mods** with no major conflicts detected. Mods that significantly alter:

- Monument yields or replacement buildings
- Drone unit behavior
- Great person point generation formulas

…may interact unexpectedly. Please open an issue if you find a conflict.

---

## Credits

| Contribution | Source |
|---|---|
| Source material & lore | Original novelist of *Sword of Dawnbreaker* |
| Base game assets | Firaxis Games / 2K |
| Unit & building icons | AI-generated + community resources |
| Modding tutorials | Civ VI modding community |
| Compatibility testing | Community playtesters |
| Development assistance | ChatGPT 4.0, Claude Opus/Sonnet 5.5 |

---

## License

This mod is fan-made and non-commercial. All original game assets remain property of Firaxis Games / 2K. Lore and characters are inspired by *Sword of Dawnbreaker* — all credit to the original author.

*See `LICENSE` for details (to be added).*

---

## Feedback & Contributing

Found a bug or have a balance suggestion? [Open an issue](https://github.com/xhw994/TSODCecilEmpire/issues) — all feedback is welcome.

---

*Also see: [README (中文)](./README_CN.md)*
