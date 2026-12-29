/*==================================================================================================
  dbo.sp_Update_DimWarehouses
  Origen  : DW_PRT.goal.warehouses, solo company_id = 19 y status = 'A'
  Fila 0  : 'SIN ALMACEN'
  Codigo  : VARCHAR(10), igual que DW_PRT.dw.Stock y Roma. Un codigo mas largo detiene la carga.
  Corto   : WarehouseNameShort = 'ALMACEN <SEDE>' (Chiclayo, Jaen o Piura); si el nombre no trae la
            sede, queda el nombre completo. Solo se llena si esta en NULL, asi que respeta lo
            corregido a mano. Para recalcularlo, ponerlo en NULL.
  Principal: IsMain = 'Y' marca el almacen principal de una sede. Lo mantiene sp_Update_DimBranches
            (sale de DimBranches.IdWarehouse); aqui la fila 0 y los almacenes nuevos entran con 'N'.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimWarehouses]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalWarehouses;
        CREATE TABLE #GoalWarehouses (
            WarehouseCode      varchar(10)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            WarehouseName      varchar(100) COLLATE DATABASE_DEFAULT NULL,
            WarehouseNameShort varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate         datetime     NULL,
            UpdateDate         datetime     NULL,
            Active             char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalWarehouses (WarehouseCode, WarehouseName, WarehouseNameShort, CreateDate, UpdateDate, Active)
        SELECT
            TRIM(w.code),
            LEFT(TRIM(w.name), 100),
            CASE WHEN w.name COLLATE Latin1_General_CI_AI LIKE '%CHICLAYO%' THEN 'ALMACEN CHICLAYO'
                 WHEN w.name COLLATE Latin1_General_CI_AI LIKE '%JAEN%'     THEN 'ALMACEN JAEN'
                 WHEN w.name COLLATE Latin1_General_CI_AI LIKE '%PIURA%'    THEN 'ALMACEN PIURA'
                 ELSE LEFT(TRIM(w.name), 100) END,
            w.created_at,
            w.updated_at,
            'A'
        FROM DW_PRT.goal.warehouses w
        WHERE w.company_id = @CompanyId
          AND w.status = 'A'
          AND NULLIF(TRIM(w.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimWarehouses WHERE IdWarehouse = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimWarehouses ON;
            INSERT INTO dbo.DimWarehouses (IdWarehouse, WarehouseCode, WarehouseName, WarehouseNameShort, Active, IsMain)
            VALUES (0, '-', 'SIN ALMACEN', 'SIN ALMACEN', 'A', 'N');
            SET IDENTITY_INSERT dbo.DimWarehouses OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar almacenes nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimWarehouses (WarehouseCode, WarehouseName, WarehouseNameShort, CreateDate, UpdateDate, Active, IsMain)
        SELECT s.WarehouseCode, s.WarehouseName, s.WarehouseNameShort, s.CreateDate, s.UpdateDate, s.Active, 'N'
        FROM #GoalWarehouses s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimWarehouses d
            WHERE d.WarehouseCode = s.WarehouseCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.WarehouseName      = s.WarehouseName,
                d.WarehouseNameShort = ISNULL(d.WarehouseNameShort, s.WarehouseNameShort),
                d.CreateDate         = s.CreateDate,
                d.UpdateDate         = s.UpdateDate,
                d.Active             = s.Active
        FROM dbo.DimWarehouses d
        INNER JOIN #GoalWarehouses s ON s.WarehouseCode = d.WarehouseCode
        WHERE NOT EXISTS (
            SELECT d.WarehouseName, d.WarehouseNameShort, d.CreateDate, d.UpdateDate, d.Active
            INTERSECT
            SELECT s.WarehouseName, ISNULL(d.WarehouseNameShort, s.WarehouseNameShort), s.CreateDate, s.UpdateDate, s.Active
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

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

        THROW;

    END CATCH;
END
GO
