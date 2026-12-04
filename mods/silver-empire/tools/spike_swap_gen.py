"""Spike only (branch wip/soldrin-swap-spike): writes a SQL file with two extra hero classes (SOLDRINA, DELIN) whose summon projects can never be built."""
import sys
out = []
A = out.append
for N in ("SOLDRINA", "DELIN"):
    U, H, P = f"UNIT_TSOD_SILVER_HERO_{N}", f"HEROCLASS_TSOD_SILVER_{N}", f"PROJECT_CREATE_HERO_TSOD_SILVER_{N}"
    GS, GE, T = f"GREATWORK_HERO_SYMBOL_TSOD_SILVER_{N}", f"GREATWORK_HERO_EPIC_TSOD_SILVER_{N}", f"CLASS_HERO_TSOD_SILVER_{N}"
    A(f"INSERT INTO Types (Type, Kind) VALUES ('{U}','KIND_UNIT'),('{H}','KIND_HEROCLASS'),('{P}','KIND_PROJECT'),('{GS}','KIND_GREATWORK'),('{GE}','KIND_GREATWORK');")
    A(f"INSERT INTO Tags (Tag, Vocabulary) VALUES ('{T}','ABILITY_CLASS');")
    A(f"INSERT INTO HeroClasses (HeroClassType, UnitType, CreationProjectType, ArtifactGreatWorkType, EpicGreatWorkType, Name, Description) VALUES ('{H}','{U}','{P}','{GS}','{GE}','LOC_SPIKE_{N}','LOC_SPIKE_{N}');")
    for era, c, r in [("CLASSICAL",28,40),("MEDIEVAL",38,50),("RENAISSANCE",48,62),("INDUSTRIAL",60,74),("MODERN",72,88),("ATOMIC",84,102),("INFORMATION",90,108),("FUTURE",94,112)]:
        A(f"INSERT INTO HeroClassProgressions (HeroClassType, EraType, CombatStrength, RangedCombatStrength) VALUES ('{H}','ERA_{era}',{c},{r});")
    A(f"INSERT INTO Units (UnitType, Cost, Combat, RangedCombat, Range, BaseMoves, BaseSightRange, ZoneOfControl, Domain, CanEarnExperience, FormationClass, PromotionClass, Name, Description, MustPurchase, PurchaseYield, CostProgressionModel, CostProgressionParam1) VALUES ('{U}',200,20,32,2,3,3,1,'DOMAIN_LAND',0,'FORMATION_CLASS_LAND_COMBAT','PROMOTION_CLASS_RANGED','LOC_SPIKE_{N}','LOC_SPIKE_{N}',1,'YIELD_FAITH','COST_PROGRESSION_PREVIOUS_COPIES',300);")
    A(f"INSERT INTO Units_MODE (UnitType, ActionCharges) VALUES ('{U}',6);")
    A(f"INSERT INTO Units_XP2 (UnitType, CanFormMilitaryFormation) VALUES ('{U}',0);")
    A(f"INSERT INTO UnitAiInfos (UnitType, AiType) VALUES ('{U}','UNITAI_COMBAT'),('{U}','UNITTYPE_RANGED'),('{U}','UNITTYPE_LAND_COMBAT');")
    A(f"INSERT INTO TypeTags (Type, Tag) VALUES ('{U}','{T}'),('{U}','CLASS_RANGED'),('{U}','CLASS_ALL_ERAS');")
    for k, v in [("LIFESPAN","30"),("CAN_EVER_TRAIN_BARBARIAN","false"),("CAN_EVER_TRAIN_CITY_STATE","false"),("CAN_EVER_TRAIN_FREE_CITY","false"),("IGNORE_PLAYER_STAT_MAX_STRENGTH","true"),("CAN_MOVE_AFTER_PURCHASE","true"),("CAN_TELEPORT_TO_CITY","true")]:
        A(f"INSERT INTO TypeProperties (Type, Name, Value) VALUES ('{U}','{k}','{v}');")
    A(f"INSERT INTO TypeProperties (Type, Name, Value) VALUES ('{P}','COST_PROGRESSION_GROUP','COST_GROUP_HERO_CLAIM_PROJECTS'),('{GS}','GREATWORKOBJECT_IS_RELIGIOUS','true'),('{GE}','GREATWORKOBJECT_IS_RELIGIOUS','true'),('{H}','HERO_LOYALTY_CHANGE_RANGE','2'),('{H}','HERO_LOYALTY_CHANGE_PER_TURN','1');")
    # Never buildable: needs a building that does not exist for this player and is unlocked by no effect.
    A(f"INSERT INTO Projects (ProjectType, Cost, CostProgressionModel, CostProgressionParam1, RequiredBuilding, UnlocksFromEffect, MaxPlayerInstances, Name, ShortName, Description, AdvisorType) VALUES ('{P}',20,'COST_PROGRESSION_PREVIOUS_GROUP_COPIES',120,'BUILDING_MONUMENT',1,1,'LOC_SPIKE_{N}','LOC_SPIKE_{N}','LOC_SPIKE_{N}','ADVISOR_GENERIC');")
    A(f"INSERT INTO GreatWorks (GreatWorkType, GreatWorkObjectType, Name, Tourism) VALUES ('{GS}','GREATWORKOBJECT_HERO','LOC_SPIKE_SYM_{N}',6),('{GE}','GREATWORKOBJECT_HERO','LOC_SPIKE_EPIC_{N}',6);")
    A(f"INSERT INTO GreatWork_YieldChanges (GreatWorkType, YieldType, YieldChange) VALUES ('{GS}','YIELD_FAITH',2),('{GS}','YIELD_CULTURE',2),('{GE}','YIELD_FAITH',2),('{GE}','YIELD_CULTURE',2);")
open(sys.argv[1], "w", encoding="utf-8").write("\n".join(out) + "\n")
txt = []
for N, nm in (("SOLDRINA", "Spike Soldrina"), ("DELIN", "Spike Delin")):
    txt.append(f"('zh_Hans_CN','LOC_SPIKE_{N}','{nm}'),('en_US','LOC_SPIKE_{N}','{nm}'),('zh_Hans_CN','LOC_SPIKE_SYM_{N}','{nm} Wig'),('en_US','LOC_SPIKE_SYM_{N}','{nm} Wig'),('zh_Hans_CN','LOC_SPIKE_EPIC_{N}','{nm} Note'),('en_US','LOC_SPIKE_EPIC_{N}','{nm} Note')")
open(sys.argv[2], "w", encoding="utf-8").write("INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES\n" + ",\n".join(txt) + ";\n")
