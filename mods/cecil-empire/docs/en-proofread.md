# English proofreading: `src/Texts/*.sql` (en_US)

> 10-27, applied (commit after 18662da). Matching zh changes: civ ability line breaks, open-borders reply, 外交能见度. Each row gives the full replacement text. Double apostrophes (`''`) when pasting into SQL.

Scope: all 223 English strings (`BaseGameText`), including the Bureau Chief texts added on 10-27. zh_Hans_CN has the same 223 tags.

Checked against the official en_US text in the game files (Base and DLC `Text/en_US`), the Typhon mod's agreed terms (shared world, so the two mods should match), and the game data (does the text say what the mod does?). Official text is American English.

Tags: **Bug** (renders wrong in game), **Accuracy** (says something the data does not do), **Term**, **Consistency**, **Grammar**, **Idiom**, **Style**. *(optional)* = polish.

**Findings: 38 strings.** 2 bugs, 4 accuracy, 9 term/consistency, the rest grammar, idiom and style.

## Bugs

| LOC tag | Current text | Proposed text | Reason |
|---|---|---|---|
| `LOC_TRAIT_CIVILIZATION_TSOD_CECIL_EMPIRE_DESCRIPTION` | `{LOC_TSOD_QUARRY_BONUS_TECH_DESCRIPTION}{LOC_TSOD_NITER_MINE_BONUS_FAITH_DESCRIPTION}Upon first completing a special district, or a campus building for the first time, receive a unique Great Person of Cecil.` | `The first time each specialty district or Campus building is completed, receive a unique Great Person of Cecil.[NEWLINE]{LOC_TSOD_QUARRY_BONUS_TECH_DESCRIPTION}[NEWLINE]{LOC_TSOD_NITER_MINE_BONUS_FAITH_DESCRIPTION}` | [Bug] The three sentences are glued together with no space: "…quarries.+3 faith…Niter.Upon first…". The main ability goes first, as in the README. Add the same `[NEWLINE]`s to the zh string. |
| `LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_GAWAIN_CECIL_ANY` | Gawain Cecil greets you. | Our roads are open. Let knowledge travel along them. | [Bug] This is the reply when Gawain accepts your open borders request, but it repeats the greeting. The zh string has the same copy (高文·塞西尔向你问好); suggested zh: 道路已经敞开，让知识沿着它流动吧。 |

## Accuracy

| LOC tag | Current text | Proposed text | Reason |
|---|---|---|---|
| `LOC_TRAIT_LEADER_TSOD_GAWAIN_CECIL_DESCRIPTION` | …Furthermore, Cecil's Great People enhance the point output for their respective type in their recruitment region. | …Furthermore, Cecil's Great People boost Great Person point output of their type in the district that granted them. | [Accuracy] 区域 here means district, not region. Rest of the string unchanged. |
| `LOC_PROMOTION_TSOD_CE_SHADOW_AUTHORITY_DESCRIPTION` | Can move after attacking. +1 diplomatic rank with all civilizations. | Can move after attacking. +1 diplomatic visibility with all civilizations. | [Accuracy/Term] The modifier is `MODIFIER_PLAYER_ADD_DIPLO_VISIBILITY`; the game calls it diplomatic visibility. zh 外交等级 → 外交能见度. |
| `LOC_PROMOTION_TSOD_CE_NIGHT_MISTRESS_DESCRIPTION` | +1 sight range, reveals invisible units within the vision range. | +1 sight range. Reveals stealthed units within sight range. | [Accuracy/Term] Units are stealthed, not invisible (official: "Only adjacent enemy units can reveal this unit"). Comma splice fixed. |
| `LOC_GREATPERSON_SIEGE_UNIT_ATTACK_DAMAGE_BUFF_ATTACH_DESCRIPTION` | +3 [ICON_Bombard] Bombard Strength to siege units vs. units, instead of the debuff. | Siege units attacking units get +3 [ICON_Bombard] Bombard Strength instead of the usual penalty. | [Clarity] "vs. units, instead of the debuff" is hard to parse. |

## Terms and consistency

