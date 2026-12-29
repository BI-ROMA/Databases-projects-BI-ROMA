/*==================================================================================================
  dbo.sp_Update_DimBranches
  Origen  : DW_PRT.goal.branches (sedes), solo company_id = 19 y status = 'A'
  Requiere: DimWarehouses
  Fila 0  : 'SIN SEDE'
  Almacen : IdWarehouse = almacen principal de la sede: codigo que termina en PR1 y el nombre de la
            sede como palabra en el nombre de Goal ('Alm. Chiclayo Principal' es de CHICLAYO). Goal no
            dice de que sede es cada almacen; con esta regla una sede nueva toma su principal sola.
            Lo usan los hechos de ventas cuando el pedido no trae almacen.
            Solo se llena si esta en NULL, asi que respeta lo corregido a mano.
  Principal: llena DimWarehouses.IsMain en cada corrida: 'Y' el almacen de alguna sede (IdWarehouse),
            'N' el resto y la fila 0. Si se corrige IdWarehouse a mano, IsMain lo sigue.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimBranches]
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
        DROP TABLE IF EXISTS #GoalBranches;
        CREATE TABLE #GoalBranches (
            BranchCode varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            BranchName varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate datetime     NULL,
            UpdateDate datetime     NULL,
            IsActive   char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalBranches (
            BranchCode, BranchName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(b.code),
            LEFT(TRIM(b.name), 100),
            b.created_at,
            b.updated_at,
            'A'
        FROM DW_PRT.goal.branches b
        WHERE b.company_id = @CompanyId
          AND b.status = 'A'
          AND NULLIF(TRIM(b.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimBranches WHERE IdBranch = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimBranches ON;
            INSERT INTO dbo.DimBranches (
                IdBranch, BranchCode, BranchName, IsActive, IdWarehouse)
            VALUES (
                0, '-', 'SIN SEDE', 'A', 0);
            SET IDENTITY_INSERT dbo.DimBranches OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las filas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimBranches (
            BranchCode, BranchName, CreateDate, UpdateDate, IsActive)
        SELECT
            s.BranchCode, s.BranchName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalBranches s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimBranches d
            WHERE d.BranchCode = s.BranchCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.BranchName = s.BranchName,
                d.CreateDate = s.CreateDate,
                d.UpdateDate = s.UpdateDate,
                d.IsActive   = s.IsActive
        FROM dbo.DimBranches d
        INNER JOIN #GoalBranches s ON s.BranchCode = d.BranchCode
        WHERE NOT EXISTS (
            SELECT d.BranchName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.BranchName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimBranches d
        WHERE d.IdBranch <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalBranches s WHERE s.BranchCode = d.BranchCode);

        ----------------------------------------------------------------------------------------
        -- PASO 6: almacen principal de la sede, solo donde esta en NULL (respeta lo manual).
        --         El nombre de la sede va como palabra completa (sin tildes ni mayusculas): asi
        --         ICA no toma 'Alm. Huancavelica Principal'. Si hay dos, el de menor Id.
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IdWarehouse = CASE WHEN d.IdBranch = 0 THEN 0 ELSE w.IdWarehouse END
        FROM dbo.DimBranches d
        OUTER APPLY (
            SELECT TOP (1) x.IdWarehouse
            FROM dbo.DimWarehouses x
            WHERE x.WarehouseCode LIKE '%PR1'
              AND x.Active = 'A'
              AND (' ' + REPLACE(x.WarehouseName, '.', ' ') + ' ') COLLATE Latin1_General_CI_AI
                  LIKE ('% ' + d.BranchName + ' %') COLLATE Latin1_General_CI_AI
            ORDER BY x.IdWarehouse
        ) w
        WHERE d.IdWarehouse IS NULL
          AND (d.IdBranch = 0 OR w.IdWarehouse IS NOT NULL);

        ----------------------------------------------------------------------------------------
        -- PASO 7: DimWarehouses.IsMain = 'Y' para el almacen de alguna sede, 'N' para el resto
        --         (fila 0 incluida). Solo cambia las filas que no tienen el valor correcto.
        ----------------------------------------------------------------------------------------
        UPDATE w
            SET w.IsMain = m.IsMain
        FROM dbo.DimWarehouses w
        CROSS APPLY (
            SELECT CASE WHEN w.IdWarehouse <> 0
                         AND EXISTS (SELECT 1 FROM dbo.DimBranches b
                                     WHERE b.IdBranch <> 0 AND b.IdWarehouse = w.IdWarehouse)
                        THEN 'Y' ELSE 'N' END AS IsMain
        ) m
        WHERE w.IsMain IS NULL OR w.IsMain <> m.IsMain;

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
