/*==================================================================================================
  dbo.sp_Update_DimVisitDay
  Origen : DW_PRT.goal.sales_schedules, solo company_id = 19 y status = 'A'
  Fila 0 : 'SIN DIA DE VISITA'
  Codigo : cada digito distinto de cero es un dia de la semana (0000356 = dias 3, 5 y 6).
           VisitDayFrequency = cantidad de esos dias (0000356 -> 3)
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimVisitDay]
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
        DROP TABLE IF EXISTS #GoalVisitDay;
        CREATE TABLE #GoalVisitDay (
            VisitDayCode      varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            VisitDayName      varchar(100) COLLATE DATABASE_DEFAULT NULL,
            VisitDayFrequency smallint     NULL,
            CreateDate        datetime     NULL,
            UpdateDate        datetime     NULL,
            IsActive          char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalVisitDay (VisitDayCode, VisitDayName, VisitDayFrequency, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(v.code),
            LEFT(TRIM(v.name), 100),
            LEN(REPLACE(TRIM(v.code), '0', '')),
            v.created_at,
            v.updated_at,
            'A'
        FROM DW_PRT.goal.sales_schedules v
        WHERE v.company_id = @CompanyId
          AND v.status = 'A'
          AND NULLIF(TRIM(v.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimVisitDay WHERE IdVisitDay = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimVisitDay ON;
            INSERT INTO dbo.DimVisitDay (IdVisitDay, VisitDayCode, VisitDayName, VisitDayFrequency, IsActive)
            VALUES (0, '-', 'SIN DIA DE VISITA', 0, 'A');
            SET IDENTITY_INSERT dbo.DimVisitDay OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las filas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimVisitDay (VisitDayCode, VisitDayName, VisitDayFrequency, CreateDate, UpdateDate, IsActive)
        SELECT s.VisitDayCode, s.VisitDayName, s.VisitDayFrequency, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalVisitDay s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimVisitDay d
            WHERE d.VisitDayCode = s.VisitDayCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.VisitDayName      = s.VisitDayName,
                d.VisitDayFrequency = s.VisitDayFrequency,
                d.CreateDate        = s.CreateDate,
                d.UpdateDate        = s.UpdateDate,
                d.IsActive          = s.IsActive
        FROM dbo.DimVisitDay d
        INNER JOIN #GoalVisitDay s ON s.VisitDayCode = d.VisitDayCode
        WHERE NOT EXISTS (
            SELECT d.VisitDayName, d.VisitDayFrequency, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.VisitDayName, s.VisitDayFrequency, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para las que ya no vienen activas de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimVisitDay d
        WHERE d.IdVisitDay <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalVisitDay s WHERE s.VisitDayCode = d.VisitDayCode);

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
