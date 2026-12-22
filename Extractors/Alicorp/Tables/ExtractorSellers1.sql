CREATE TABLE [Alicorp].[ExtractorSellers1] (
    [CodigoDistribuidor] NVARCHAR (50)  NULL,
    [CodigoVendedor]     NVARCHAR (50)  NULL,
    [NombreVendedor]     NVARCHAR (150) NULL,
    [DNIVendedor]        NVARCHAR (50)  NOT NULL,
    [CanalVendedor]      NVARCHAR (50)  NULL,
    [CodigoSupervisor]   NVARCHAR (50)  NOT NULL,
    [NombreSupervisor]   NVARCHAR (150) NULL,
    [CodigoMesa]         NVARCHAR (50)  NOT NULL,
    [NombreMesa]         NVARCHAR (50)  NOT NULL
);


GO

