/* ============================================================================
   dbo.sp_Update_AllDimensions
   ----------------------------------------------------------------------------
   Orquestador de la carga diaria de dimensiones (origen: DW_PRT.goal).

   USO:
       EXEC dbo.sp_Update_AllDimensions;                     -- periodo actual
       EXEC dbo.sp_Update_AllDimensions @Period = '202609';  -- periodo explicito
       EXEC dbo.sp_Update_AllDimensions @ContinueOnError = 1;-- no aborta al fallar
       EXEC dbo.sp_Update_AllDimensions @Debug = 1;          -- solo lista el plan
       EXEC dbo.sp_Update_AllDimensions @ValidateGoal = 0;   -- carga aunque Goal haya bajado a menos de la mitad

   DECISIONES DE DISENO
   ----------------------------------------------------------------------------
   1. SIN TRANSACCION ENVOLVENTE.
      Cada SP hijo abre y cierra su propia transaccion. Si el orquestador
      abriera una, los COMMIT de los hijos solo bajarian @@TRANCOUNT sin
      confirmar nada, y un ROLLBACK de cualquier hijo desharia TODO lo
      anterior. Cada paso es su propia unidad de trabajo.

   2. @ContinueOnError = 0 POR DEFECTO.
      Con dependencias encadenadas (Suppliers + Classifications + Brands + Units -> Products),
      seguir despues de un fallo produce dimensiones a medio cargar que el
      cubo levanta como si fueran validas. Mejor parar y avisar.

   3. VALIDA GOAL ANTES DEL PASO 1.
      Se detiene sin tocar nada si una tabla de goal esta vacia, tiene menos de
      la mitad de las filas activas de su dimension o tiene dos cargas de
      Airbyte a la vez. El motivo queda en DimXProcessETL (paso 0, ERROR).
      Si Goal bajo tanto a proposito, correrlo una vez con @ValidateGoal = 0.

   ============================================================================ */

