/*==================================================================================================
  dbo.sp_Update_DimUnits
  Origen : DW_PRT.goal.unit_measures, solo company_id = 19 y status = 'A' (todas las activas,
           las use o no un producto; la tabla de Goal no tiene deleted_at)
  Fila 0 : 'SIN UNIDAD'
  Uso    : Fact_Stock cruza su unidad (medida de almacen del producto) por UnitCode
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimUnits]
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
        --         Solo entran activas; las que dejan de venir pasan a 'I' en el PASO 5.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalUnits;
        CREATE TABLE #GoalUnits (
            UnitCode   varchar(10) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            UnitName   varchar(50) COLLATE DATABASE_DEFAULT NULL,
            CreateDate datetime    NULL,
            UpdateDate datetime    NULL,
            IsActive   char(1)     COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalUnits (UnitCode, UnitName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(u.code),
            LEFT(TRIM(u.name), 50),
            u.created_at,
            u.updated_at,
            'A'
        FROM DW_PRT.goal.unit_measures u
        WHERE u.company_id = @CompanyId
          AND u.status = 'A'
          AND NULLIF(TRIM(u.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimUnits WHERE IdUnit = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimUnits ON;
            INSERT INTO dbo.DimUnits (IdUnit, UnitCode, UnitName, IsActive)
            VALUES (0, '-', 'SIN UNIDAD', 'A');
            SET IDENTITY_INSERT dbo.DimUnits OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las filas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimUnits (UnitCode, UnitName, CreateDate, UpdateDate, IsActive)
        SELECT s.UnitCode, s.UnitName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalUnits s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimUnits d
            WHERE d.UnitCode = s.UnitCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.UnitName   = s.UnitName,
                d.CreateDate = s.CreateDate,
                d.UpdateDate = s.UpdateDate,
                d.IsActive   = s.IsActive
        FROM dbo.DimUnits d
        INNER JOIN #GoalUnits s ON s.UnitCode = d.UnitCode
        WHERE NOT EXISTS (
            SELECT d.UnitName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.UnitName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para las que ya no vienen activas de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimUnits d
        WHERE d.IdUnit <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalUnits s WHERE s.UnitCode = d.UnitCode);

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
