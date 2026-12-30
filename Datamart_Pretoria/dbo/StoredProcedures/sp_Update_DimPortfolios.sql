/*==================================================================================================
  dbo.sp_Update_DimPortfolios
  Origen  : DW_PRT.goal.portfolios, solo company_id = 19 y status = 'A'
  Mesa    : la de Goal (sales_team_groups), este activa o no. Si la mesa esta inactiva en Goal, la
            cartera queda con IsActive = 'I' aunque Goal la tenga activa.
  Requiere: DimTeams, DimChannels, DimSellers y DimSupervisors ya cargadas (sin dato o inactivo -> Id 0)
  Fila 0  : 'SIN CARTERA'
  Vendedor: IdSeller = vendedor asignado hoy. Goal solo guarda la asignacion actual; la de cada mes
            queda en DimHistoryPortfolios y cada cambio en DimXProcessLOG.
            Cartera vacante (sin seller_id o con el vendedor generico de Goal "-Ningun empleado del
            departamento de ventas-") -> SIN VENDEDOR (SellerCode = -1). Vendedor que no cruza -> 0.
            Vendedor dado de baja en Goal: la cartera lo conserva mientras Goal no la reasigne (DimSellers
            lo guarda con IsActive = 'I'), para que la foto del mes muestre que tiene un vendedor inactivo.
  Jerarquia: IdSupervisor = el supervisor de la mesa (DimTeams.IdSupervisor, que sp_Update_DimTeams toma de
            Goal), IdSalesHead = el jefe de ese supervisor (DimSupervisors.IdSalesHead) y SellerIsActive =
            estado del vendedor (DimSellers.IsActive). Se calculan en cada corrida: el supervisor se cambia en
            Goal (en la mesa) y el jefe en DimSupervisors, no aqui.
            La foto del mes (DimHistoryPortfolios) los toma de esta tabla.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimPortfolios]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        DECLARE @IdNoSeller smallint = (SELECT IdSeller FROM dbo.DimSellers WHERE SellerCode = -1);

        IF @IdNoSeller IS NULL
            THROW 50011, 'DimSellers no tiene la fila SIN VENDEDOR (SellerCode = -1). Ejecutar sp_Update_DimSellers.', 1;

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalPortfolios;
        CREATE TABLE #GoalPortfolios (
            PortfolioCode varchar(20) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            IdTeam        smallint    NOT NULL,
            IdChannel     smallint    NOT NULL,
            IdSeller      smallint    NOT NULL,
            IdSupervisor  smallint    NOT NULL,
            IdSalesHead   smallint    NOT NULL,
            SellerIsActive char(1)    COLLATE DATABASE_DEFAULT NULL,
            CreateDate    datetime    NULL,
            UpdateDate    datetime    NULL,
            IsActive      char(1)     COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalPortfolios (
            PortfolioCode, IdTeam, IdChannel, IdSeller, IdSupervisor, IdSalesHead, SellerIsActive,
            CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(p.code),
            ISNULL(dt.IdTeam, 0),
            ISNULL(dc.IdChannel, 0),
            x.IdSeller,
            ISNULL(dt.IdSupervisor, 0),
            ISNULL(dv.IdSalesHead, 0),
            sx.IsActive,
            p.created_at,
            p.updated_at,
            CASE WHEN g.status <> 'A' THEN 'I' ELSE 'A' END   -- mesa inactiva -> cartera inactiva
        FROM DW_PRT.goal.portfolios p
        LEFT JOIN DW_PRT.goal.sales_team_groups g   -- activa o no: la cartera conserva su mesa
            ON g.id = p.sales_team_group_id AND g.company_id = @CompanyId
        LEFT JOIN dbo.DimTeams dt
            ON dt.TeamCode = TRIM(g.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.customer_channels c
            ON c.id = p.customer_channel_id AND c.status = 'A'
        LEFT JOIN dbo.DimChannels dc
            ON dc.ChannelCode = TRIM(c.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.sellers s   -- solo para reconocer el vendedor generico
            ON s.id = p.seller_id AND s.company_id = @CompanyId AND s.status = 'A'
        LEFT JOIN dbo.DimSellers ds       -- tambien el vendedor dado de baja (IsActive = 'I')
            ON ds.SellerCode = p.seller_id
        CROSS APPLY (VALUES (
            CASE WHEN p.seller_id IS NULL
                   OR s.name LIKE '%Ning_n empleado del departamento de ventas%'
                   OR ds.SellerName LIKE '%Ning_n empleado del departamento de ventas%' THEN @IdNoSeller
                 ELSE ISNULL(ds.IdSeller, 0) END)) x (IdSeller)
        LEFT JOIN dbo.DimSellers sx       -- el vendedor que queda en la cartera, para su estado
            ON sx.IdSeller = x.IdSeller
        LEFT JOIN dbo.DimSupervisors dv   -- el supervisor de la mesa, para su jefe
            ON dv.IdSupervisor = dt.IdSupervisor
        WHERE p.company_id = @CompanyId
          AND p.status = 'A'
          AND NULLIF(TRIM(p.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimPortfolios WHERE IdPortfolio = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimPortfolios ON;
            INSERT INTO dbo.DimPortfolios (
                IdPortfolio, PortfolioCode, IdTeam, IdChannel, IdSeller, IdSupervisor, IdSalesHead, IsActive,
                SellerIsActive)
            VALUES (
                0, 'SIN CARTERA', 0, 0, 0, 0, 0, 'A', 'A');
            SET IDENTITY_INSERT dbo.DimPortfolios OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las carteras nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimPortfolios (
            PortfolioCode, IdTeam, IdChannel, IdSeller, IdSupervisor, IdSalesHead, IsActive, SellerIsActive,
            CreateDate, UpdateDate)
        SELECT
            s.PortfolioCode, s.IdTeam, s.IdChannel, s.IdSeller, s.IdSupervisor, s.IdSalesHead, s.IsActive,
            s.SellerIsActive, s.CreateDate, s.UpdateDate
        FROM #GoalPortfolios s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimPortfolios d
            WHERE d.PortfolioCode = s.PortfolioCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IdTeam         = s.IdTeam,
                d.IdChannel      = s.IdChannel,
                d.IdSeller       = s.IdSeller,
                d.IdSupervisor   = s.IdSupervisor,
                d.IdSalesHead    = s.IdSalesHead,
                d.SellerIsActive = s.SellerIsActive,
                d.CreateDate     = s.CreateDate,
                d.UpdateDate     = s.UpdateDate,
                d.IsActive       = s.IsActive
        FROM dbo.DimPortfolios d
        INNER JOIN #GoalPortfolios s ON s.PortfolioCode = d.PortfolioCode
        WHERE NOT EXISTS (
            SELECT d.IdTeam, d.IdChannel, d.IdSeller, d.IdSupervisor, d.IdSalesHead, d.SellerIsActive,
                   d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.IdTeam, s.IdChannel, s.IdSeller, s.IdSupervisor, s.IdSalesHead, s.SellerIsActive,
                   s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimPortfolios d
        WHERE d.IdPortfolio <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalPortfolios s WHERE s.PortfolioCode = d.PortfolioCode);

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
