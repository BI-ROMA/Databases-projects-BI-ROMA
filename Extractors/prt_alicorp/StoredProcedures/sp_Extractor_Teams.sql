/*==================================================================================================
  prt_alicorp.sp_Extractor_Teams
  Que hace: arma el archivo de mesas de Alicorp de Pretoria (formato de Alicorp.Extractor_Teams de Roma):
            fila de titulos y una fila por mesa de la venta.
  Origen  : prt_alicorp.Extractor_Sale, sin su fila de titulos.
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - Mesas distintas de la venta (COD_MESA_SO, MESA_SO), todas 'ACTIVO'. MESA_SO se corta a 50,
              el largo de Alicorp.Extractor_Teams de Roma (el envio es un paquete SSIS).
            - TRUNCATE, titulos primero y datos despues, en una transaccion (en Roma los titulos iban al
              final). Sin mesas, avisa (nivel 10) y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Teams;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Teams]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #k;

    SELECT DISTINCT e.COD_MESA_SO, e.MESA_SO
    INTO #k
    FROM prt_alicorp.Extractor_Sale e
    WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
      AND e.COD_MESA_SO IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Teams: prt_alicorp.Extractor_Sale no tiene mesas; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Teams;

        INSERT INTO prt_alicorp.Extractor_Teams (FECHA_ENVIO, COD_MESA_SO, MESA_SO, ESTADO_MESA_SO)
        VALUES ('FECHA_ENVIO', 'COD_MESA_SO', 'MESA_SO', 'ESTADO_MESA_SO');

        INSERT INTO prt_alicorp.Extractor_Teams (FECHA_ENVIO, COD_MESA_SO, MESA_SO, ESTADO_MESA_SO)
        SELECT @SendDate, k.COD_MESA_SO, LEFT(k.MESA_SO, 50), 'ACTIVO'
        FROM #k k
        ORDER BY k.COD_MESA_SO;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Teams: ', @Rows, ' mesas.');
END

GO

