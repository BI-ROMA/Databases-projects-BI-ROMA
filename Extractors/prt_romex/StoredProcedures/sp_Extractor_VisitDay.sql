/*==================================================================================================
  prt_romex.sp_Extractor_VisitDay
  Que hace: arma el archivo de dias de visita de Romex de Pretoria (formato de
            Romex.Extractor_VisitDay de Roma): fila de titulos, los dias de visita y 'SIN ASIGNAR'.
  Origen  : BI.Datamart_Pretoria.dbo.DimVisitDay (sin la fila 0).
  Reglas  : - Todos los dias de visita con nombre, mas una fila 'SIN ASIGNAR' (el valor que lleva la venta),
              como Roma.
            - ESTADO_DIAVISITA_SO = 'ACTIVO' o 'INACTIVO' segun DimVisitDay.IsActive; 'SIN ASIGNAR' es 'ACTIVO'.
            - DIAVISITA_SO se corta a 50, el largo de Romex.Extractor_VisitDay de Roma (el envio es SSIS).
            - Lectura remota a una #temporal; luego TRUNCATE, titulos y datos en una transaccion.
  Uso     : EXEC prt_romex.sp_Extractor_VisitDay;   -- normalmente lo llama prt_romex.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_romex].[sp_Extractor_VisitDay]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #d;

    SELECT v.VisitDayCode, v.VisitDayName, v.IsActive
    INTO #d
    FROM BI.Datamart_Pretoria.dbo.DimVisitDay v
    WHERE v.IdVisitDay > 0
      AND v.VisitDayName <> '';

    SET @Rows = @@ROWCOUNT + 1;   -- mas la fila 'SIN ASIGNAR'

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_romex.Extractor_VisitDay;

        INSERT INTO prt_romex.Extractor_VisitDay (FECHA_ENVIO, COD_DIAVISITA_SO, DIAVISITA_SO, ESTADO_DIAVISITA_SO)
        VALUES ('FECHA_ENVIO', 'COD_DIAVISITA_SO', 'DIAVISITA_SO', 'ESTADO_DIAVISITA_SO');

        INSERT INTO prt_romex.Extractor_VisitDay (FECHA_ENVIO, COD_DIAVISITA_SO, DIAVISITA_SO, ESTADO_DIAVISITA_SO)
        SELECT @SendDate, d.VisitDayCode, LEFT(d.VisitDayName, 50), IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO')
        FROM #d d
        ORDER BY d.VisitDayCode;

        INSERT INTO prt_romex.Extractor_VisitDay (FECHA_ENVIO, COD_DIAVISITA_SO, DIAVISITA_SO, ESTADO_DIAVISITA_SO)
        VALUES (@SendDate, 'SIN ASIGNAR', 'SIN ASIGNAR', 'ACTIVO');

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_romex.Extractor_VisitDay: ', @Rows, ' dias de visita.');
END

GO

