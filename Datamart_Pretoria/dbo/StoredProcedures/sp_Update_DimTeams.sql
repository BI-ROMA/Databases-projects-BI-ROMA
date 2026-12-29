/*==================================================================================================
  dbo.sp_Update_DimTeams
  Origen  : DW_PRT.goal.sales_team_groups (mesas), solo company_id = 19 y status = 'A'.
            Nombres cruzados con Goal: ver sp_Update_DimTeamGroups.
  Requiere: DimTeamGroups, DimBranches y DimTerritories ya cargadas (sin dato o inactivo -> Id 0)
  Territorio: la zona del codigo de mesa (FER-CHI-CEN -> CHI-CEN) cruzada con DimTerritories.TerritoryCode
  Fila 0  : 'SIN MESA'
  Manual  : IdSupervisor. La mesa nueva nace con el supervisor 'GENERAL' (0 si no existe); despues
            se cambia a mano y este SP no lo vuelve a tocar. DimSupervisors la carga
            sp_Update_DimSupervisors (antes de este SP) y DimSalesHeads se llena a mano: aqui solo
            se crea su fila 0, porque la mesa referencia al supervisor (FK).
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimTeams]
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
        DROP TABLE IF EXISTS #GoalTeams;
        CREATE TABLE #GoalTeams (
            TeamCode    varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            TeamName    varchar(100) COLLATE DATABASE_DEFAULT NULL,
            IdTeamGroup smallint     NOT NULL,
            IdBranch    smallint     NOT NULL,
            IdTerritory smallint     NOT NULL,
            CreateDate  datetime     NULL,
            UpdateDate  datetime     NULL,
            IsActive    char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalTeams (
            TeamCode, TeamName, IdTeamGroup, IdBranch, IdTerritory, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(g.code),
            LEFT(TRIM(g.name), 100),
            ISNULL(dg.IdTeamGroup, 0),
            ISNULL(db.IdBranch, 0),
            ISNULL(dz.IdTerritory, 0),
            g.created_at,
            g.updated_at,
            'A'
        FROM DW_PRT.goal.sales_team_groups g
        LEFT JOIN DW_PRT.goal.sales_teams t
            ON t.id = g.sales_team_id AND t.status = 'A'
        LEFT JOIN dbo.DimTeamGroups dg
            ON dg.TeamGroupCode = TRIM(t.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.branches b
            ON b.id = g.branch_id AND b.company_id = @CompanyId AND b.status = 'A'
        LEFT JOIN dbo.DimBranches db
            ON db.BranchCode = TRIM(b.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimTerritories dz
            ON dz.TerritoryCode = SUBSTRING(TRIM(g.code), CHARINDEX('-', TRIM(g.code)) + 1, 50) COLLATE DATABASE_DEFAULT
        WHERE g.company_id = @CompanyId
          AND g.status = 'A'
          AND NULLIF(TRIM(g.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimSalesHeads WHERE IdSalesHead = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimSalesHeads ON;
            INSERT INTO dbo.DimSalesHeads (
                IdSalesHead, SalesHeadCode, SalesHeadName, SalesHeadNameShort, IdIDType, IsActive)
            VALUES (
                0, '-', 'SIN JEFE DE VENTA', 'SIN JEFE DE VENTA', 0, 'A');
            SET IDENTITY_INSERT dbo.DimSalesHeads OFF;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.DimSupervisors WHERE IdSupervisor = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimSupervisors ON;
            INSERT INTO dbo.DimSupervisors (
                IdSupervisor, SupervisorCode, SupervisorName, SupervisorNameShort, IdIDType, IdSalesHead, IsActive)
            VALUES (
                0, '-', 'SIN SUPERVISOR', 'SIN SUPERVISOR', 0, 0, 'A');
            SET IDENTITY_INSERT dbo.DimSupervisors OFF;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.DimTeams WHERE IdTeam = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimTeams ON;
            INSERT INTO dbo.DimTeams (
                IdTeam, TeamCode, TeamName, IdTeamGroup, IdBranch, IdTerritory, IdSupervisor, IsActive)
            VALUES (
                0, '-', 'SIN MESA', 0, 0, 0, 0, 'A');
            SET IDENTITY_INSERT dbo.DimTeams OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las mesas nuevas, con el supervisor GENERAL
        ----------------------------------------------------------------------------------------
        DECLARE @IdGeneral smallint = ISNULL(
            (SELECT IdSupervisor FROM dbo.DimSupervisors WHERE SupervisorCode = 'GENERAL'), 0);

        INSERT INTO dbo.DimTeams (
            TeamCode, TeamName, IdTeamGroup, IdBranch, IdTerritory, IdSupervisor, CreateDate, UpdateDate, IsActive)
        SELECT
            s.TeamCode, s.TeamName, s.IdTeamGroup, s.IdBranch, s.IdTerritory, @IdGeneral, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalTeams s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimTeams d
            WHERE d.TeamCode = s.TeamCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.TeamName    = s.TeamName,
                d.IdTeamGroup = s.IdTeamGroup,
                d.IdBranch    = s.IdBranch,
                d.IdTerritory = s.IdTerritory,
                d.CreateDate  = s.CreateDate,
                d.UpdateDate  = s.UpdateDate,
                d.IsActive    = s.IsActive
        FROM dbo.DimTeams d
        INNER JOIN #GoalTeams s ON s.TeamCode = d.TeamCode
        WHERE NOT EXISTS (
            SELECT d.TeamName, d.IdTeamGroup, d.IdBranch, d.IdTerritory, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.TeamName, s.IdTeamGroup, s.IdBranch, s.IdTerritory, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimTeams d
        WHERE d.IdTeam <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalTeams s WHERE s.TeamCode = d.TeamCode);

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
