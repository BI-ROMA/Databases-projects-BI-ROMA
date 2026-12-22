CREATE TABLE [Alicorp].[ExtractorProducts1] (
    [CodigoDistribuidor]    NVARCHAR (50)  NULL,
    [CodigoProducto]        NVARCHAR (50)  NOT NULL,
    [NombreProducto]        NVARCHAR (250) NULL,
    [Proveedor]             NVARCHAR (50)  NOT NULL,
    [CodigoEAN13]           NVARCHAR (50)  NOT NULL,
    [Grupo]                 NVARCHAR (50)  NOT NULL,
    [SubGrupo1]             NVARCHAR (50)  NOT NULL,
    [SubGrupo2]             NVARCHAR (50)  NOT NULL,
    [SubGrupo3]             NVARCHAR (50)  NOT NULL,
    [SubGrupo4]             NVARCHAR (50)  NOT NULL,
    [SubGrupo5]             NVARCHAR (50)  NOT NULL,
    [originProd]            NVARCHAR (50)  NOT NULL,
    [FactorUnidadesMinimas] NVARCHAR (50)  NULL,
    [FactorUnidadesMaximas] NVARCHAR (50)  NULL,
    [Bonificacion]          NVARCHAR (50)  NOT NULL,
    [PrecioCompra]          NVARCHAR (50)  NULL,
    [PrecioPromedio]        NVARCHAR (50)  NULL
);


GO

