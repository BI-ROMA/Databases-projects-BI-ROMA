CREATE TABLE [dbo].[DimTerritories] (
    [IdTerritory]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [TerritoryCode]      VARCHAR (10)  NOT NULL,
    [TerritoryName]      VARCHAR (100) NULL,
    [TerritoryNameShort] VARCHAR (50)  NULL,
    [ZoneName]           VARCHAR (50)  NULL,
    [RegionName]         VARCHAR (50)  NULL,
    [IdBranch]           SMALLINT      NOT NULL,
    [IsActive]           CHAR (1)      NULL,
    [CreateDate]         DATETIME      NULL,
    [UpdateDate]         DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimTerritories_TerritoryCode]
    ON [dbo].[DimTerritories]([TerritoryCode] ASC);
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [FK_DimTerritories_DimBranches] FOREIGN KEY ([IdBranch]) REFERENCES [dbo].[DimBranches] ([IdBranch]);
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [DF_DimTerritories_IdBranch] DEFAULT ((0)) FOR [IdBranch];
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [DF_DimTerritories_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [DF_DimTerritories_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [PK_DimTerritories] PRIMARY KEY CLUSTERED ([IdTerritory] ASC);
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [CK_DimTerritories_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimTerritories_log]
ON [dbo].[DimTerritories]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Sus nombres, zona y region se corrigen a mano: guarda el antes y el despues de las filas que
    -- realmente cambiaron y les pone UpdateDate. CreateDate y UpdateDate no cuentan como cambio. Los
    -- triggers recursivos estan apagados en la base, asi que el UPDATE de abajo no vuelve a disparar este.
    DECLARE @Changed TABLE (Id smallint PRIMARY KEY, OldData nvarchar(max), NewData nvarchar(max), Changes nvarchar(max));

    INSERT INTO @Changed (Id, OldData, NewData, Changes)
    SELECT x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT i.IdTerritory AS Id,
               (SELECT * FROM deleted  d WHERE d.IdTerritory = i.IdTerritory FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdTerritory = i.IdTerritory FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
        FROM inserted i
    ) x
    CROSS APPLY (   -- solo los campos que cambiaron: "Campo: antes -> despues | ..."
        SELECT STRING_AGG(CONCAT(a.[key], ': ', ISNULL(a.[value], 'NULL'), ' -> ', ISNULL(n.[value], 'NULL')), ' | ')
        FROM OPENJSON(x.OldData) a
        INNER JOIN OPENJSON(x.NewData) n ON n.[key] = a.[key]
        WHERE a.[key] NOT IN ('CreateDate', 'UpdateDate')
          AND NOT EXISTS (SELECT a.[value] INTERSECT SELECT n.[value])
    ) c (Changes)
    WHERE c.Changes IS NOT NULL;

    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene de un SP
           'DimTerritories', CONVERT(nvarchar(100), Id), OldData, NewData, Changes
    FROM @Changed;

    UPDATE t
        SET t.UpdateDate = GETDATE()
    FROM dbo.DimTerritories t
    INNER JOIN @Changed c ON c.Id = t.IdTerritory;
END;
GO
