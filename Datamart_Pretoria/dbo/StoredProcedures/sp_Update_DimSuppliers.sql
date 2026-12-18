/*==================================================================================================
  dbo.sp_Update_DimSuppliers
  Origen : DW_PRT.goal.suppliers, solo company_id = 19 y status = 'A', con al menos un producto igual
  Fila 0 : 'SIN PROVEEDOR'
  Manual : SupplierLogin, Segment (este SP no los toca)
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimSuppliers]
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
        --         Solo entran activos; los que dejan de venir pasan a 'I' en el PASO 5.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalSuppliers;
        CREATE TABLE #GoalSuppliers (
            SupplierCode varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            SupplierName varchar(200) COLLATE DATABASE_DEFAULT NULL,
            IsActive     char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalSuppliers (SupplierCode, SupplierName, IsActive)
        SELECT
            TRIM(s.code),
            LEFT(TRIM(s.name), 200),
            'A'
        FROM DW_PRT.goal.suppliers s
        WHERE s.company_id = @CompanyId
          AND s.status = 'A'
          AND NULLIF(TRIM(s.code), '') IS NOT NULL
          AND EXISTS (SELECT 1 FROM DW_PRT.goal.products p
                      WHERE p.supplier_id = s.id AND p.company_id = @CompanyId AND p.status = 'A');

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimSuppliers WHERE IdSupplier = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimSuppliers ON;
            INSERT INTO dbo.DimSuppliers (IdSupplier, SupplierCode, SupplierName, IsActive)
            VALUES (0, '-', 'SIN PROVEEDOR', 'A');
            SET IDENTITY_INSERT dbo.DimSuppliers OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar proveedores nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimSuppliers (SupplierCode, SupplierName, IsActive)
        SELECT s.SupplierCode, s.SupplierName, s.IsActive
        FROM #GoalSuppliers s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimSuppliers d
            WHERE d.SupplierCode = s.SupplierCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.SupplierName = s.SupplierName,
                d.IsActive     = s.IsActive
        FROM dbo.DimSuppliers d
        INNER JOIN #GoalSuppliers s ON s.SupplierCode = d.SupplierCode
        WHERE NOT EXISTS (
            SELECT d.SupplierName, d.IsActive
            INTERSECT
            SELECT s.SupplierName, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para los que ya no vienen activos de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimSuppliers d
        WHERE d.IdSupplier <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalSuppliers s WHERE s.SupplierCode = d.SupplierCode);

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
