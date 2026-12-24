CREATE TABLE [prt_alicorp].[Extractor_Purchase] (
    [FECHA_ENVIO]                NVARCHAR (50)  NULL,
    [FECHA_DOCUMENTO_COMPRA]     NVARCHAR (50)  NULL,
    [COD_TIPO_DOCUMENTO]         NVARCHAR (50)  NULL,
    [TIPO_DOCUMENTO]             NVARCHAR (50)  NULL,
    [SERIE_DOCUMENTO]            NVARCHAR (50)  NULL,
    [NUMERO_FACTURA]             NVARCHAR (50)  NULL,
    [NUMERO_GUIA]                NVARCHAR (50)  NOT NULL,
    [COD_MATERIAL_DIST]          NVARCHAR (50)  NULL,
    [MATERIAL_DIST]              NVARCHAR (150) NULL,
    [COD_EAN_MATERIAL_PROVEEDOR] NVARCHAR (50)  NOT NULL,
    [COD_TIPO_MEDIDA]            NVARCHAR (50)  NOT NULL,
    [TIPO_MEDIDA]                NVARCHAR (50)  NOT NULL,
    [CANTIDAD]                   NVARCHAR (50)  NULL,
    [VALORIZADO]                 NVARCHAR (50)  NULL,
    [COD_POS_ITEM]               NVARCHAR (50)  NOT NULL,
    [POS_ITEM]                   NVARCHAR (50)  NOT NULL,
    [ENTREGA_NUMERO]             NVARCHAR (50)  NOT NULL,
    [LOTE_NUMERO]                NVARCHAR (50)  NOT NULL,
    [COD_TRANSPORTISTA]          NVARCHAR (50)  NOT NULL,
    [TRANSPORTISTA]              NVARCHAR (50)  NOT NULL,
    [REFERENCIA_EXT]             NVARCHAR (50)  NOT NULL
);


GO

