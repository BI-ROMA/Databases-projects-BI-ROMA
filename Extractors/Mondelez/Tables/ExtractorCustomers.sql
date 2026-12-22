CREATE TABLE [Mondelez].[ExtractorCustomers] (
    [CodigoProveedor]    VARCHAR (5)   NOT NULL,
    [CodigoDistribuidor] VARCHAR (9)   NOT NULL,
    [CodigoCliente]      VARCHAR (20)  NOT NULL,
    [NombreCliente]      VARCHAR (120) NULL,
    [TipoDocumento]      VARCHAR (5)   NULL,
    [NumeroDocumento]    VARCHAR (50)  NULL,
    [Direccion]          VARCHAR (200) NULL,
    [Mercado]            VARCHAR (2)   NOT NULL,
    [Modulo]             VARCHAR (2)   NOT NULL,
    [CanalCliente]       VARCHAR (50)  NULL,
    [TipoNegocio]        VARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [SubTipoNegocio]     VARCHAR (2)   NOT NULL,
    [Ubigeo]             CHAR (6)      NULL,
    [Distrito]           VARCHAR (100) NULL,
    [Estatus]            VARCHAR (1)   NOT NULL,
    [X]                  FLOAT (53)    NULL,
    [Y]                  FLOAT (53)    NULL,
    [CodigoPadre]        VARCHAR (2)   NOT NULL,
    [FechaIngreso]       DATE          NULL,
    [FechaActualizacion] DATE          NULL,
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
    [Ref10]              VARCHAR (1)   NOT NULL,
    [rn]                 BIGINT        NULL
);


GO