CREATE   PROCEDURE [dbo].[sp_Update_AllDimensions]
    @Period          char(6) = NULL,   -- NULL = periodo actual (yyyyMM)
    @ContinueOnError bit     = 0,
    @Debug           bit     = 0,      -- 1 = muestra el plan y no ejecuta nada
    @ValidateGoal    bit     = 1       -- 0 = no valida las tablas de goal
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @RunId        uniqueidentifier = NEWID(),
            @Orchestrator sysname          = OBJECT_NAME(@@PROCID),
            @StepNumber   int,
            @StepName     sysname,
            @NeedsPeriod  bit,
            @IdLog        bigint,
            @Sql          nvarchar(500),
            @T0           datetime2(3),
            @Total        int,
            @Fallos       int = 0;

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    ------------------------------------------------------------------------
    -- PLAN DE EJECUCION
    ------------------------------------------------------------------------
    -- El orden NO es arbitrario: cada SP lee dimensiones que los anteriores
    -- acaban de poblar. Los comentarios indican la dependencia real.
    ------------------------------------------------------------------------
    DECLARE @Plan TABLE
    (
        StepNumber  int     NOT NULL PRIMARY KEY,
        StepName    sysname NOT NULL,
        NeedsPeriod bit     NOT NULL
    );

    INSERT INTO @Plan (StepNumber, StepName, NeedsPeriod) VALUES
        ( 1, 'sp_Update_DimDates',            0),  -- solo escribe antes de las 6 a. m. (o con @Forzar = 1)
        ( 2, 'sp_Update_DimSuppliers',        0),
        ( 3, 'sp_Update_DimClassifications',  0),
        ( 4, 'sp_Update_DimBrands',           0),
        ( 5, 'sp_Update_DimUnits',            0),  -- lo usan DimProducts y los hechos
        ( 6, 'sp_Update_DimProducts',         0),  -- requiere DimSuppliers + DimClassifications + DimBrands + DimUnits
        ( 7, 'sp_Update_DimWarehouses',       0),
        ( 8, 'sp_Update_DimVisitDay',         0),
        ( 9, 'sp_Update_DimUbigeos',          0),
        (10, 'sp_Update_DimBranches',         0),  -- requiere DimWarehouses; llena DimWarehouses.IsMain
        (11, 'sp_Update_DimTerritories',      0),  -- requiere DimBranches
        (12, 'sp_Update_DimChannels',         0),
        (13, 'sp_Update_DimTeamGroups',       0),
        (14, 'sp_Update_DimSupervisors',      0),  -- datos de Goal; IdSalesHead es manual
        (15, 'sp_Update_DimTeams',            0),  -- requiere DimTeamGroups + DimBranches + DimTerritories + DimSupervisors
        (16, 'sp_Update_DimSellers',          0),
        (17, 'sp_Update_DimPortfolios',       0),  -- requiere DimTeams + DimChannels + DimSellers
        (18, 'sp_Update_DimHistoryPortfolios',0),  -- requiere DimPortfolios + DimTeams
        (19, 'sp_Update_DimBusinessType',     0),
        (20, 'sp_Update_DimCustomers',        0),  -- requiere DimBusinessType + DimUbigeos
        (21, 'sp_Update_DimPromotions',       0);  -- DimOrders y DimDocuments se cargan con su hecho, por periodo

    SELECT @Total = COUNT(*) FROM @Plan;

    ------------------------------------------------------------------------
    -- MODO DEBUG: muestra el plan sin ejecutar
    ------------------------------------------------------------------------
    IF @Debug = 1
    BEGIN
        SELECT StepNumber,
               StepName,
               Parametro = CASE WHEN NeedsPeriod = 1 THEN @Period ELSE NULL END,
               Existe    = CASE WHEN OBJECT_ID('dbo.' + StepName, 'P') IS NULL
                                THEN 'NO EXISTE' ELSE 'OK' END
        FROM @Plan
        ORDER BY StepNumber;
        RETURN;
    END

    ------------------------------------------------------------------------
    -- VALIDACION PREVIA: que todos los SP existan antes de empezar.
    -- Mejor fallar en el paso 0 que a medio camino con la mitad cargada.
    ------------------------------------------------------------------------
    IF EXISTS (SELECT 1 FROM @Plan WHERE OBJECT_ID('dbo.' + StepName, 'P') IS NULL)
    BEGIN
        DECLARE @Faltantes nvarchar(2000) =
            (SELECT STRING_AGG(StepName, ', ') WITHIN GROUP (ORDER BY StepNumber)
             FROM @Plan WHERE OBJECT_ID('dbo.' + StepName, 'P') IS NULL);

        RAISERROR('No existen estos procedimientos: %s', 16, 1, @Faltantes);
        RETURN;
    END

    ------------------------------------------------------------------------
    -- VALIDACION DE GOAL: si Airbyte esta a medio cargar, no se toca nada.
    -- Airbyte inserta la carga nueva y despues borra la anterior. Una tabla
    -- vacia pasaria toda su dimension a 'I', y dos cargas a la vez repiten
    -- los codigos. La corrida siguiente del job lo vuelve a intentar.
    ------------------------------------------------------------------------
    IF @ValidateGoal = 1
    BEGIN
        DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

        DECLARE @Goal TABLE
        (
            TableName sysname NOT NULL PRIMARY KEY,
            GoalRows  int     NULL,       -- filas de Pretoria (todas, si la tabla no tiene empresa)
            Loads     int     NOT NULL,   -- cargas de Airbyte que hay a la vez en la tabla
            DimRows   int     NOT NULL    -- filas activas de su dimension
        );

        INSERT INTO @Goal (TableName, GoalRows, Loads, DimRows)
                  SELECT 'branches',                   SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimBranches WHERE IsActive = 'A') FROM DW_PRT.goal.branches
        UNION ALL SELECT 'brands',                     SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimBrands WHERE IsActive = 'A') FROM DW_PRT.goal.brands
        UNION ALL SELECT 'business_partners',          SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(DISTINCT CustomerCode) FROM dbo.DimCustomers WHERE IsActive = 'A') FROM DW_PRT.goal.business_partners
        UNION ALL SELECT 'business_partner_addresses', SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimCustomers WHERE IsActive = 'A') FROM DW_PRT.goal.business_partner_addresses
        UNION ALL SELECT 'business_types',             COUNT(*),                                COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimBusinessType WHERE IsActive = 'A') FROM DW_PRT.goal.business_types
        UNION ALL SELECT 'customer_channels',          COUNT(*),                                COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimChannels WHERE IsActive = 'A') FROM DW_PRT.goal.customer_channels
        UNION ALL SELECT 'employees',                  SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimSupervisors WHERE IsActive = 'A') FROM DW_PRT.goal.employees
        UNION ALL SELECT 'portfolios',                 SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimPortfolios WHERE IsActive = 'A') FROM DW_PRT.goal.portfolios
        UNION ALL SELECT 'product_clasifications',     SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimClassifications WHERE IsActive = 'A') FROM DW_PRT.goal.product_clasifications
        UNION ALL SELECT 'products',                   SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimProducts WHERE IsActive = 'A') FROM DW_PRT.goal.products
        UNION ALL SELECT 'promotions',                 SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimPromotions WHERE IsActive = 'A') FROM DW_PRT.goal.promotions
        UNION ALL SELECT 'sales_schedules',            SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimVisitDay WHERE IsActive = 'A') FROM DW_PRT.goal.sales_schedules
        UNION ALL SELECT 'sales_team_groups',          SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimTeams WHERE IsActive = 'A') FROM DW_PRT.goal.sales_team_groups
        UNION ALL SELECT 'sales_teams',                COUNT(*),                                COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimTeamGroups WHERE IsActive = 'A') FROM DW_PRT.goal.sales_teams
        UNION ALL SELECT 'sellers',                    SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimSellers WHERE IsActive = 'A') FROM DW_PRT.goal.sellers
        UNION ALL SELECT 'suppliers',                  SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimSuppliers WHERE IsActive = 'A') FROM DW_PRT.goal.suppliers
        UNION ALL SELECT 'ubigeos',                    COUNT(*),                                COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimUbigeos WHERE IsActive = 'A') FROM DW_PRT.goal.ubigeos
        UNION ALL SELECT 'unit_measures',              SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimUnits WHERE IsActive = 'A') FROM DW_PRT.goal.unit_measures
        UNION ALL SELECT 'warehouses',                 SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id), (SELECT COUNT(*) FROM dbo.DimWarehouses WHERE Active = 'A') FROM DW_PRT.goal.warehouses;

        DECLARE @GoalError nvarchar(2000) =
            (SELECT STRING_AGG(CONCAT(TableName, CASE WHEN ISNULL(GoalRows, 0) = 0 THEN ' (vacia)'
                                                      WHEN Loads > 1 THEN ' (Airbyte la esta cargando)'
                                                      ELSE CONCAT(' (', GoalRows, ' filas; su dimension tiene ', DimRows, ' activas)') END), ', ')
                        WITHIN GROUP (ORDER BY TableName)
             FROM @Goal
             WHERE ISNULL(GoalRows, 0) = 0 OR Loads > 1 OR GoalRows < DimRows / 2.0);

        IF @GoalError IS NOT NULL
        BEGIN
            INSERT INTO dbo.DimXProcessETL
                (RunId, Orchestrator, StepNumber, StepName, StartedAt, FinishedAt,
                 [Status], ErrorMessage, HostName, LoginName)
            VALUES
                (@RunId, @Orchestrator, 0, N'Validacion de Goal', SYSDATETIME(), SYSDATETIME(),
                 'ERROR', @GoalError, HOST_NAME(), SUSER_SNAME());

            RAISERROR('Goal esta vacio o a medio cargar: %s. No se cambio ninguna dimension.',
                      16, 1, @GoalError) WITH LOG;
            RETURN;
        END
    END

    ------------------------------------------------------------------------
    -- EJECUCION
    ------------------------------------------------------------------------
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT StepNumber, StepName, NeedsPeriod FROM @Plan ORDER BY StepNumber;

    OPEN cur;
    FETCH NEXT FROM cur INTO @StepNumber, @StepName, @NeedsPeriod;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @T0 = SYSDATETIME();

        INSERT INTO dbo.DimXProcessETL
            (RunId, Orchestrator, StepNumber, StepName, [Period],
             StartedAt, [Status], HostName, LoginName)
        VALUES
            (@RunId, @Orchestrator, @StepNumber, @StepName,
             CASE WHEN @NeedsPeriod = 1 THEN @Period END,
             @T0, 'RUNNING', HOST_NAME(), SUSER_SNAME());

        SET @IdLog = SCOPE_IDENTITY();

        BEGIN TRY

            SET @Sql = N'EXEC dbo.' + QUOTENAME(@StepName)
                     + CASE WHEN @NeedsPeriod = 1 THEN N' @Period = @p' ELSE N'' END;

            EXEC sp_executesql @Sql, N'@p char(6)', @p = @Period;

            UPDATE dbo.DimXProcessETL
               SET FinishedAt = SYSDATETIME(), [Status] = 'OK'
             WHERE IdLog = @IdLog;

            RAISERROR('  [%d/%d] %s  ... OK', 0, 1, @StepNumber, @Total, @StepName) WITH NOWAIT;

        END TRY
        BEGIN CATCH

            -- Si el hijo dejo una transaccion abierta o condenada, la cerramos
            -- aqui para poder seguir o para no dejar locks tomados.
            IF XACT_STATE() <> 0
                ROLLBACK TRANSACTION;

            UPDATE dbo.DimXProcessETL
               SET FinishedAt   = SYSDATETIME(),
                   [Status]     = 'ERROR',
                   ErrorNumber  = ERROR_NUMBER(),
                   ErrorMessage = ERROR_MESSAGE()
             WHERE IdLog = @IdLog;

            SET @Fallos += 1;

            DECLARE @Msg nvarchar(2000) = ERROR_MESSAGE();
            RAISERROR('  [%d/%d] %s  ... ERROR: %s', 0, 1,
                      @StepNumber, @Total, @StepName, @Msg) WITH NOWAIT;

            IF @ContinueOnError = 0
            BEGIN
                CLOSE cur; DEALLOCATE cur;

                -- Marca como SKIPPED lo que no se llego a ejecutar
                INSERT INTO dbo.DimXProcessETL
                    (RunId, Orchestrator, StepNumber, StepName, [Period],
                     StartedAt, FinishedAt, [Status], HostName, LoginName)
                SELECT @RunId, @Orchestrator, StepNumber, StepName,
                       CASE WHEN NeedsPeriod = 1 THEN @Period END,
                       SYSDATETIME(), SYSDATETIME(), 'SKIPPED',
                       HOST_NAME(), SUSER_SNAME()
                FROM @Plan WHERE StepNumber > @StepNumber;

              DECLARE @RunIdTxt varchar(36) = CONVERT(varchar(36), @RunId);
            RAISERROR('Carga abortada en el paso %d (%s). RunId: %s',
                      16, 1, @StepNumber, @StepName,
                      @RunIdTxt) WITH LOG;
                RETURN;
            END

        END CATCH

        FETCH NEXT FROM cur INTO @StepNumber, @StepName, @NeedsPeriod;
    END

    CLOSE cur;
    DEALLOCATE cur;

    ------------------------------------------------------------------------
    -- RESUMEN
    ------------------------------------------------------------------------
    SELECT RunId        = @RunId,
           Periodo      = @Period,
           Pasos        = COUNT(*),
           Ok           = SUM(CASE WHEN [Status] = 'OK'    THEN 1 ELSE 0 END),
           Errores      = SUM(CASE WHEN [Status] = 'ERROR' THEN 1 ELSE 0 END),
           TotalSeg     = SUM(DurationMs) / 1000.0
    FROM dbo.DimXProcessETL
    WHERE RunId = @RunId;

    DELETE FROM dbo.DimXProcessETL WHERE [StartedAt] <  DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 1, 0)

    IF @Fallos > 0
        RAISERROR('La carga termino con %d paso(s) en error. Revisa dbo.DimXProcessETL.',
                  16, 1, @Fallos);
END
GO

