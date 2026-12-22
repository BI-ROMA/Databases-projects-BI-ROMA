/*==================================================================================================
  prt_alicorp.sp_Extractor_Zones
  Que hace: arma el archivo de zonas de Alicorp de Pretoria (formato de Alicorp.Extractor_Zones de Roma):
            fila de titulos y una fila por zona de la venta.
  Origen  : prt_alicorp.Extractor_Sale, sin su fila de titulos.
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - Zona = territorio de Pretoria (DimTerritories: sede de venta, p. ej. CHI-CEN CHICLAYO).
            - Zonas distintas de la venta (COD_ZONA_SO, ZONA_SO), todas 'ACTIVO'.
            - TRUNCATE, titulos primero y datos despues, en una transaccion. Sin zonas, avisa (nivel 10)
              y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Zones;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Zones]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #k;

    SELECT DISTINCT e.COD_ZONA_SO, e.ZONA_SO
    INTO #k
    FROM prt_alicorp.Extractor_Sale e
    WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
      AND e.COD_ZONA_SO IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Zones: prt_alicorp.Extractor_Sale no tiene zonas; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Zones;

        INSERT INTO prt_alicorp.Extractor_Zones (FECHA_ENVIO, COD_ZONA_SO, ZONA_SO, ESTADO_ZONA_SO)
        VALUES ('FECHA_ENVIO', 'COD_ZONA_SO', 'ZONA_SO', 'ESTADO_ZONA_SO');

        INSERT INTO prt_alicorp.Extractor_Zones (FECHA_ENVIO, COD_ZONA_SO, ZONA_SO, ESTADO_ZONA_SO)
        SELECT @SendDate, k.COD_ZONA_SO, k.ZONA_SO, 'ACTIVO'
        FROM #k k
        ORDER BY k.COD_ZONA_SO;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Zones: ', @Rows, ' zonas.');
END

GO

