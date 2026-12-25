-- Names of the luxury copy resources (Core/TsoDTL_Dynamic.sql): the luxury's own name plus the copy mark, by nested text reference.
-- The localization database cannot read Resources, so every LOC_RESOURCE_<name>_NAME tag gets a copy tag; the unused ones are inert.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
SELECT 'zh_Hans_CN', 'LOC_TSOD_TALRONDE_COPY_' || substr(Tag, 14, length(Tag) - 18) || '_NAME', '{' || Tag || '}（分部副本）'
FROM (SELECT DISTINCT Tag FROM LocalizedText WHERE Tag LIKE 'LOC\_RESOURCE\_%\_NAME' ESCAPE '\');

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
SELECT 'en_US', 'LOC_TSOD_TALRONDE_COPY_' || substr(Tag, 14, length(Tag) - 18) || '_NAME', '{' || Tag || '} (Branch Copy)'
FROM (SELECT DISTINCT Tag FROM LocalizedText WHERE Tag LIKE 'LOC\_RESOURCE\_%\_NAME' ESCAPE '\');
