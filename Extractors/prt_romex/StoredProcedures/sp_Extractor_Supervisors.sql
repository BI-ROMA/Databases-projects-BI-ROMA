/*==================================================================================================
  prt_romex.sp_Extractor_Supervisors
  Que hace: arma el archivo de supervisores de Romex de Pretoria (formato de Romex.Extractor_Supervisors
            de Roma): fila de titulos y una fila por supervisor que aparece en prt_romex.Extractor_Sale,
            con su jefe de venta.
  Origen  : prt_romex.Extractor_Sale (sin su fila de titulos) y BI.Datamart_Pretoria.dbo.DimSupervisors
            y DimSalesHeads.
  Reglas  : - Correr despues de sp_Extractor_Sales. Los supervisores de Pretoria se llenan a mano.
            - Jefe de venta = el del supervisor (DimSupervisors.IdSalesHead), como Roma (IdManager).
            - ESTADO_SUPERVISOR_SO = 'ACTIVO' o 'INACTIVO' segun DimSupervisors.IsActive.
            - Columnas, largos y nulos iguales a Romex.Extractor_Supervisors (el envio es un paquete SSIS):
              nombres cortados a 150 y COD_JEFE_VENTA sin dato sale 'SIN ASIGNAR'.
            - TRUNCATE, titulos y datos en una transaccion. Sin supervisores, avisa (nivel 10) y no toca la tabla.
  Uso     : EXEC prt_romex.sp_Extractor_Supervisors;   -- normalmente lo llama prt_romex.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_romex].[sp_Extractor_Supervisors]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #k, #d;

    SELECT DISTINCT e.COD_SUPERVISOR_SO AS SupervisorCode
    INTO #k
    FROM prt_romex.Extractor_Sale e
    WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
      AND e.COD_SUPERVISOR_SO IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_romex.sp_Extractor_Supervisors: prt_romex.Extractor_Sale no tiene supervisores; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SELECT s.SupervisorCode, s.SupervisorName, s.IsActive, h.SalesHeadCode, h.SalesHeadName
    INTO #d
    FROM BI.Datamart_Pretoria.dbo.DimSupervisors s
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimSalesHeads h ON h.IdSalesHead = s.IdSalesHead;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_romex.Extractor_Supervisors;

        INSERT INTO prt_romex.Extractor_Supervisors (
            FECHA_ENVIO, COD_SUPERVISOR_SO, SUPERVISOR_SO, COD_JEFE_VENTA, JEFE_VENTA, ESTADO_SUPERVISOR_SO)
        VALUES (
            'FECHA_ENVIO', 'COD_SUPERVISOR_SO', 'SUPERVISOR_SO', 'COD_JEFE_VENTA', 'JEFE_VENTA', 'ESTADO_SUPERVISOR_SO');

        INSERT INTO prt_romex.Extractor_Supervisors (
            FECHA_ENVIO, COD_SUPERVISOR_SO, SUPERVISOR_SO, COD_JEFE_VENTA, JEFE_VENTA, ESTADO_SUPERVISOR_SO)
        SELECT
            @SendDate,
            k.SupervisorCode,
            LEFT(d.SupervisorName, 150),
            ISNULL(d.SalesHeadCode, 'SIN ASIGNAR'),
            LEFT(d.SalesHeadName, 150),
            IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO')
        FROM #k k
        LEFT JOIN #d d ON d.SupervisorCode COLLATE DATABASE_DEFAULT = k.SupervisorCode
        ORDER BY k.SupervisorCode;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_romex.Extractor_Supervisors: ', @Rows, ' supervisores.');
END

GO
