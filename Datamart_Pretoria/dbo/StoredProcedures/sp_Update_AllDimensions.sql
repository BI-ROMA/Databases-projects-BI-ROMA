/* ============================================================================
   dbo.sp_Update_AllDimensions
   ----------------------------------------------------------------------------
   Orquestador de la carga diaria de dimensiones (origen: DW_PRT.goal).

   USO:
       EXEC dbo.sp_Update_AllDimensions;                     -- periodo actual
       EXEC dbo.sp_Update_AllDimensions @Period = '202609';  -- periodo explicito
       EXEC dbo.sp_Update_AllDimensions @ContinueOnError = 1;-- no aborta al fallar
       EXEC dbo.sp_Update_AllDimensions @Debug = 1;          -- solo lista el plan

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

   ============================================================================ */

CREATE   PROCEDURE [dbo].[sp_Update_AllDimensions]
    @Period          char(6) = NULL,   -- NULL = periodo actual (yyyyMM)
    @ContinueOnError bit     = 0,
    @Debug           bit     = 0       -- 1 = muestra el plan y no ejecuta nada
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
        (15, 'sp_Update_DimTeams',            0),  -- requiere DimTeamGroups + DimBranches + DimTerritories + DimSupervisors (GENERAL)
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

