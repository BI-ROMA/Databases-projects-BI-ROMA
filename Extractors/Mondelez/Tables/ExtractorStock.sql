CREATE TABLE [Mondelez].[ExtractorStock] (
    [CodigoProveedor]           VARCHAR (5)   NOT NULL,
    [CodigoDistribuidor]        VARCHAR (9)   NOT NULL,
    [CodigoAlmacen]             VARCHAR (10)  NULL,
    [NombreAlmacen]             VARCHAR (100) NULL,
    [CodigoProducto]            VARCHAR (20)  NOT NULL,
    [Lote]                      VARCHAR (2)   NOT NULL,
    [FechaVencimiento]          VARCHAR (10)  NOT NULL,
    [StockEnUnidadMinima]       VARCHAR (50)  NULL,
    [UnidadDeMedidaMinima]      VARCHAR (3)   NOT NULL,
    [StockEnUnidadMaxima]       VARCHAR (50)  NULL,
    [UnidadDeMedidaMaxima]      NVARCHAR (20) NULL,
    [ValorStock]                VARCHAR (50)  NULL,
    [FechaProceso]              VARCHAR (30)  NULL,
    [IngresosEnUnidadDeConsumo] VARCHAR (50)  NOT NULL,
    [ValorIngresos]             VARCHAR (50)  NULL,
    [VentasEnUnidadDeConsumo]   VARCHAR (50)  NOT NULL,
    [ValorVentas]               VARCHAR (50)  NULL,
    [OtrosEnUnidadDeConsumo]    VARCHAR (50)  NOT NULL,
    [ValorOtros]                VARCHAR (50)  NULL,
    [Periodo]                   VARCHAR (2)   NULL,
    [Ref1]                      VARCHAR (1)   NOT NULL,
    [Ref2]                      VARCHAR (1)   NOT NULL,
    [Ref3]                      VARCHAR (1)   NOT NULL,
    [Ref4]                      VARCHAR (1)   NOT NULL,
    [Ref5]                      VARCHAR (1)   NOT NULL,
    [Ref6]                      VARCHAR (1)   NOT NULL,
    [Ref7]                      VARCHAR (1)   NOT NULL,
    [Ref8]                      VARCHAR (1)   NOT NULL,
    [Ref9]                      VARCHAR (1)   NOT NULL,
    [Ref10]                     VARCHAR (1)   NOT NULL
);


GO

