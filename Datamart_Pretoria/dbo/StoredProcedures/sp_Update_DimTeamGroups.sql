/*==================================================================================================
  dbo.sp_Update_DimTeamGroups
  Origen : DW_PRT.goal.sales_teams (FERRATA, MINERVIA...), status = 'A', solo los equipos que tienen
           alguna mesa activa de company_id = 19 (la tabla de Goal no tiene company_id).
  Nombres: estan cruzados entre Goal y el datamart, que sigue la jerarquia de Roma:
               goal.sales_teams       -> DimTeamGroups (equipo)
               goal.sales_team_groups -> DimTeams      (mesa)
  Fila 0 : 'SIN EQUIPO'
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimTeamGroups]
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
        DROP TABLE IF EXISTS #GoalTeamGroups;
        CREATE TABLE #GoalTeamGroups (
            TeamGroupCode varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            TeamGroupName varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate    datetime     NULL,
            UpdateDate    datetime     NULL,
            IsActive      char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalTeamGroups (
            TeamGroupCode, TeamGroupName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(t.code),
            LEFT(TRIM(t.name), 100),
            t.created_at,
            t.updated_at,
            'A'
        FROM DW_PRT.goal.sales_teams t
        WHERE t.status = 'A'
          AND NULLIF(TRIM(t.code), '') IS NOT NULL
          AND EXISTS (SELECT 1 FROM DW_PRT.goal.sales_team_groups g
                      WHERE g.sales_team_id = t.id AND g.company_id = @CompanyId AND g.status = 'A');

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimTeamGroups WHERE IdTeamGroup = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimTeamGroups ON;
            INSERT INTO dbo.DimTeamGroups (
                IdTeamGroup, TeamGroupCode, TeamGroupName, IsActive)
            VALUES (
                0, '-', 'SIN EQUIPO', 'A');
            SET IDENTITY_INSERT dbo.DimTeamGroups OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los equipos nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimTeamGroups (
            TeamGroupCode, TeamGroupName, CreateDate, UpdateDate, IsActive)
        SELECT
            s.TeamGroupCode, s.TeamGroupName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalTeamGroups s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimTeamGroups d
            WHERE d.TeamGroupCode = s.TeamGroupCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.TeamGroupName = s.TeamGroupName,
                d.CreateDate    = s.CreateDate,
                d.UpdateDate    = s.UpdateDate,
                d.IsActive      = s.IsActive
        FROM dbo.DimTeamGroups d
        INNER JOIN #GoalTeamGroups s ON s.TeamGroupCode = d.TeamGroupCode
        WHERE NOT EXISTS (
            SELECT d.TeamGroupName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.TeamGroupName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimTeamGroups d
        WHERE d.IdTeamGroup <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalTeamGroups s WHERE s.TeamGroupCode = d.TeamGroupCode);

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
