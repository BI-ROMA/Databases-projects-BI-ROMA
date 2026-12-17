CREATE TABLE [sap].[gProc_vw_gped] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Canal]                  VARCHAR (MAX)   NULL,
    [IdPedido]               BIGINT          NULL,
    [direccion]              VARCHAR (MAX)   NULL,
    [CodigoMesa]             VARCHAR (MAX)   NULL,
    [CodigoSede]             VARCHAR (MAX)   NULL,
    [IdVendedor]             BIGINT          NULL,
    [FechaPedido]            DATETIME        NULL,
    [TotalPedido]            DECIMAL (38, 8) NULL,
    [TotalMigrado]           DECIMAL (38, 8) NULL,
    [BoletaFactura]          VARCHAR (MAX)   NULL,
    [CodigoAlmacen]          VARCHAR (MAX)   NULL,
    [CodigoCliente]          VARCHAR (MAX)   NULL,
    [EstadoMigrado]          VARCHAR (MAX)   NULL,
    [PromoInstance]          BIGINT          NULL,
    [totaldigitado]          DECIMAL (38, 8) NULL,
    [CodigoVendedor]         BIGINT          NULL,
    [codigodireccion]        VARCHAR (MAX)   NULL,
    [CanalSede]              VARCHAR (MAX)   NULL,
    [hr]                     BIGINT          NULL,
    [FechaRegistro]          DATETIME        NULL
);


GO

