CREATE TABLE [goal].[branches] (
    [_airbyte_raw_id]                    VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]              BIGINT        NULL,
    [_airbyte_meta]                      TEXT          NULL,
    [_airbyte_generation_id]             BIGINT        NULL,
    [id]                                 BIGINT        NULL,
    [code]                               VARCHAR (MAX) NULL,
    [name]                               VARCHAR (MAX) NULL,
    [phone]                              VARCHAR (MAX) NULL,
    [status]                             VARCHAR (MAX) NULL,
    [address]                            VARCHAR (MAX) NULL,
    [ubigeo_id]                          BIGINT        NULL,
    [company_id]                         BIGINT        NULL,
    [created_at]                         DATETIME      NULL,
    [updated_at]                         DATETIME      NULL,
    [order_attention_sla_working_days]   BIGINT        NULL,
    [order_attention_sla_warning_hours]  BIGINT        NULL,
    [order_attention_sla_critical_hours] BIGINT        NULL,
    [auto_confirm_orders]                VARCHAR (MAX) NULL,
    [sunat_establishment_code]           VARCHAR (MAX) NULL
);


GO

