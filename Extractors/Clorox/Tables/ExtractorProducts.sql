CREATE TABLE [Clorox].[ExtractorProducts] (
    [CodigoDistribuidor] NVARCHAR (50)  NULL,
    [CodigoProducto]     NVARCHAR (50)  NOT NULL,
    [NombreProducto]     NVARCHAR (250) NULL,
    [Proveedor]          NVARCHAR (50)  NOT NULL,
    [Grupo]              NVARCHAR (50)  NOT NULL,
    [SubGrupo1]          NVARCHAR (50)  NOT NULL,
    [SubGrupo2]          NVARCHAR (50)  NOT NULL,
    [SubGrupo3]          NVARCHAR (50)  NOT NULL,
    [SubGrupo4]          NVARCHAR (50)  NOT NULL,
    [SubGrupo5]          NVARCHAR (50)  NOT NULL,
    [FactorUnid]         NVARCHAR (50)  NULL,
    [FactorVta]          NVARCHAR (50)  NULL,
    [Bonificacion]       NVARCHAR (50)  NOT NULL,
    [Peso]               NVARCHAR (50)  NULL,
    [PrecioCompra]       NVARCHAR (50)  NULL,
    [PrecioSugerido]     NVARCHAR (50)  NULL,
    [PrecioPromedio]     NVARCHAR (50)  NULL
);


GO

