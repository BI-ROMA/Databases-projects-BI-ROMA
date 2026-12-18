/*==================================================================================================
  dbo.sp_Update_DimTerritories
  Origen : DW_PRT.goal.territories, solo company_id = 19 y status = 'A' (Goal no tiene nombre)
  Fila 0 : 'SIN TERRITORIO'
  Manual : TerritoryName, TerritoryNameX, ZoneName, RegionName. TerritoryName nace igual al codigo
           y despues este SP no lo vuelve a tocar.
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimTerritories]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalTerritories;
        CREATE TABLE #GoalTerritories (
            TerritoryCode varchar(20) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            Active        char(1)     COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalTerritories (TerritoryCode, Active)
        SELECT
            TRIM(t.code),
            'A'
        FROM DW_PRT.goal.territories t
        WHERE t.company_id = @CompanyId
          AND t.status = 'A'
          AND NULLIF(TRIM(t.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimTerritories WHERE IdTerritory = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimTerritories ON;
            INSERT INTO dbo.DimTerritories (IdTerritory, TerritoryCode, TerritoryName, Active)
            VALUES (0, '-', 'SIN TERRITORIO', 'A');
            SET IDENTITY_INSERT dbo.DimTerritories OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar territorios nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimTerritories (TerritoryCode, TerritoryName, Active)
        SELECT s.TerritoryCode, s.TerritoryCode, s.Active
        FROM #GoalTerritories s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimTerritories d
            WHERE d.TerritoryCode = s.TerritoryCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: Active en una sola pasada. 'I' para los que ya no vienen activos de Goal.
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.Active = v.Active
        FROM dbo.DimTerritories d
        LEFT JOIN #GoalTerritories s ON s.TerritoryCode = d.TerritoryCode
        CROSS APPLY (VALUES (ISNULL(s.Active, 'I'))) v (Active)
        WHERE d.IdTerritory <> 0
          AND (d.Active IS NULL OR d.Active <> v.Active);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
