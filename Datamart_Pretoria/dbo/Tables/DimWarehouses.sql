CREATE TABLE [dbo].[DimWarehouses] (
    [IdWarehouse]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [WarehouseCode]      VARCHAR (10)  NOT NULL,
    [WarehouseName]      VARCHAR (100) NULL,
    [WarehouseNameShort] VARCHAR (100) NULL,
    [Active]             CHAR (1)      NULL,
    [CreateDate]         DATETIME      NULL,
    [UpdateDate]         DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimWarehouses_WarehouseCode]
    ON [dbo].[DimWarehouses]([WarehouseCode] ASC);
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [DF_DimWarehouses_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [PK_DimWarehouses] PRIMARY KEY CLUSTERED ([IdWarehouse] ASC);
GO
