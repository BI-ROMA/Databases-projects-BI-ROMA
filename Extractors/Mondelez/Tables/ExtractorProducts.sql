CREATE TABLE [Mondelez].[ExtractorProducts] (
    [CodigoProveedor]    VARCHAR (5)   NOT NULL,
    [CodigoDistribuidor] VARCHAR (9)   NOT NULL,
    [CodigoProducto]     VARCHAR (20)  NOT NULL,
    [NombreProducto]     VARCHAR (250) NULL,
    [KNAC14]             VARCHAR (250) NULL,
    [EAN]                VARCHAR (1)   NOT NULL,
    [FactorCaja]         VARCHAR (50)  NULL,
    [Peso]               VARCHAR (50)  NULL,
    [FlagBonificado]     VARCHAR (1)   NOT NULL,
    [Afecto]             VARCHAR (1)   NOT NULL,
    [PrecioCompra]       VARCHAR (50)  NULL,
    [PrecioSugerido]     VARCHAR (50)  NULL,
    [PrecioPromedio]     VARCHAR (50)  NULL,
    [FechaProceso]       VARCHAR (30)  NULL,
    [Ref1]               VARCHAR (1)   NOT NULL,
    [Ref2]               VARCHAR (1)   NOT NULL,
    [Ref3]               VARCHAR (1)   NOT NULL,
    [Ref4]               VARCHAR (1)   NOT NULL,
    [Ref5]               VARCHAR (1)   NOT NULL,
    [Ref6]               VARCHAR (1)   NOT NULL,
    [Ref7]               VARCHAR (1)   NOT NULL,
    [Ref8]               VARCHAR (1)   NOT NULL,
    [Ref9]               VARCHAR (1)   NOT NULL,
    [Ref10]              VARCHAR (1)   NOT NULL
);


GO

