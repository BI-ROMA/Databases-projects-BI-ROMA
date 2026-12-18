CREATE TABLE [dbo].[DimClassifications] (
    [IdClassification]    SMALLINT      IDENTITY (0, 1) NOT NULL,
    [ClassificationCode]  VARCHAR (50)  NOT NULL,
    [ClassificationName]  VARCHAR (100) NULL,
    [ClassificationLevel] TINYINT       NULL,
    [Code_Line]           VARCHAR (50)  NULL,
    [Name_Line]           VARCHAR (100) NULL,
    [Code_Category]       VARCHAR (50)  NULL,
    [Name_Category]       VARCHAR (100) NULL,
    [Code_Family]         VARCHAR (50)  NULL,
    [Name_Family]         VARCHAR (100) NULL,
    [Code_Content]        VARCHAR (50)  NULL,
    [Name_Content]        VARCHAR (100) NULL,
    [CreateDate]          DATETIME      NULL,
    [UpdateDate]          DATETIME      NULL,
    [IsActive]            CHAR (1)      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimClassifications_ClassificationCode]
    ON [dbo].[DimClassifications]([ClassificationCode] ASC);
GO

ALTER TABLE [dbo].[DimClassifications]
    ADD CONSTRAINT [DF_DimClassifications_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimClassifications]
    ADD CONSTRAINT [DF_DimClassifications_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimClassifications]
    ADD CONSTRAINT [PK_DimClassifications] PRIMARY KEY CLUSTERED ([IdClassification] ASC);
GO


CREATE   TRIGGER [dbo].[trg_DimClassifications_updateDate]
ON [dbo].[DimClassifications]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(UpdateDate) RETURN;   -- evita que el trigger se dispare a sí mismo

    DECLARE @chg TABLE (IdClassification int PRIMARY KEY);   -- filas que realmente cambiaron

    -------- LOG: antes/después de las filas que realmente cambiaron --------
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    OUTPUT CONVERT(int, inserted.RecordId) INTO @chg (IdClassification)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimClassifications', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdClassification) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdClassification = i.IdClassification FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdClassification = i.IdClassification FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
        FROM inserted i
    ) x
    CROSS APPLY (   -- solo los campos que cambiaron: "Campo: antes -> despues | ..."
        SELECT STRING_AGG(CONCAT(a.[key], ': ', ISNULL(a.[value], 'NULL'), ' -> ', ISNULL(n.[value], 'NULL')), ' | ')
        FROM OPENJSON(x.OldData) a
        INNER JOIN OPENJSON(x.NewData) n ON n.[key] = a.[key]
        WHERE NOT EXISTS (SELECT a.[value] INTERSECT SELECT n.[value])
    ) c (Changes)
    WHERE x.OldData <> x.NewData;
    --------------------------------------------------------------------------

    UPDATE t
    SET t.UpdateDate = SYSDATETIME()
    FROM dbo.DimClassifications AS t
    INNER JOIN @chg AS c ON t.IdClassification = c.IdClassification;   -- solo lo que cambió
END;
GO