| LOC tag | Current text | Proposed text | Reason |
|---|---|---|---|
| `LOC_CIVILIZATION_TSOD_CECIL_EMPIRE_ADJECTIVE` | Cecil Empire's | Cecilian | [Term] Official adjectives are demonyms (Roman, American, Aztec), and the game puts them in front of nouns ("Cecilian city"). Typhon uses "Typhonian". |
| `LOC_UNIT_TSOD_GORGON_PLATFORM_DESCRIPTION` | Cecil's unique Atomic era support unit, replaces the Drone. Adds +1 [ICON_Range] range and +5 [ICON_Strength] bombard strength to siege units within 1 hex. Can heal adjacent units. | Cecilian unique Atomic era support unit that replaces the Drone. Siege units within 1 tile get +1 [ICON_Range] Range and +5 [ICON_Bombard] Bombard Strength. Can heal adjacent units. | [Term] Official pattern "X unique … unit that replaces…"; the game says tile, not hex; Bombard Strength has its own icon. |
| `LOC_TSOD_GORGON_PLATFORM_SIEGE_BONUS_DESCRIPTION` | +1 [ICON_Range] range and +5 [ICON_Strength] bombard strength to siege units adjacent to Gorgon Platform. | +1 [ICON_Range] Range and +5 [ICON_Bombard] Bombard Strength to siege units adjacent to a Gorgon Platform. | [Consistency] Capitals and icon as above; article added. |
| `LOC_TSOD_GORGON_PLATFORM_SIEGE_BONUS_MODIFIER` | +{1_Amount} bombard strength adjacent to Gorgon Platform. | +{1_Amount} Bombard Strength from an adjacent Gorgon Platform. | [Consistency] Combat preview line; matches official "+{1_Amount} from …" wording. |
| `LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_GAWAIN_CECIL_CHAPTER_HISTORY_PARA_4` | After slaying the War God, Gawain united all races on the continent, established the "Theocracy Council," … | After slaying the God of War, Gawain united all races on the continent, established the Theocratic Council, … | [Term] Typhon fixed 战神 = God of War and 神权理事会 = Theocratic Council. Both mods describe the same events. |
| `LOC_PEDIA_GREATPEOPLE_PAGE_GREAT_PERSON_INDIVIDUAL_TSOD_CE_LEITE_AVIKEN_CHAPTER_HISTORY_PARA_2` | …In time he became the leader of the White Knights and Grand Patriarch of the new faith. | …In time he became the leader of the White Knights and Great Patriarch of the new faith. | [Consistency] His class is "Great Patriarch of Cecil" and his aura is "Guidance of the Great Patriarch". |
| `LOC_LOADING_INFO_LEADER_TSOD_GAWAIN_CECIL` | …lead this world against the Mana Tide… | …lead this world against the mana tide… | [Consistency] Lower case everywhere else (civ and leader pedia). *(optional: capitalize all instead)* |
| `LOC_PROMOTION_TSOD_CE_MASTER_THIEF_DESCRIPTION` | +15 [ICON_Strength] combat strength against wounded enemies. | +15 [ICON_Strength] Combat Strength against wounded enemies. | [Consistency] Game term is capitalized. |
| `LOC_PROMOTION_TSOD_CE_SHADOW_CHOSEN_DESCRIPTION` / `…SHADOW_CREATURE_DESCRIPTION` | +1 [ICON_Movement] movement. … / …Ignore movement penalties from all terrain types. | +1 [ICON_Movement] Movement. … / …Ignores movement penalties from all terrain. | [Consistency/Grammar] Capital M; "Ignores" to match "Can see…", "Heals…". |

## Effect texts: grammar and style

