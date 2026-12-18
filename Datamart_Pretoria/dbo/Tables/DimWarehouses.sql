CREATE TABLE [dbo].[DimWarehouses] (
    [IdWarehouse]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [WarehouseCode]      VARCHAR (50)  NULL,
    [WarehouseName]      VARCHAR (100) NULL,
    [WarehouseNameShort] VARCHAR (100) NULL,
    [Active]             CHAR (1)      NULL,
    [IdTerritory]        SMALLINT      NOT NULL
);
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [DF_DimWarehouses_IdTerritory] DEFAULT ((0)) FOR [IdTerritory];
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [FK_DimWarehouses_DimTerritories] FOREIGN KEY ([IdTerritory]) REFERENCES [dbo].[DimTerritories] ([IdTerritory]);
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [PK_DimWarehouses] PRIMARY KEY CLUSTERED ([IdWarehouse] ASC);
GO
