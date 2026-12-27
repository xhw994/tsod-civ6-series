-- Q3 A2/B probe (#79), harness only (overlay.py --probe-units): variants of base units for the stacking and melee trials.
UPDATE Units SET Stackable = 1 WHERE UnitType = 'UNIT_WARRIOR';
UPDATE Units SET FormationClass = 'FORMATION_CLASS_SUPPORT' WHERE UnitType = 'UNIT_SLINGER';
-- The dragon's numbers on a ranged-class and on a melee-class unit.
UPDATE Units SET Combat = 37, RangedCombat = 32, Range = 2, BaseMoves = 3 WHERE UnitType IN ('UNIT_CROSSBOWMAN', 'UNIT_SWORDSMAN');
