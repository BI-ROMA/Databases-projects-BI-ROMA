CREATE TABLE [Mondelez].[ExtractorRoutes] (
    [CodigoProveedor]    VARCHAR (5)  NOT NULL,
    [CodigoDistribuidor] VARCHAR (9)  NOT NULL,
    [CodigoCliente]      VARCHAR (20) NOT NULL,
    [CodigoVendedor]     SMALLINT     NOT NULL,
    [FuerzaDeVenta]      VARCHAR (50) NOT NULL,
    [FrecuenciaVisita]   VARCHAR (10) NULL,
    [Zona]               VARCHAR (50) NULL,
    [Mesa]               VARCHAR (50) NULL,
    [RutaLogica]         VARCHAR (10) NOT NULL,
    [Modulo]             VARCHAR (2)  NOT NULL,
    [FechaProceso]       VARCHAR (30) NULL,
    [Ref1]               VARCHAR (1)  NOT NULL,
    [Ref2]               VARCHAR (1)  NOT NULL,
    [Ref3]               VARCHAR (1)  NOT NULL,
    [Ref4]               VARCHAR (1)  NOT NULL,
    [Ref5]               VARCHAR (1)  NOT NULL,
    [Ref6]               VARCHAR (1)  NOT NULL,
    [Ref7]               VARCHAR (1)  NOT NULL,
    [Ref8]               VARCHAR (1)  NOT NULL,
    [Ref9]               VARCHAR (1)  NOT NULL,
    [Ref10]              VARCHAR (1)  NOT NULL
);


GO

