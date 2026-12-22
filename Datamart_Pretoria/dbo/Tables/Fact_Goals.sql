CREATE TABLE [dbo].[Fact_Goals] (
    [DateKey]          INT             NOT NULL,
    [Period]           CHAR (6)        NOT NULL,
    [IdPortfolio]      SMALLINT        NOT NULL,
    [IdTeam]           SMALLINT        NOT NULL,
    [IdTeamGroup]      SMALLINT        NOT NULL,
    [IdTerritory]      SMALLINT        NOT NULL,
    [IdChannel]        SMALLINT        NOT NULL,
    [IdSupplier]       SMALLINT        NOT NULL,
    [IdClassification] SMALLINT        NOT NULL,
    [IdProduct]        SMALLINT        NOT NULL,
    [IdSeller]         SMALLINT        NOT NULL,
    [IdSupervisor]     SMALLINT        NOT NULL,
    [IdSalesHead]      SMALLINT        NOT NULL,
    [GoalTotal]        NUMERIC (19, 6) NOT NULL,
    [SaleFactor]       NUMERIC (19, 10) NOT NULL,
    [GoalxLine]        NUMERIC (19, 6) NOT NULL,
    [CreateDate]       DATETIME        NULL,
    [UpdateDate]       DATETIME        NULL
);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimPortfolios] FOREIGN KEY ([IdPortfolio]) REFERENCES [dbo].[DimPortfolios] ([IdPortfolio]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimTeams] FOREIGN KEY ([IdTeam]) REFERENCES [dbo].[DimTeams] ([IdTeam]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimTeamGroups] FOREIGN KEY ([IdTeamGroup]) REFERENCES [dbo].[DimTeamGroups] ([IdTeamGroup]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimTerritories] FOREIGN KEY ([IdTerritory]) REFERENCES [dbo].[DimTerritories] ([IdTerritory]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimChannels] FOREIGN KEY ([IdChannel]) REFERENCES [dbo].[DimChannels] ([IdChannel]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimSuppliers] FOREIGN KEY ([IdSupplier]) REFERENCES [dbo].[DimSuppliers] ([IdSupplier]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimClassifications] FOREIGN KEY ([IdClassification]) REFERENCES [dbo].[DimClassifications] ([IdClassification]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimProducts] FOREIGN KEY ([IdProduct]) REFERENCES [dbo].[DimProducts] ([IdProduct]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimSellers] FOREIGN KEY ([IdSeller]) REFERENCES [dbo].[DimSellers] ([IdSeller]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimSupervisors] FOREIGN KEY ([IdSupervisor]) REFERENCES [dbo].[DimSupervisors] ([IdSupervisor]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [FK_Fact_Goals_DimSalesHeads] FOREIGN KEY ([IdSalesHead]) REFERENCES [dbo].[DimSalesHeads] ([IdSalesHead]);
GO

ALTER TABLE [dbo].[Fact_Goals]
    ADD CONSTRAINT [PK_Fact_Goals] PRIMARY KEY CLUSTERED ([DateKey] ASC, [IdPortfolio] ASC, [IdSupplier] ASC, [IdProduct] ASC);
GO
