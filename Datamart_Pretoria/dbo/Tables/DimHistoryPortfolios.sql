CREATE TABLE [dbo].[DimHistoryPortfolios] (
    [DateKey]        INT      NOT NULL,
    [Period]         CHAR (6) NOT NULL,
    [IdPortfolio]    SMALLINT NOT NULL,
    [IdSeller]       SMALLINT NOT NULL,
    [IdTeam]         SMALLINT NOT NULL,
    [IdChannel]      SMALLINT NOT NULL,
    [IdSupervisor]   SMALLINT NOT NULL,
    [IdSalesHead]    SMALLINT NOT NULL,
    [IsActive]       CHAR (1) NULL,
    [SellerIsActive] CHAR (1) NULL,
    [CreateDate]     DATETIME NULL,
    [UpdateDate]     DATETIME NULL
);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [FK_DimHistoryPortfolios_DimPortfolios] FOREIGN KEY ([IdPortfolio]) REFERENCES [dbo].[DimPortfolios] ([IdPortfolio]);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [FK_DimHistoryPortfolios_DimSellers] FOREIGN KEY ([IdSeller]) REFERENCES [dbo].[DimSellers] ([IdSeller]);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [FK_DimHistoryPortfolios_DimTeams] FOREIGN KEY ([IdTeam]) REFERENCES [dbo].[DimTeams] ([IdTeam]);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [FK_DimHistoryPortfolios_DimChannels] FOREIGN KEY ([IdChannel]) REFERENCES [dbo].[DimChannels] ([IdChannel]);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [FK_DimHistoryPortfolios_DimSupervisors] FOREIGN KEY ([IdSupervisor]) REFERENCES [dbo].[DimSupervisors] ([IdSupervisor]);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [FK_DimHistoryPortfolios_DimSalesHeads] FOREIGN KEY ([IdSalesHead]) REFERENCES [dbo].[DimSalesHeads] ([IdSalesHead]);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [DF_DimHistoryPortfolios_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [DF_DimHistoryPortfolios_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [PK_DimHistoryPortfolios] PRIMARY KEY CLUSTERED ([Period] ASC, [IdPortfolio] ASC);
GO

ALTER TABLE [dbo].[DimHistoryPortfolios]
    ADD CONSTRAINT [CK_DimHistoryPortfolios_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO
