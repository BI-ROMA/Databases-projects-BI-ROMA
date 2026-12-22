/*==================================================================================================
  prt_alicorp.sp_Extractor_Portfolios
  Que hace: arma el archivo de rutas (carteras) de Alicorp de Pretoria (formato de
            Alicorp.Extractor_Portfolios de Roma): fila de titulos y una fila por ruta de la venta.
  Origen  : prt_alicorp.Extractor_Sale, sin su fila de titulos (en Roma esa fila entraba como una ruta mas).
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - Rutas distintas de la venta (COD_RUTA_SO, RUTA_SO), todas 'ACTIVO'.
            - TRUNCATE, titulos primero y datos despues, en una transaccion. Sin rutas, avisa (nivel 10)
              y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Portfolios;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Portfolios]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #k;

    SELECT DISTINCT e.COD_RUTA_SO, e.RUTA_SO
    INTO #k
    FROM prt_alicorp.Extractor_Sale e
    WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
      AND e.COD_RUTA_SO IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Portfolios: prt_alicorp.Extractor_Sale no tiene rutas; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Portfolios;

        INSERT INTO prt_alicorp.Extractor_Portfolios (FECHA_ENVIO, COD_RUTA_SO, RUTA_SO, ESTADO_RUTA_SO)
        VALUES ('FECHA_ENVIO', 'COD_RUTA_SO', 'RUTA_SO', 'ESTADO_RUTA_SO');

        INSERT INTO prt_alicorp.Extractor_Portfolios (FECHA_ENVIO, COD_RUTA_SO, RUTA_SO, ESTADO_RUTA_SO)
        SELECT @SendDate, k.COD_RUTA_SO, k.RUTA_SO, 'ACTIVO'
        FROM #k k
        ORDER BY k.COD_RUTA_SO;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Portfolios: ', @Rows, ' rutas.');
END

GO

