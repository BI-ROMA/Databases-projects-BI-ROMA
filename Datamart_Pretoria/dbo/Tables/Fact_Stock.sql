CREATE TABLE [dbo].[Fact_Stock] (
    [DateKey]            INT             NOT NULL,
    [Period]             CHAR (6)        NULL,
    [IdWarehouse]        SMALLINT        NOT NULL,
    [IdTerritory]        SMALLINT        NOT NULL,
    [IdProduct]          SMALLINT        NOT NULL,
    [IdClassification]   SMALLINT        NOT NULL,
    [IdSupplier]         SMALLINT        NOT NULL,
    [Unit]               NVARCHAR (20)   NULL,
    [Pieces]             INT             NULL,
    [UnitMaxCost]        DECIMAL (18, 4) NULL,
    [UnitMaxStock]       DECIMAL (18, 4) NULL,
    [UnitMaxValuedStock] DECIMAL (18, 4) NULL,
    [UnitMaxCommitted]   DECIMAL (18, 4) NULL,
    [UnitMinCost]        DECIMAL (18, 4) NULL,
    [UnitMinStock]       INT             NULL,
    [UnitMinValuedStock] DECIMAL (18, 4) NULL,
    [UnitMinCommitted]   DECIMAL (18, 4) NULL,
    [Weight]             DECIMAL (18, 4) NULL,
    [UME]                DECIMAL (18, 4) NULL
);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [FK_Fact_Stock_DimTerritories] FOREIGN KEY ([IdTerritory]) REFERENCES [dbo].[DimTerritories] ([IdTerritory]);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [FK_Fact_Stock_DimWarehouses] FOREIGN KEY ([IdWarehouse]) REFERENCES [dbo].[DimWarehouses] ([IdWarehouse]);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [FK_Fact_Stock_DimSuppliers] FOREIGN KEY ([IdSupplier]) REFERENCES [dbo].[DimSuppliers] ([IdSupplier]);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [FK_Fact_Stock_DimDates] FOREIGN KEY ([DateKey]) REFERENCES [dbo].[DimDates] ([DateKey]);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [FK_Fact_Stock_DimClassifications] FOREIGN KEY ([IdClassification]) REFERENCES [dbo].[DimClassifications] ([IdClassification]);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [FK_Fact_Stock_DimProducts] FOREIGN KEY ([IdProduct]) REFERENCES [dbo].[DimProducts] ([IdProduct]);
GO

ALTER TABLE [dbo].[Fact_Stock]
    ADD CONSTRAINT [PK_Fact_Stock] PRIMARY KEY CLUSTERED ([DateKey] ASC, [IdWarehouse] ASC, [IdTerritory] ASC, [IdProduct] ASC, [IdClassification] ASC, [IdSupplier] ASC);
GO
