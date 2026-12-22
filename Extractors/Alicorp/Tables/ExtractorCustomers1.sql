CREATE TABLE [Alicorp].[ExtractorCustomers1] (
    [CodigoDistribuidor] NVARCHAR (50)  NULL,
    [CodigoCliente]      NVARCHAR (50)  NULL,
    [NombreCliente]      NVARCHAR (120) NULL,
    [RUC]                NVARCHAR (50)  NULL,
    [DNI]                NVARCHAR (50)  NOT NULL,
    [Direccion]          NVARCHAR (150) NOT NULL,
    [Canal]              NVARCHAR (50)  NULL,
    [TipoNegocio]        NVARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [Ruta]               NVARCHAR (50)  NOT NULL,
    [Distrito]           NVARCHAR (50)  NULL,
    [CodigoVendedor]     NVARCHAR (50)  NOT NULL,
    [DiaVisita]          NVARCHAR (50)  NOT NULL,
    [Georeferencia]      NVARCHAR (50)  NOT NULL,
    [Mercado]            NVARCHAR (50)  NOT NULL,
    [Referencia2]        NVARCHAR (50)  NOT NULL,
    [Referencia3]        NVARCHAR (50)  NOT NULL,
    [Referencia4]        NVARCHAR (50)  NOT NULL,
    [Status]             NVARCHAR (50)  NOT NULL
);


GO

