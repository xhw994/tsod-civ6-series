-- InGame UpdateDatabase (criteria TsoDSE_Expansion2), always loaded like Typhon's War God Faith.
INSERT INTO Types (Type, Kind)
VALUES ('RELIGION_TSOD_SILVER_AMORN', 'KIND_RELIGION');

INSERT INTO Religions (ReligionType, Name, IconString, Pantheon, RequiresCustomName, Color)
VALUES ('RELIGION_TSOD_SILVER_AMORN', 'LOC_RELIGION_TSOD_SILVER_AMORN', 'Am', 0, 0, 'COLOR_RELIGION_TSOD_SILVER_AMORN');

INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES ('MOMENT_ILLUSTRATION_RELIGION', 'MOMENT_DATA_RELIGION', 'RELIGION_TSOD_SILVER_AMORN', 'PM_FoundedReligion_TsoDSE_Amorn');
