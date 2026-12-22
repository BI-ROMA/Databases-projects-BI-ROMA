CREATE TABLE [Alicorp].[ExtractorStock1] (
    [CodigoDistribuidor]        NVARCHAR (50) NULL,
    [CodigoAlmacen]             NVARCHAR (50) NULL,
    [NombreAlmacen]             NVARCHAR (50) NULL,
    [CodigoProducto]            NVARCHAR (50) NULL,
    [StockEnUnidadDeConsumo]    NVARCHAR (50) NULL,
    [UnidadDeMedidaDeConsumo]   NVARCHAR (50) NOT NULL,
    [StockEnUnidadDeCompra]     NVARCHAR (50) NULL,
    [UnidadDeMedidaDeCompra]    NVARCHAR (50) COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [StockMinimo]               NVARCHAR (50) NULL,
    [StockMaximo]               NVARCHAR (50) NULL,
    [StockTransito]             NVARCHAR (50) NULL,
    [FechaStock]                NVARCHAR (50) NULL,
    [IngresosEnUnidadDeConsumo] NVARCHAR (50) NULL,
    [ValorIngresos]             NVARCHAR (50) NULL,
    [VentasEnUnidadDeConsumo]   NVARCHAR (50) NULL,
    [ValorVentas]               NVARCHAR (50) NULL,
    [OtrosEnUnidadDeConsumo]    NVARCHAR (50) NULL,
    [ValorOtros]                NVARCHAR (50) NULL
);


GO

