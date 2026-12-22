CREATE TABLE [JyJ].[ExtractorSellers] (
    [CodigoDistribuidor] NVARCHAR (30) NULL,
    [CodigoVendedor]     VARCHAR (30)  NULL,
    [NombreVendedor]     VARCHAR (120) NULL,
    [Exclusivo]          VARCHAR (1)   NOT NULL,
    [VendedorPadre]      VARCHAR (1)   NOT NULL,
    [Supervisor]         VARCHAR (100) NULL,
    [CodigoMesa]         CHAR (3)      NOT NULL
);


GO