| LOC tag | Current text | Proposed text | Reason |
|---|---|---|---|
| `LOC_TSOD_QUARRY_BONUS_TECH_DESCRIPTION` | +1 [ICON_Science] science to improved quarries. | Quarries provide +1 [ICON_Science] Science. | [Style] Capital S; a Quarry is already an improvement. |
| `LOC_TSOD_NITER_MINE_BONUS_FAITH_DESCRIPTION` | +3 [ICON_Faith] faith to correctly improved Niter. | Mined Niter provides +3 [ICON_Faith] Faith. | [Style] "correctly improved" = the right improvement, which for Niter is a Mine. |
| `LOC_GREATPERSON_CITY_POPULATION_RELIGIOUS_YIELD_ATTACH_DESCRIPTION` | If this city follows any religion, +0.5 [ICON_Faith] faith yield per population. | If this city follows a Religion, +0.5 [ICON_Faith] Faith per Citizen. | [Term] Official texts say "per Citizen" and capitalize Religion and Faith. |
| `LOC_GREATPERSON_DUMMY_TSOD_CE_KAMEL_SLAYEN_INSPIRATION_DESCRIPTION` | Trigger an [ICON_CivicBoosted] Inspiration moment for the Cultural Heritage civic. | Triggers the [ICON_CivicBoosted] Inspiration moment for the Cultural Heritage civic. | [Consistency] Official: "Triggers the [ICON_TechBoosted] Eureka moment for the Computers technology." |
| `LOC_GREATPERSON_ELECTRICITYTECHBOOST_DESCRIPTION` | Trigger a [ICON_TechBoosted] Eureka moment for the Electricity technology. | Triggers the [ICON_TechBoosted] Eureka moment for the Electricity technology. | [Consistency] Same. |
| `LOC_GREATPERSON_GRANT_TECHNOLOGY_MATHEMATICS_DESCRIPTION` | Instantly complete the Mathematics technology. | Instantly completes the Mathematics technology. | [Consistency] Third person, like Rebecca's "Instantly completes…". |
| `LOC_GREATPERSON_GRANT_BUILDING_TSOD_MANA_OBELISK_DESCRIPTION` | Construct a Mana Obelisk in the City Center. | Constructs a Mana Obelisk in the City Center. | [Consistency] Same. |
| `LOC_GREATPERSON_GRANT_INFLUENCE_TOKEN_DESCRIPTION` | Gain 1 [ICON_Envoy] envoy. | Grants 1 [ICON_Envoy] Envoy. | [Consistency] Official "Grants…", capital Envoy. |
| `LOC_GREATPERSON_GRANT_LUXURY_POTION_DESCRIPTION` | Grants 2 [ICON_RESOURCE_TSOD_CE_POTION] Potion, a uniquely manufactured… | Grants 2 [ICON_RESOURCE_TSOD_CE_POTION] Potions, a uniquely manufactured… | [Grammar] Plural (official: "Grants 2 Toys"). |
| `LOC_GREATPERSON_SIEGE_UNIT_ATTACK_RANGE_ATTACH_DESCRIPTION` | +1 [ICON_Range] range to siege units. | +1 [ICON_Range] Range to siege units. | [Consistency] Capital. |
| `LOC_GREATPERSON_SINGLE_CITY_ADD_4_SCIENCE_DESCRIPTION` | The city gains +4 [ICON_Science] Science. | +4 [ICON_Science] Science in this city. | [Consistency] Same wording as Santis's active text. |
| `LOC_DIPLO_WARNING_LEADER_TSOD_GAWAIN_CECIL_REASON_ANY` | (You are weak in Science.) | (You are weak in Science) | [Consistency] The kudo reason has no full stop, nor do official reasons. |

## Dialogue and pedia: grammar and idiom

