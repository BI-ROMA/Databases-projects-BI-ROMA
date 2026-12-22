/*==================================================================================================
  prt_alicorp.sp_Extractor_Supervisors
  Que hace: arma el archivo de supervisores de Alicorp de Pretoria (formato de Alicorp.Extractor_Supervisors
            de Roma): fila de titulos y una fila por supervisor que aparece en prt_alicorp.Extractor_Sale.
  Origen  : prt_alicorp.Extractor_Sale (sin su fila de titulos) y BI.Datamart_Pretoria.dbo.DimSupervisors.
  Reglas  : - Correr despues de sp_Extractor_Sales. Los supervisores de Pretoria se llenan a mano.
            - ESTADO_SUPERVISOR_SO = 'ACTIVO' o 'INACTIVO' segun DimSupervisors.IsActive.
            - TRUNCATE, titulos y datos en una transaccion. Sin supervisores, avisa (nivel 10) y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Supervisors;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Supervisors]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #k, #d;

    SELECT DISTINCT e.COD_SUPERVISOR_SO AS SupervisorCode
    INTO #k
    FROM prt_alicorp.Extractor_Sale e
    WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
      AND e.COD_SUPERVISOR_SO IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Supervisors: prt_alicorp.Extractor_Sale no tiene supervisores; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SELECT s.SupervisorCode, s.SupervisorName, s.IsActive
    INTO #d
    FROM BI.Datamart_Pretoria.dbo.DimSupervisors s;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Supervisors;

        INSERT INTO prt_alicorp.Extractor_Supervisors (FECHA_ENVIO, COD_SUPERVISOR_SO, SUPERVISOR_SO, ESTADO_SUPERVISOR_SO)
        VALUES ('FECHA_ENVIO', 'COD_SUPERVISOR_SO', 'SUPERVISOR_SO', 'ESTADO_SUPERVISOR_SO');

        INSERT INTO prt_alicorp.Extractor_Supervisors (FECHA_ENVIO, COD_SUPERVISOR_SO, SUPERVISOR_SO, ESTADO_SUPERVISOR_SO)
        SELECT
            @SendDate,
            k.SupervisorCode,
            d.SupervisorName,
            IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO')
        FROM #k k
        LEFT JOIN #d d ON d.SupervisorCode COLLATE DATABASE_DEFAULT = k.SupervisorCode
        ORDER BY k.SupervisorCode;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Supervisors: ', @Rows, ' supervisores.');
END

GO

