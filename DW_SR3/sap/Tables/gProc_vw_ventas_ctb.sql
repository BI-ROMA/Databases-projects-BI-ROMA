CREATE TABLE [sap].[gProc_vw_ventas_ctb] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [sede]                   VARCHAR (MAX)   NULL,
    [autor]                  VARCHAR (MAX)   NULL,
    [glosa]                  VARCHAR (MAX)   NULL,
    [ref_1]                  VARCHAR (MAX)   NULL,
    [ref_2]                  VARCHAR (MAX)   NULL,
    [ref_3]                  VARCHAR (MAX)   NULL,
    [fecped]                 DATETIME        NULL,
    [periodo]                VARCHAR (MAX)   NULL,
    [docentry]               BIGINT          NULL,
    [cod_cuenta]             VARCHAR (MAX)   NULL,
    [comentario]             VARCHAR (MAX)   NULL,
    [des_cuenta]             VARCHAR (MAX)   NULL,
    [sede_venta]             VARCHAR (MAX)   NULL,
    [abono_soles]            DECIMAL (38, 8) NULL,
    [cargo_soles]            DECIMAL (38, 8) NULL,
    [fec_emision]            DATETIME        NULL,
    [carabo_soles]           DECIMAL (38, 8) NULL,
    [tipo_negocio]           VARCHAR (MAX)   NULL,
    [serie_registro]         BIGINT          NULL,
    [numero_registro]        BIGINT          NULL,
    [origen_registro]        VARCHAR (MAX)   NULL,
    [internal_receipt]       VARCHAR (MAX)   NULL,
    [internal_canceled]      VARCHAR (MAX)   NULL,
    [numero_transacion]      BIGINT          NULL,
    [codigo_transaccion]     VARCHAR (MAX)   NULL,
    [fec_contabilizacion]    DATETIME        NULL,
    [numero_origen_registro] VARCHAR (MAX)   NULL
);


GO

