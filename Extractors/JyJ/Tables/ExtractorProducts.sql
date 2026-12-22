CREATE TABLE [JyJ].[ExtractorProducts] (
    [CodigoDistribuidor] NVARCHAR (30) NULL,
    [CodigoProducto]     VARCHAR (20)  NOT NULL,
    [NombreProducto]     VARCHAR (250) NULL,
    [Proveedor]          VARCHAR (10)  NOT NULL,
    [Grupo]              VARCHAR (1)   NOT NULL,
    [SubGrupo1]          VARCHAR (1)   NOT NULL,
    [SubGrupo2]          VARCHAR (1)   NOT NULL,
    [SubGrupo3]          VARCHAR (1)   NOT NULL,
    [SubGrupo4]          VARCHAR (1)   NOT NULL,
    [SubGrupo5]          VARCHAR (1)   NOT NULL,
    [FactorUnid]         SMALLINT      NULL,
    [FactorVta]          SMALLINT      NULL,
    [Bonificacion]       INT           NOT NULL,
    [Peso]               VARCHAR (30)  NULL,
    [PrecioCompra]       VARCHAR (30)  NULL,
    [PrecioSugerido]     VARCHAR (30)  NULL,
    [PrecioPromedio]     VARCHAR (30)  NULL
);


GO

