/*==================================================================================================
  dbo.sp_Update_DimTerritories
  Origen  : DW_PRT.goal.sales_team_groups (mesas), solo company_id = 19 y status = 'A'.
            No es goal.territories (esas son rutas): el territorio es la zona de venta de la mesa.
  Requiere: DimBranches ya cargada (sin dato o inactiva -> Id 0)
  Fila 0  : 'SIN TERRITORIO'
  Reglas  : - Zona = lo que sigue al primer guion del codigo de mesa: FER-CHI-CEN -> CHI-CEN. Es la
              misma zona que Goal pone en orders.zone_code. Cada zona distinta es un territorio.
            - Sede = la de las mesas de la zona (branch_id -> DimBranches).
            - IdBranch e IsActive salen siempre de Goal: 'I' si ninguna mesa activa usa la zona.
  Manual  : TerritoryName, TerritoryNameShort, ZoneName y RegionName. Este SP solo los llena si
            estan en NULL, con una regla provisional:
              sufijo CEN -> la sede (CHICLAYO); PRO -> sede + ' PROVINCIAS' / ' PROV.';
              otro sufijo -> sede + ' ' + sufijo. Zona y region = la sede.
            Despues se corrigen a mano y el SP no los vuelve a tocar.
  Fechas  : CreateDate = alta de la fila; UpdateDate lo pone el trigger cuando la fila cambia
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimTerritories]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: una fila por zona, con la sede de sus mesas y los nombres de la regla
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalTerritories;
        CREATE TABLE #GoalTerritories (
            TerritoryCode      varchar(10)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            TerritoryName      varchar(100) COLLATE DATABASE_DEFAULT NULL,
            TerritoryNameShort varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            ZoneName           varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            RegionName         varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            IdBranch           smallint     NOT NULL,
            IsActive           char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        WITH z AS (
            SELECT
                LEFT(SUBSTRING(TRIM(g.code), CHARINDEX('-', TRIM(g.code)) + 1, 50), 10) AS TerritoryCode,
                ISNULL(db.IdBranch, 0)                                               AS IdBranch
            FROM DW_PRT.goal.sales_team_groups g
            LEFT JOIN DW_PRT.goal.branches b
                ON b.id = g.branch_id AND b.company_id = @CompanyId AND b.status = 'A'
            LEFT JOIN dbo.DimBranches db
                ON db.BranchCode = TRIM(b.code) COLLATE DATABASE_DEFAULT
            WHERE g.company_id = @CompanyId
              AND g.status = 'A'
              AND TRIM(g.code) LIKE '%_-_%'
        ), t AS (
            SELECT TerritoryCode COLLATE DATABASE_DEFAULT AS TerritoryCode, MAX(IdBranch) AS IdBranch
            FROM z
            GROUP BY TerritoryCode
        )
        INSERT INTO #GoalTerritories (
            TerritoryCode, TerritoryName, TerritoryNameShort, ZoneName, RegionName, IdBranch, IsActive)
        SELECT
            t.TerritoryCode,
            LEFT(CASE x.Suffix WHEN 'CEN' THEN x.Branch
                               WHEN 'PRO' THEN x.Branch + ' PROVINCIAS'
                               ELSE x.Branch + ' ' + x.Suffix END, 100),
            LEFT(CASE x.Suffix WHEN 'CEN' THEN x.Branch
                               WHEN 'PRO' THEN x.Branch + ' PROV.'
                               ELSE x.Branch + ' ' + x.Suffix END, 50),
            LEFT(x.Branch, 50),
            LEFT(x.Branch, 50),
            t.IdBranch,
            'A'
        FROM t
        LEFT JOIN dbo.DimBranches br
            ON br.IdBranch = t.IdBranch
        CROSS APPLY (VALUES (
            ISNULL(NULLIF(br.BranchName, 'SIN SEDE'), t.TerritoryCode),
            -- sufijo = lo que sigue al ultimo guion de la zona (CHI-CEN -> CEN)
            RIGHT(t.TerritoryCode, CHARINDEX('-', REVERSE(t.TerritoryCode) + '-') - 1)
        )) x (Branch, Suffix);

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimTerritories WHERE IdTerritory = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimTerritories ON;
            INSERT INTO dbo.DimTerritories (
                IdTerritory, TerritoryCode, TerritoryName, TerritoryNameShort, ZoneName, RegionName,
                IdBranch, IsActive)
            VALUES (
                0, '-', 'SIN TERRITORIO', 'SIN TERRITORIO', 'SIN ZONA', 'SIN REGION', 0, 'A');
            SET IDENTITY_INSERT dbo.DimTerritories OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las zonas nuevas, con los nombres de la regla
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimTerritories (
            TerritoryCode, TerritoryName, TerritoryNameShort, ZoneName, RegionName, IdBranch, IsActive)
        SELECT
            s.TerritoryCode, s.TerritoryName, s.TerritoryNameShort, s.ZoneName, s.RegionName,
            s.IdBranch, s.IsActive
        FROM #GoalTerritories s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimTerritories d
            WHERE d.TerritoryCode = s.TerritoryCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL).
        --         Los nombres solo se llenan si estan en NULL: los corregidos a mano se respetan.
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.TerritoryName      = n.TerritoryName,
                d.TerritoryNameShort = n.TerritoryNameShort,
                d.ZoneName           = n.ZoneName,
                d.RegionName         = n.RegionName,
                d.IdBranch           = n.IdBranch,
                d.IsActive           = n.IsActive
        FROM dbo.DimTerritories d
        INNER JOIN #GoalTerritories s ON s.TerritoryCode = d.TerritoryCode
        CROSS APPLY (VALUES (
            ISNULL(d.TerritoryName,      s.TerritoryName),
            ISNULL(d.TerritoryNameShort, s.TerritoryNameShort),
            ISNULL(d.ZoneName,           s.ZoneName),
            ISNULL(d.RegionName,         s.RegionName),
            s.IdBranch,
            s.IsActive
        )) n (TerritoryName, TerritoryNameShort, ZoneName, RegionName, IdBranch, IsActive)
        WHERE NOT EXISTS (
            SELECT d.TerritoryName, d.TerritoryNameShort, d.ZoneName, d.RegionName, d.IdBranch, d.IsActive
            INTERSECT
            SELECT n.TerritoryName, n.TerritoryNameShort, n.ZoneName, n.RegionName, n.IdBranch, n.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para las zonas que ya no tienen mesas activas en Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimTerritories d
        WHERE d.IdTerritory <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalTerritories s WHERE s.TerritoryCode = d.TerritoryCode);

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
