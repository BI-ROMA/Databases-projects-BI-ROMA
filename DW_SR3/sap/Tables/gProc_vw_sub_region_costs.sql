CREATE TABLE [sap].[gProc_vw_sub_region_costs] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [id]                     BIGINT          NULL,
    [whscode]                VARCHAR (50)    NULL,
    [date_for]               DATE            NULL,
    [itemcode]               VARCHAR (50)    NULL,
    [last_cost]              DECIMAL (38, 8) NULL,
    [current_cost]           DECIMAL (38, 8) NULL,
    [sub_region_id]          BIGINT          NULL
);


GO

