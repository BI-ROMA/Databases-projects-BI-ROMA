CREATE TABLE [JyJ].[ExtractorStock] (
    [CodigoDistribuidor]        NVARCHAR (30) NULL,
    [CodigoAlmacen]             VARCHAR (30)  NULL,
    [NombreAlmacen]             VARCHAR (30)  NULL,
    [CodigoProveedor]           VARCHAR (30)  NULL,
    [Proveedor]                 VARCHAR (31)  NOT NULL,
    [CodigoProducto]            VARCHAR (30)  NULL,
    [StockEnUnidadDeConsumo]    VARCHAR (30)  NULL,
    [UnidadDeMedidaDeConsumo]   VARCHAR (3)   NOT NULL,
    [StockEnUnidadDeCompra]     VARCHAR (30)  NULL,
    [UnidadDeMedidaDeCompra]    VARCHAR (30)  COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [ValorStock]                VARCHAR (30)  NULL,
    [FechaStock]                DATE          NOT NULL,
    [IngresosEnUnidadDeConsumo] INT           NOT NULL,
    [ValorIngresos]             VARCHAR (4)   NOT NULL,
    [VentasEnUnidadDeConsumo]   INT           NOT NULL,
    [ValorVentas]               VARCHAR (4)   NOT NULL,
    [OtrosEnUnidadDeConsumo]    INT           NOT NULL,
    [ValorOtros]                VARCHAR (50)  NOT NULL,
    [Periodo]                   INT           NULL
);


GO

