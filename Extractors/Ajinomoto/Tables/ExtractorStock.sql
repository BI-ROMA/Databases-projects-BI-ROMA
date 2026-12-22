CREATE TABLE [Ajinomoto].[ExtractorStock] (
    [CodigoDistribuidor]        NVARCHAR (50)  NULL,
    [CodigoAlmacen]             NVARCHAR (50)  NULL,
    [NombreAlmacen]             NVARCHAR (50)  NULL,
    [CodigoProveedor]           NVARCHAR (50)  NULL,
    [Proveedor]                 NVARCHAR (100) NULL,
    [CodigoProducto]            NVARCHAR (50)  NULL,
    [StockEnUnidaDeConsumo]     NVARCHAR (50)  NULL,
    [UnidadDeMedidaDeConsumo]   NVARCHAR (50)  NULL,
    [StockEnUnidadDeCompra]     NVARCHAR (50)  NULL,
    [UnidadDeMedidaDeCompra]    NVARCHAR (50)  NULL,
    [ValorStock]                NVARCHAR (50)  NULL,
    [FechaStock]                NVARCHAR (50)  NULL,
    [IngresosEnUnidadDeConsumo] NVARCHAR (50)  NULL,
    [ValorIngresos]             NVARCHAR (50)  NULL,
    [VentasEnUnidadDeConsumo]   NVARCHAR (50)  NULL,
    [ValorVentas]               NVARCHAR (50)  NULL,
    [OtrosEnUnidadDeConsumo]    NVARCHAR (50)  NULL,
    [ValorOtros]                NVARCHAR (50)  NULL,
    [Periodo]                   NVARCHAR (50)  NULL
);


GO

