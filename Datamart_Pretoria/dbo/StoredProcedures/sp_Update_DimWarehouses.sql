/*==================================================================================================
  dbo.sp_Update_DimWarehouses
  Origen  : DW_PRT.goal.warehouses, solo company_id = 19 y status = 'A'
  Requiere: DimTerritories, que se llena a mano (sin SP). Aqui solo se crea su fila 0
  Fila 0  : 'SIN ALMACEN'
  Manual  : IdTerritory y WarehouseNameShort (este SP no los toca). Un almacen nuevo entra con
            IdTerritory = 0 hasta que se le asigne su territorio a mano.
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimWarehouses]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalWarehouses;
        CREATE TABLE #GoalWarehouses (
            WarehouseCode varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            WarehouseName varchar(100) COLLATE DATABASE_DEFAULT NULL,
            Active        char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalWarehouses (WarehouseCode, WarehouseName, Active)
        SELECT
            TRIM(w.code),
            LEFT(TRIM(w.name), 100),
            'A'
        FROM DW_PRT.goal.warehouses w
        WHERE w.company_id = @CompanyId
          AND w.status = 'A'
          AND NULLIF(TRIM(w.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato. Primero la del territorio: el almacen la referencia (FK)
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimTerritories WHERE IdTerritory = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimTerritories ON;
            INSERT INTO dbo.DimTerritories (IdTerritory, TerritoryCode, TerritoryName, Active)
            VALUES (0, '-', 'SIN TERRITORIO', 'A');
            SET IDENTITY_INSERT dbo.DimTerritories OFF;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.DimWarehouses WHERE IdWarehouse = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimWarehouses ON;
            INSERT INTO dbo.DimWarehouses (IdWarehouse, WarehouseCode, WarehouseName, Active, IdTerritory)
            VALUES (0, '-', 'SIN ALMACEN', 'A', 0);
            SET IDENTITY_INSERT dbo.DimWarehouses OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar almacenes nuevos (IdTerritory = 0 por default)
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimWarehouses (WarehouseCode, WarehouseName, Active)
        SELECT s.WarehouseCode, s.WarehouseName, s.Active
        FROM #GoalWarehouses s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimWarehouses d
            WHERE d.WarehouseCode = s.WarehouseCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.WarehouseName = s.WarehouseName,
                d.Active        = s.Active
        FROM dbo.DimWarehouses d
        INNER JOIN #GoalWarehouses s ON s.WarehouseCode = d.WarehouseCode
        WHERE NOT EXISTS (
            SELECT d.WarehouseName, d.Active
            INTERSECT
            SELECT s.WarehouseName, s.Active
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para los que ya no vienen activos de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.Active = 'I'
        FROM dbo.DimWarehouses d
        WHERE d.IdWarehouse <> 0
          AND (d.Active IS NULL OR d.Active <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalWarehouses s WHERE s.WarehouseCode = d.WarehouseCode);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
