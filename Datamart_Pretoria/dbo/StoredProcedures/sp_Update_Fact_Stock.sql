/*==================================================================================================
  dbo.sp_Update_Fact_Stock
  Origen  : DW_PRT.dw.Stock (foto diaria del stock)
  Requiere: DimDates con la fecha, DimWarehouses y DimProducts ya cargadas
  Reglas  : solo almacenes y productos activos (el stock de productos inactivos no se carga).
            El territorio sale de DimWarehouses.IdTerritory, que se mantiene a mano.
  Uso     : EXEC dbo.sp_Update_Fact_Stock;                       -- hoy
            EXEC dbo.sp_Update_Fact_Stock @DateKey = 20261218;   -- otro dia
            Reprocesar un dia pasado usa las dimensiones de HOY: lo que se desactivo despues
            de esa fecha sale del hecho.
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_Fact_Stock]
    @DateKey int = NULL   -- NULL = hoy (yyyyMMdd)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    IF @DateKey IS NULL
        SET @DateKey = CONVERT(int, CONVERT(char(8), GETDATE(), 112));

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: sin datos en el origen no se borra el dia ya cargado
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM DW_PRT.dw.Stock r WHERE r.DateKey = CONVERT(char(8), @DateKey))
            THROW 50002, 'DW_PRT.dw.Stock no tiene datos para la fecha pedida. Fact_Stock no se modifico.', 1;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: reemplazar el dia completo
        ----------------------------------------------------------------------------------------
        DELETE FROM dbo.Fact_Stock WHERE DateKey = @DateKey;

        INSERT INTO dbo.Fact_Stock (
            DateKey, Period, IdWarehouse, IdTerritory, IdProduct, IdClassification, IdSupplier,
            Unit, Pieces,
            UnitMaxCost, UnitMaxStock, UnitMaxValuedStock, UnitMaxCommitted,
            UnitMinCost, UnitMinStock, UnitMinValuedStock, UnitMinCommitted,
            Weight, UME)
        SELECT
            @DateKey,
            LEFT(CONVERT(char(8), @DateKey), 6),
            b.IdWarehouse,
            b.IdTerritory,
            c.IdProduct,
            c.IdClassification,
            c.IdSupplier,
            a.Unit,
            CONVERT(int, a.Pieces),
            ISNULL(a.UnitMaxCost, 0),
            a.UnitMaxStock,
            CONVERT(decimal(18, 4), ISNULL(a.UnitMaxCost, 0) * a.UnitMaxStock),
            a.UnitMaxCommitted,
            ISNULL(a.UnitMinCost, 0),
            CONVERT(int, a.UnitMinStock),
            CONVERT(decimal(18, 4), ISNULL(a.UnitMinCost, 0) * a.UnitMinStock),
            a.UnitMinCommitted,
            CONVERT(int, a.UnitMinStock) * c.Weight,
            CONVERT(int, a.UnitMinStock) * c.UME
        FROM DW_PRT.dw.Stock a
        INNER JOIN dbo.DimWarehouses b
            ON b.WarehouseCode = a.WarehouseCode COLLATE DATABASE_DEFAULT AND b.Active = 'A'
        INNER JOIN dbo.DimProducts c
            ON c.ProductCode = a.ProductCode COLLATE DATABASE_DEFAULT AND c.IsActive = 'A'
        WHERE a.DateKey = CONVERT(char(8), @DateKey);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
