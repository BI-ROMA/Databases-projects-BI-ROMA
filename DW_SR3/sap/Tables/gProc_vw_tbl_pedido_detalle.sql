CREATE TABLE [sap].[gProc_vw_tbl_pedido_detalle] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [det_pk]                 BIGINT          NULL,
    [emp_pk]                 VARCHAR (MAX)   NULL,
    [ped_pk]                 BIGINT          NULL,
    [det_caja]               BIGINT          NULL,
    [NumInSale]              DECIMAL (38, 8) NULL,
    [det_monto]              DECIMAL (38, 8) NULL,
    [pro_codigo]             VARCHAR (MAX)   NULL,
    [det_botella]            BIGINT          NULL,
    [ped_idmovil]            VARCHAR (MAX)   NULL,
    [det_preciopaq]          DECIMAL (38, 8) NULL,
    [det_preciound]          DECIMAL (38, 8) NULL
);


GO

