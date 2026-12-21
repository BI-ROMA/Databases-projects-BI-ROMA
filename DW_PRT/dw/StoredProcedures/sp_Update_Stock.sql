/*==================================================================================================
  dw.sp_Update_Stock
  Origen : goal.product_warehouses (stock actual), solo company_id = 19, con producto y almacen
           en status = 'A'
  Destino: dw.Stock, una foto por dia (si se repite el dia, se reemplaza)
  Mapeo  : UnitMinStock     = stock_on_hand   (fisico)
           UnitMinCommitted = stock_reserved  (comprometido)
           UnitMinAvailable = stock_available (disponible = fisico - comprometido)
           UnitMinCost      = products.cost
           Unit y Pieces    = medida y factor de ALMACEN (warehousing_measure / warehousing_factor)
           CreateDate, UpdateDate = created_at, updated_at de product_warehouses
  Unidad : UnitMin = piezas (asi viene de Goal); UnitMax = empaque = piezas / Pieces.
           Factor 0 o vacio en Goal -> Pieces y las columnas UnitMax quedan en NULL.
  Uso    : EXEC dw.sp_Update_Stock;   -- despues de la sincronizacion de Airbyte
           Goal solo guarda el stock actual: pasar otra fecha NO trae el stock de ese dia.
==================================================================================================*/
CREATE PROCEDURE [dw].[sp_Update_Stock]
    @DateKey char(8) = NULL   -- NULL = hoy (yyyyMMdd)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este DW

    IF @DateKey IS NULL
        SET @DateKey = CONVERT(char(8), GETDATE(), 112);

    BEGIN TRY

        BEGIN TRANSACTION;

        DELETE FROM dw.Stock WHERE DateKey = @DateKey;

        INSERT INTO dw.Stock (
            DateKey, WarehouseCode, SupplierCode, ProductCode, Unit, Pieces,
            UnitMaxCost, UnitMinCost, UnitMaxStock, UnitMinStock,
            UnitMaxCommitted, UnitMinCommitted, UnitMaxAvailable, UnitMinAvailable,
            CreateDate, UpdateDate)
        SELECT
            @DateKey,
            TRIM(w.code),
            TRIM(s.code),
            TRIM(p.code),
            NULLIF(LEFT(TRIM(p.warehousing_measure), 20), ''),
            NULLIF(p.warehousing_factor, 0),
            p.cost * NULLIF(p.warehousing_factor, 0),
            p.cost,
            ISNULL(pw.stock_on_hand, 0) / NULLIF(p.warehousing_factor, 0),
            ISNULL(pw.stock_on_hand, 0),
            ISNULL(pw.stock_reserved, 0) / NULLIF(p.warehousing_factor, 0),
            ISNULL(pw.stock_reserved, 0),
            ISNULL(pw.stock_available, 0) / NULLIF(p.warehousing_factor, 0),
            ISNULL(pw.stock_available, 0),
            pw.created_at,
            pw.updated_at
        FROM goal.product_warehouses pw
        INNER JOIN goal.products p
            ON p.id = pw.product_id AND p.company_id = @CompanyId AND p.status = 'A'
        INNER JOIN goal.warehouses w
            ON w.id = pw.warehouse_id AND w.company_id = @CompanyId AND w.status = 'A'
        LEFT JOIN goal.suppliers s
            ON s.id = p.supplier_id AND s.company_id = @CompanyId AND s.status = 'A'
        WHERE pw.company_id = @CompanyId
          AND NULLIF(TRIM(p.code), '') IS NOT NULL
          AND NULLIF(TRIM(w.code), '') IS NOT NULL;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
