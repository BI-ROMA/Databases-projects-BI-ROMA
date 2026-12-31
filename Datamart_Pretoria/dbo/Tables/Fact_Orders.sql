CREATE TABLE [dbo].[Fact_Orders] (
    [DateKey]                 INT             NOT NULL,
    [Period]                  CHAR (6)        NOT NULL,
    [IdPortfolio]             SMALLINT        NOT NULL,
    [IdTeam]                  SMALLINT        NOT NULL,
    [IdTeamGroup]             SMALLINT        NOT NULL,
    [IdTerritory]             SMALLINT        NOT NULL,
    [IdChannel]               SMALLINT        NOT NULL,
    [IdSupplier]              SMALLINT        NOT NULL,
    [IdClassification]        SMALLINT        NOT NULL,
    [IdProduct]               SMALLINT        NOT NULL,
    [IdPromotion]             INT             NOT NULL,
    [IdCustomer]              INT             NOT NULL,
    [IdBusinessType]          SMALLINT        NOT NULL,
    [IdUbigeo]                SMALLINT        NOT NULL,
    [IdSeller]                SMALLINT        NOT NULL,
    [IdSupervisor]            SMALLINT        NOT NULL,
    [IdSalesHead]             SMALLINT        NOT NULL,
    [IdSaleType]              SMALLINT        NOT NULL,
    [IdOrder]                 INT             NOT NULL,
    [IdWarehouse]             SMALLINT        NOT NULL,
    [IsBonus]                 SMALLINT        NOT NULL,
    [IsPromotion]             SMALLINT        NOT NULL,
    [Item]                    SMALLINT        NOT NULL,
    [IdUnit]                  SMALLINT        NOT NULL,
    [Pieces]                  INT             NOT NULL,
    [TaxPercent]              NUMERIC (19, 6) NULL,
    [UnitMaxQuantity]         NUMERIC (19, 6) NOT NULL,
    [UnitMinQuantity]         NUMERIC (18, 4) NOT NULL,
    [PriceExIGV]              NUMERIC (19, 6) NULL,
    [PriceIncIGV]             NUMERIC (19, 6) NULL,
    [TotalSaleExIGV]          NUMERIC (19, 6) NULL,
    [TotalSaleIncIGV]         NUMERIC (19, 6) NULL,
    [CostExIGV]               NUMERIC (19, 6) NULL,
    [CostIncIGV]              NUMERIC (19, 6) NULL,
    [TotalCostExIGV]          NUMERIC (19, 6) NULL,
    [TotalCostIncIGV]         NUMERIC (19, 6) NULL,
    [TaxPrice]                NUMERIC (19, 6) NULL,
    [TaxTotalSale]            NUMERIC (19, 6) NULL,
    [TaxCost]                 NUMERIC (19, 6) NULL,
    [TaxTotalCost]            NUMERIC (19, 6) NULL,
    [Weight]                  DECIMAL (19, 6) NULL,
    [UnitMaxNoStock]          NUMERIC (19, 6) NOT NULL,
    [UnitMinNoStock]          NUMERIC (18, 4) NOT NULL,
    [NoStockExIGV]            NUMERIC (19, 6) NULL,
    [NoStockIncIGV]           NUMERIC (19, 6) NULL,
    [DiscountPercentP]        NUMERIC (19, 6) NULL,
    [DiscountPExIGV]          NUMERIC (19, 6) NULL,
    [DiscountPIncIGV]         NUMERIC (19, 6) NULL,
    [PromotionPercent]        NUMERIC (19, 6) NULL,
    [PromotionDiscountExIGV]  NUMERIC (19, 6) NULL,
    [PromotionDiscountIncIGV] NUMERIC (19, 6) NULL,
    [PromotionList]           VARCHAR (2000)  NULL,
    [DiscountPercentF]        NUMERIC (19, 6) NULL,
    [DiscountFExIGV]          NUMERIC (19, 6) NULL,
    [DiscountFIncIGV]         NUMERIC (19, 6) NULL,
    [CreateDate]              DATETIME        NULL,
    [UpdateDate]              DATETIME        NULL
);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimDates] FOREIGN KEY ([DateKey]) REFERENCES [dbo].[DimDates] ([DateKey]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimPortfolios] FOREIGN KEY ([IdPortfolio]) REFERENCES [dbo].[DimPortfolios] ([IdPortfolio]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimTeams] FOREIGN KEY ([IdTeam]) REFERENCES [dbo].[DimTeams] ([IdTeam]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimTeamGroups] FOREIGN KEY ([IdTeamGroup]) REFERENCES [dbo].[DimTeamGroups] ([IdTeamGroup]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimTerritories] FOREIGN KEY ([IdTerritory]) REFERENCES [dbo].[DimTerritories] ([IdTerritory]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimChannels] FOREIGN KEY ([IdChannel]) REFERENCES [dbo].[DimChannels] ([IdChannel]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimSuppliers] FOREIGN KEY ([IdSupplier]) REFERENCES [dbo].[DimSuppliers] ([IdSupplier]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimClassifications] FOREIGN KEY ([IdClassification]) REFERENCES [dbo].[DimClassifications] ([IdClassification]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimProducts] FOREIGN KEY ([IdProduct]) REFERENCES [dbo].[DimProducts] ([IdProduct]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimPromotions] FOREIGN KEY ([IdPromotion]) REFERENCES [dbo].[DimPromotions] ([IdPromotion]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimCustomers] FOREIGN KEY ([IdCustomer]) REFERENCES [dbo].[DimCustomers] ([IdCustomer]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimBusinessType] FOREIGN KEY ([IdBusinessType]) REFERENCES [dbo].[DimBusinessType] ([IdBusinessType]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimUbigeos] FOREIGN KEY ([IdUbigeo]) REFERENCES [dbo].[DimUbigeos] ([IdUbigeo]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimSellers] FOREIGN KEY ([IdSeller]) REFERENCES [dbo].[DimSellers] ([IdSeller]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimSupervisors] FOREIGN KEY ([IdSupervisor]) REFERENCES [dbo].[DimSupervisors] ([IdSupervisor]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimSalesHeads] FOREIGN KEY ([IdSalesHead]) REFERENCES [dbo].[DimSalesHeads] ([IdSalesHead]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimSaleTypes] FOREIGN KEY ([IdSaleType]) REFERENCES [dbo].[DimSaleTypes] ([IdSaleType]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimOrders] FOREIGN KEY ([IdOrder]) REFERENCES [dbo].[DimOrders] ([IdOrder]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimWarehouses] FOREIGN KEY ([IdWarehouse]) REFERENCES [dbo].[DimWarehouses] ([IdWarehouse]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [FK_Fact_Orders_DimUnits] FOREIGN KEY ([IdUnit]) REFERENCES [dbo].[DimUnits] ([IdUnit]);
GO

ALTER TABLE [dbo].[Fact_Orders]
    ADD CONSTRAINT [PK_Fact_Orders] PRIMARY KEY CLUSTERED ([DateKey] ASC, [IdOrder] ASC, [Item] ASC);
GO
