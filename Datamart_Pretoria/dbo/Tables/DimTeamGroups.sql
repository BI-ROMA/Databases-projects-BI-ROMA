CREATE TABLE [dbo].[DimTeamGroups] (
    [IdTeamGroup]   SMALLINT      IDENTITY (0, 1) NOT NULL,
    [TeamGroupCode] VARCHAR (20)  NOT NULL,
    [TeamGroupName] VARCHAR (100) NULL,
    [IsActive]      CHAR (1)      NULL,
    [CreateDate]    DATETIME      NULL,
    [UpdateDate]    DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimTeamGroups_TeamGroupCode]
    ON [dbo].[DimTeamGroups]([TeamGroupCode] ASC);
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [DF_DimTeamGroups_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [DF_DimTeamGroups_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [PK_DimTeamGroups] PRIMARY KEY CLUSTERED ([IdTeamGroup] ASC);
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [CK_DimTeamGroups_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimTeamGroups_log]
ON [dbo].[DimTeamGroups]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimTeamGroups', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdTeamGroup) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdTeamGroup = i.IdTeamGroup FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdTeamGroup = i.IdTeamGroup FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
END;
GO
