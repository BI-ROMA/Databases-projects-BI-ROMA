CREATE TABLE [Clorox].[ExtractorCustomers] (
    [CodigoDistribuidor] NVARCHAR (50) NULL,
    [CodigoCliente]      NVARCHAR (50) NULL,
    [NombreCliente]      VARCHAR (120) NULL,
    [RUC]                VARCHAR (1)   NOT NULL,
    [DNI]                VARCHAR (1)   NOT NULL,
    [Giro]               VARCHAR (50)  NULL,
    [TipoNegocio]        VARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [Zona]               VARCHAR (1)   NOT NULL,
    [Ruta]               VARCHAR (10)  NOT NULL,
    [Distrito]           VARCHAR (100) NULL,
    [CodigoVendedor]     VARCHAR (1)   NOT NULL,
    [DiaVisita]          VARCHAR (1)   NOT NULL,
    [Status]             VARCHAR (1)   NOT NULL,
    [CodCorporativo]     VARCHAR (1)   NOT NULL,
    [Mercado]            VARCHAR (1)   NOT NULL
);


GO

