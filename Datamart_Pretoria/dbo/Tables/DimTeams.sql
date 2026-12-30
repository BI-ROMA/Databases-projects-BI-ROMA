CREATE TABLE [dbo].[DimTeams] (
    [IdTeam]       SMALLINT      IDENTITY (0, 1) NOT NULL,
    [TeamCode]     VARCHAR (20)  NOT NULL,
    [TeamName]     VARCHAR (100) NULL,
    [IdTeamGroup]  SMALLINT      NOT NULL,
    [IdBranch]     SMALLINT      NOT NULL,
    [IdTerritory]  SMALLINT      NOT NULL,
    [IdSupervisor] SMALLINT      NOT NULL,
    [IsActive]     CHAR (1)      NULL,
    [CreateDate]   DATETIME      NULL,
    [UpdateDate]   DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimTeams_TeamCode]
    ON [dbo].[DimTeams]([TeamCode] ASC);
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [FK_DimTeams_DimTeamGroups] FOREIGN KEY ([IdTeamGroup]) REFERENCES [dbo].[DimTeamGroups] ([IdTeamGroup]);
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [FK_DimTeams_DimBranches] FOREIGN KEY ([IdBranch]) REFERENCES [dbo].[DimBranches] ([IdBranch]);
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [FK_DimTeams_DimTerritories] FOREIGN KEY ([IdTerritory]) REFERENCES [dbo].[DimTerritories] ([IdTerritory]);
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [FK_DimTeams_DimSupervisors] FOREIGN KEY ([IdSupervisor]) REFERENCES [dbo].[DimSupervisors] ([IdSupervisor]);
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [DF_DimTeams_IdTeamGroup] DEFAULT ((0)) FOR [IdTeamGroup];
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [DF_DimTeams_IdBranch] DEFAULT ((0)) FOR [IdBranch];
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [DF_DimTeams_IdTerritory] DEFAULT ((0)) FOR [IdTerritory];
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [DF_DimTeams_IdSupervisor] DEFAULT ((0)) FOR [IdSupervisor];
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [DF_DimTeams_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [DF_DimTeams_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [PK_DimTeams] PRIMARY KEY CLUSTERED ([IdTeam] ASC);
GO

ALTER TABLE [dbo].[DimTeams]
    ADD CONSTRAINT [CK_DimTeams_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimTeams_log]
ON [dbo].[DimTeams]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimTeams', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdTeam) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdTeam = i.IdTeam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdTeam = i.IdTeam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