| LOC tag | Current text | Proposed text | Reason |
|---|---|---|---|
| `LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_GAWAIN_CECIL_ANY` | You have never really looked down to see the humble people. | You have never truly looked down at the common people. | [Idiom] "looked down to see" is awkward; "humble people" is rare. |
| `LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_GAWAIN_CECIL_ANY` | …as long as I ensure that I am the fastest developing one. | …as long as I make sure that I am the one developing fastest. | [Grammar] *(optional)* |
| `LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_GAWAIN_CECIL_ANY` / `…FROM_HUMAN…` | …Any wild beast could do the same. [NEWLINE] (Denouncing you) | …Any wild beast could do the same.[NEWLINE](Denouncing you) | [Style] Stray spaces around `[NEWLINE]` indent the second line. |
| `LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_CECIL_EMPIRE_CHAPTER_HISTORY_PARA_1` | Originally the Cecil territory in the southern Ansu region, the capital is also named Cecil. The first emperor was the legendary hero Gawain Cecil. | The empire began as the Cecil territory in southern Ansu, and its capital still bears the name Cecil. Its first emperor was the legendary hero Gawain Cecil. | [Grammar] Dangling modifier: "Originally the Cecil territory" describes the capital. |
| `LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_CECIL_EMPIRE_CHAPTER_HISTORY_PARA_2` | …opened up territories in the northern border, and established a kingdom, implementing the feudal lord system. The king (of the Moen family) resides in the central capital Silver Castle, with guardianship dukes (East: Loren; West: Franklin; South: Cecil; North: Wilder) guarding the four directions, under which countless fief lords are subordinate. Due to scarce resources, civilization level degraded to be equivalent to the mid-late medieval period. | …settled the lands beyond the northern border, and founded a feudal kingdom. The king, of the House of Moen, ruled from Silver Castle in the capital, while four guardian dukes held the four quarters (East: Loren; West: Franklin; South: Cecil; North: Wilder), each with countless vassal lords beneath them. With resources scarce, civilization fell back to roughly the level of the late Middle Ages. | [Grammar/Idiom] Several unidiomatic phrases ("guardianship dukes", "degraded to be equivalent to"). Start of the sentence unchanged. |
| `LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_CECIL_EMPIRE_CHAPTER_HISTORY_PARA_3` | …and the feudal system had stagnated and decayed, with civilization progress almost at a standstill. | …and the feudal system had stagnated and decayed, bringing the progress of civilization almost to a standstill. | [Grammar] *(optional)* |
| `LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_GAWAIN_CECIL_CHAPTER_HISTORY_PARA_1` | The protagonist of "The Sword Of Dawn," a soul from Earth who crossed over due to a plane crash, awakening as a fixed perspective geostationary satellite floating over a planet. … | The protagonist of "The Sword of Dawn": a soul from Earth who crossed over after a plane crash and awoke as a geostationary satellite with a fixed view, floating above a planet. … | [Grammar] Title case ("of"), "due to" → "after", hyphenation. |
| `LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_GAWAIN_CECIL_CHAPTER_HISTORY_PARA_3` | Gawain later founded the Cecil Empire, served as emperor, while farming and developing magitech, pursued the truth… | Gawain later founded the Cecil Empire and became its emperor. While building up his realm and developing magitech, he pursued the truth… | [Grammar/Idiom] Run-on sentence; "farming" (种田) reads literally in English. |
| `LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_GAWAIN_CECIL_CHAPTER_CAPSULE_BODY` | …finally led all the civilizations on Loren planet towards the stars. … | …finally led all the civilizations of Loren towards the stars. … | [Idiom] "on Loren planet" is not English word order. |
| `LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_GAWAIN_CECIL_CHAPTER_DETAILED_BODY` | …the disadvantage of not being able to build monuments. … | …the disadvantage of not being able to build Monuments. … | [Consistency] Building names are capitalized. |
| `LOC_PEDIA_GREATPEOPLE_PAGE_GREAT_PERSON_INDIVIDUAL_TSOD_CE_KAMEL_SLAYEN_CHAPTER_HISTORY_PARA_1` | Kamel was once a senior adviser to the Gondor mage corps a thousand years ago, and the watcher of the Defiant Fortress. … | A thousand years ago, Kamel was a senior adviser to the Gondor mage corps and the watcher of the Defiers' Fortress. … | [Grammar/Term] "was once … a thousand years ago" doubles the time phrase. 忤逆者 is "Defier" (the Veronica page in the draft uses it too). |

## Left as is

- City and citizen names, the great work quotes, the intro quote and most dialogue: idiomatic enough, and the tone is the author's.
- `LOC_VIZSOURCE_TSOD_SCOUT_AMBER` ("Amber in Her Ultimate State!") is a joke in the original; kept.
- `LOC_GOSSIP_SOURCE_TSOD_SCOUT_AMBER`: format follows the official gossip source strings.
