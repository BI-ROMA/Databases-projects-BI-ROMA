/*==================================================================================================
  prt_alicorp.sp_Extractor_Purchase
  Que hace: arma el archivo de compras de Alicorp de Pretoria (formato de Alicorp.Extractor_Purchase de
            Roma) solo con la fila de titulos: Goal/Airbyte no trae compras.
  Origen  : ninguno (no hay compras de Pretoria en Datamart_Pretoria).
  Reglas  : - La tabla existe, con las mismas columnas que Roma, para que el paquete SSIS de envio (copia
              del de Roma) la encuentre; Alicorp recibe un archivo de compras vacio.
            - TRUNCATE y fila de titulos en una transaccion.
            - Cuando Airbyte traiga las compras de Goal, este SP se arma como el de Roma.
  Uso     : EXEC prt_alicorp.sp_Extractor_Purchase;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Purchase]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Purchase;

        INSERT INTO prt_alicorp.Extractor_Purchase (
            FECHA_ENVIO, FECHA_DOCUMENTO_COMPRA, COD_TIPO_DOCUMENTO, TIPO_DOCUMENTO, SERIE_DOCUMENTO,
            NUMERO_FACTURA, NUMERO_GUIA, COD_MATERIAL_DIST, MATERIAL_DIST, COD_EAN_MATERIAL_PROVEEDOR,
            COD_TIPO_MEDIDA, TIPO_MEDIDA, CANTIDAD, VALORIZADO, COD_POS_ITEM, POS_ITEM, ENTREGA_NUMERO,
            LOTE_NUMERO, COD_TRANSPORTISTA, TRANSPORTISTA, REFERENCIA_EXT)
        VALUES (
            'FECHA_ENVIO', 'FECHA_DOCUMENTO_COMPRA', 'COD_TIPO_DOCUMENTO', 'TIPO_DOCUMENTO', 'SERIE_DOCUMENTO',
            'NUMERO_FACTURA', 'NUMERO_GUIA', 'COD_MATERIAL_DIST', 'MATERIAL_DIST', 'COD_EAN_MATERIAL_PROVEEDOR',
            'COD_TIPO_MEDIDA', 'TIPO_MEDIDA', 'CANTIDAD', 'VALORIZADO', 'COD_POS_ITEM', 'POS_ITEM', 'ENTREGA_NUMERO',
            'LOTE_NUMERO', 'COD_TRANSPORTISTA', 'TRANSPORTISTA', 'REFERENCIA_EXT');

    COMMIT TRANSACTION;

    PRINT 'prt_alicorp.Extractor_Purchase: solo la fila de titulos (Goal no trae compras).';
END

GO
