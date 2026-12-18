/*==================================================================================================
  dbo.sp_Update_DimBrands
  Origen : DW_PRT.goal.brands, solo company_id = 19 y status = 'A', con al menos un producto igual
  Fila 0 : 'SIN MARCA'
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimBrands]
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
        DROP TABLE IF EXISTS #GoalBrands;
        CREATE TABLE #GoalBrands (
            BrandCode  varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            BrandName  varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate datetime     NULL,
            UpdateDate datetime     NULL,
            IsActive   char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalBrands (BrandCode, BrandName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(b.code),
            LEFT(TRIM(b.name), 100),
            b.created_at,
            b.updated_at,
            'A'
        FROM DW_PRT.goal.brands b
        WHERE b.company_id = @CompanyId
          AND b.status = 'A'
          AND NULLIF(TRIM(b.code), '') IS NOT NULL
          AND EXISTS (SELECT 1 FROM DW_PRT.goal.products p
                      WHERE p.brand_id = b.id AND p.company_id = @CompanyId AND p.status = 'A');

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimBrands WHERE IdBrand = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimBrands ON;
            INSERT INTO dbo.DimBrands (IdBrand, BrandCode, BrandName, IsActive)
            VALUES (0, '-', 'SIN MARCA', 'A');
            SET IDENTITY_INSERT dbo.DimBrands OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las filas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimBrands (BrandCode, BrandName, CreateDate, UpdateDate, IsActive)
        SELECT s.BrandCode, s.BrandName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalBrands s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimBrands d
            WHERE d.BrandCode = s.BrandCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.BrandName  = s.BrandName,
                d.CreateDate = s.CreateDate,
                d.UpdateDate = s.UpdateDate,
                d.IsActive   = s.IsActive
        FROM dbo.DimBrands d
        INNER JOIN #GoalBrands s ON s.BrandCode = d.BrandCode
        WHERE NOT EXISTS (
            SELECT d.BrandName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.BrandName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para las que ya no vienen activas de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimBrands d
        WHERE d.IdBrand <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalBrands s WHERE s.BrandCode = d.BrandCode);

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
