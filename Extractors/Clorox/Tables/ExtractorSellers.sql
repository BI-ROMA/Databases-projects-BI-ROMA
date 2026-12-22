CREATE TABLE [Clorox].[ExtractorSellers] (
    [CodigoDistribuidor] NVARCHAR (50)  NULL,
    [CodigoVendedor]     NVARCHAR (50)  NULL,
    [NombreVendedor]     NVARCHAR (150) NULL,
    [Exclusivo]          NVARCHAR (50)  NOT NULL,
    [VendedorPadre]      NVARCHAR (50)  NOT NULL,
    [Supervisor]         NVARCHAR (150) NULL,
    [CodigoMesa]         NVARCHAR (50)  NOT NULL
);


GO

