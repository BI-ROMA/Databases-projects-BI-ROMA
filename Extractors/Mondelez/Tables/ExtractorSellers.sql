CREATE TABLE [Mondelez].[ExtractorSellers] (
    [CodigoProveedor]    VARCHAR (5)   NOT NULL,
    [CodigoDistribuidor] VARCHAR (9)   NOT NULL,
    [CodigoVendedor]     SMALLINT      NOT NULL,
    [NombreVendedor]     VARCHAR (120) NULL,
    [TipoDocumento]      VARCHAR (5)   NULL,
    [NumeroDocumento]    VARCHAR (50)  NULL,
    [Canal]              VARCHAR (50)  NULL,
    [FechaIngreso]       DATE          NOT NULL,
    [FechaActualizacion] DATE          NOT NULL,
    [FechaProceso]       VARCHAR (30)  NULL,
    [Exclusivo]          VARCHAR (1)   NOT NULL,
    [CodigoSupervisor]   CHAR (4)      NULL,
    [NombreSupervisor]   VARCHAR (100) NULL,
    [CRutaLogica]        VARCHAR (50)  NULL,
    [CLineaLogica]       VARCHAR (1)   NOT NULL,
    [EstadoVendedor]     CHAR (1)      NULL,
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

