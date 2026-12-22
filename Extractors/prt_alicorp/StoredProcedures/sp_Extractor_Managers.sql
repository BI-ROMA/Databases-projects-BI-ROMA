/*==================================================================================================
  prt_alicorp.sp_Extractor_Managers
  Que hace: arma el archivo de jefes de venta de Alicorp de Pretoria (formato de Alicorp.Extractor_Managers
            de Roma): fila de titulos y una fila por jefe de venta que aparece en prt_alicorp.Extractor_Sale.
  Origen  : prt_alicorp.Extractor_Sale (sin su fila de titulos) y BI.Datamart_Pretoria.dbo.DimSalesHeads
            (en Pretoria los jefes de venta se llaman SalesHeads y se llenan a mano).
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - ESTADO_JEFEVENTA_SO = 'ACTIVO' o 'INACTIVO' segun DimSalesHeads.IsActive.
            - TRUNCATE, titulos y datos en una transaccion. Sin jefes, avisa (nivel 10) y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Managers;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Managers]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #k, #d;

    SELECT DISTINCT e.COD_JEFEVENTA_SO AS SalesHeadCode
    INTO #k
    FROM prt_alicorp.Extractor_Sale e
    WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
      AND e.COD_JEFEVENTA_SO IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Managers: prt_alicorp.Extractor_Sale no tiene jefes de venta; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SELECT h.SalesHeadCode, h.SalesHeadName, h.IsActive
    INTO #d
    FROM BI.Datamart_Pretoria.dbo.DimSalesHeads h;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Managers;

        INSERT INTO prt_alicorp.Extractor_Managers (FECHA_ENVIO, COD_JEFEVENTA_SO, JEFEVENTA_SO, ESTADO_JEFEVENTA_SO)
        VALUES ('FECHA_ENVIO', 'COD_JEFEVENTA_SO', 'JEFEVENTA_SO', 'ESTADO_JEFEVENTA_SO');

        INSERT INTO prt_alicorp.Extractor_Managers (FECHA_ENVIO, COD_JEFEVENTA_SO, JEFEVENTA_SO, ESTADO_JEFEVENTA_SO)
        SELECT
            @SendDate,
            k.SalesHeadCode,
            d.SalesHeadName,
            IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO')
        FROM #k k
        LEFT JOIN #d d ON d.SalesHeadCode COLLATE DATABASE_DEFAULT = k.SalesHeadCode
        ORDER BY k.SalesHeadCode;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Managers: ', @Rows, ' jefes de venta.');
END

GO

