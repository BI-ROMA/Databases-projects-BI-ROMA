CREATE TABLE [dbo].[DimPortfolios] (
    [IdPortfolio]    SMALLINT     IDENTITY (0, 1) NOT NULL,
    [PortfolioCode]  VARCHAR (20) NOT NULL,
    [IdTeam]         SMALLINT     NOT NULL,
    [IdChannel]      SMALLINT     NOT NULL,
    [IdSeller]       SMALLINT     NOT NULL,
    [IdSupervisor]   SMALLINT     NOT NULL,
    [IdSalesHead]    SMALLINT     NOT NULL,
    [IsActive]       CHAR (1)     NULL,
    [SellerIsActive] CHAR (1)     NULL,
    [CreateDate]     DATETIME     NULL,
    [UpdateDate]     DATETIME     NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimPortfolios_PortfolioCode]
    ON [dbo].[DimPortfolios]([PortfolioCode] ASC);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [FK_DimPortfolios_DimTeams] FOREIGN KEY ([IdTeam]) REFERENCES [dbo].[DimTeams] ([IdTeam]);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [FK_DimPortfolios_DimChannels] FOREIGN KEY ([IdChannel]) REFERENCES [dbo].[DimChannels] ([IdChannel]);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [FK_DimPortfolios_DimSellers] FOREIGN KEY ([IdSeller]) REFERENCES [dbo].[DimSellers] ([IdSeller]);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [FK_DimPortfolios_DimSupervisors] FOREIGN KEY ([IdSupervisor]) REFERENCES [dbo].[DimSupervisors] ([IdSupervisor]);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [FK_DimPortfolios_DimSalesHeads] FOREIGN KEY ([IdSalesHead]) REFERENCES [dbo].[DimSalesHeads] ([IdSalesHead]);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_IdTeam] DEFAULT ((0)) FOR [IdTeam];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_IdChannel] DEFAULT ((0)) FOR [IdChannel];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_IdSeller] DEFAULT ((0)) FOR [IdSeller];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_IdSupervisor] DEFAULT ((0)) FOR [IdSupervisor];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_IdSalesHead] DEFAULT ((0)) FOR [IdSalesHead];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [DF_DimPortfolios_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [PK_DimPortfolios] PRIMARY KEY CLUSTERED ([IdPortfolio] ASC);
GO

ALTER TABLE [dbo].[DimPortfolios]
    ADD CONSTRAINT [CK_DimPortfolios_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimPortfolios_log]
ON [dbo].[DimPortfolios]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimPortfolios', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdPortfolio) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdPortfolio = i.IdPortfolio FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdPortfolio = i.IdPortfolio FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
