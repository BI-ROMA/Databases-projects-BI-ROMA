/*==================================================================================================
  dbo.sp_Update_DimSupervisors
  Origen  : DW_PRT.goal.employees, solo company_id = 19 y status = 'A', con el cargo SUPERVISOR_VENTAS
            de DW_PRT.goal.employee_positions (se busca por codigo, no por id; company 19 y status 'A')
  Requiere: DimIDTypes (tabla fija) y DimSalesHeads (se llena a mano)
  Llave   : el DNI (IDNumber = employees.dni_number). Goal no tiene codigo de supervisor: el codigo es
            propio, SUP + 3 digitos, y el nuevo toma el siguiente (SUP007...). Si en Goal se corrige un
            DNI, hay que corregirlo tambien en IDNumber; si no, entra como supervisor nuevo y el viejo
            pasa a 'I'.
  Nombre  : apellido, segundo apellido y nombre de Goal, en mayusculas (BURGA TUESTA JORGE).
  Corto   : SupervisorNameShort = nombre y primer apellido (first_name + last_name: JORGE BURGA).
            Sale siempre de Goal: un cambio a mano se pierde en la siguiente corrida.
  Datos   : login (username), tipo y numero de documento, telefono y correo salen de Goal.
            identity_doc_type 1 = DNI, 2 = CE, 3 = RUC, igual que DimIDTypes; otro valor -> 0.
  Jefe    : IdSalesHead no viene de Goal. El nuevo entra con el valor por defecto de la tabla (JV001) y
            despues se cambia a mano; este SP no lo toca.
  Mesa    : no va aqui. El supervisor se asigna a mano en DimTeams.IdSupervisor. Al final el SP avisa
            (nivel 10, no falla) de las mesas activas con un supervisor inactivo, de los supervisores
            activos sin mesa y de los empleados con el cargo que no tienen DNI.
  Fila 0  : 'SIN SUPERVISOR' = dato que no cruza. GENERAL = mesa sin supervisor asignado. Las dos son
            fijas: nunca pasan a 'I'.
  Estado  : 'I' para el que ya no tiene el cargo o ya no esta activo en Goal (nunca se borra).
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimSupervisors]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId    bigint      = 19;                    -- empresa de Goal que carga este datamart
    DECLARE @PositionCode varchar(50) = 'SUPERVISOR_VENTAS';   -- cargo de Goal que marca al supervisor
    DECLARE @Msg          nvarchar(2000);

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un DNI repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalSupervisors;
        CREATE TABLE #GoalSupervisors (
            IDNumber            varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            EmployeeId          bigint       NOT NULL,
            SupervisorName      varchar(120) COLLATE DATABASE_DEFAULT NULL,
            SupervisorNameShort varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            SupervisorLogin     varchar(100) COLLATE DATABASE_DEFAULT NULL,
            IdIDType            smallint     NOT NULL,
            Phone               varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            Email               varchar(150) COLLATE DATABASE_DEFAULT NULL,
            CreateDate          datetime     NULL,
            UpdateDate          datetime     NULL,
            IsActive            char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalSupervisors (
            IDNumber, EmployeeId, SupervisorName, SupervisorNameShort, SupervisorLogin, IdIDType, Phone,
            Email, CreateDate, UpdateDate, IsActive)
        SELECT
            LEFT(n.DNI, 50),
            e.id,
            NULLIF(LEFT(UPPER(CONCAT_WS(' ', n.LastName, n.LastName2, n.FirstName)), 120), ''),
            NULLIF(LEFT(UPPER(CONCAT_WS(' ', n.FirstName, n.LastName)), 50), ''),
            NULLIF(LEFT(TRIM(e.username), 100), ''),
            CASE WHEN TRY_CONVERT(int, TRIM(e.identity_doc_type)) IN (1, 2, 3)
                 THEN TRY_CONVERT(int, TRIM(e.identity_doc_type)) ELSE 0 END,
            NULLIF(LEFT(TRIM(e.phone), 50), ''),
            NULLIF(LEFT(TRIM(e.email), 150), ''),
            e.created_at,
            e.updated_at,
            'A'
        FROM DW_PRT.goal.employees e
        INNER JOIN DW_PRT.goal.employee_positions p
            ON  p.id = e.employee_position_id
            AND p.company_id = @CompanyId
            AND p.status = 'A'
            AND TRIM(p.code) = @PositionCode
        CROSS APPLY (VALUES (
            NULLIF(TRIM(e.dni_number), ''),
            NULLIF(TRIM(e.first_name), ''),
            NULLIF(TRIM(e.last_name), ''),
            NULLIF(TRIM(e.last_name2), ''))) n (DNI, FirstName, LastName, LastName2)
        WHERE e.company_id = @CompanyId
          AND e.status = 'A'
          AND e.id IS NOT NULL
          AND n.DNI IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: filas fijas: 0 = dato que no cruza; GENERAL = mesa sin supervisor asignado.
        --         La fila 0 de DimSalesHeads va antes porque el supervisor la referencia (FK).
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

        IF NOT EXISTS (SELECT 1 FROM dbo.DimSupervisors WHERE SupervisorCode = 'GENERAL')
            INSERT INTO dbo.DimSupervisors (
                SupervisorCode, SupervisorName, SupervisorNameShort, IdIDType, IsActive)
            VALUES (
                'GENERAL', 'SUPERVISOR GENERAL', 'SUPERVISOR GENERAL', 0, 'A');

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los supervisores nuevos, con el siguiente codigo SUP###
        --         (IdSalesHead toma el valor por defecto de la tabla)
        ----------------------------------------------------------------------------------------
        DECLARE @LastCode int = ISNULL((
            SELECT MAX(CONVERT(int, SUBSTRING(SupervisorCode, 4, 3)))
            FROM dbo.DimSupervisors
            WHERE SupervisorCode LIKE 'SUP[0-9][0-9][0-9]'), 0);

        INSERT INTO dbo.DimSupervisors (
            SupervisorCode, SupervisorName, SupervisorNameShort, SupervisorLogin, IdIDType, IDNumber, Phone,
            Email, IsActive, CreateDate, UpdateDate)
        SELECT
            'SUP' + FORMAT(@LastCode + ROW_NUMBER() OVER (ORDER BY s.CreateDate, s.EmployeeId), '000'),
            s.SupervisorName, s.SupervisorNameShort, s.SupervisorLogin, s.IdIDType, s.IDNumber, s.Phone,
            s.Email, s.IsActive, s.CreateDate, s.UpdateDate
        FROM #GoalSupervisors s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimSupervisors d
            WHERE d.IDNumber = s.IDNumber
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.SupervisorName      = s.SupervisorName,
                d.SupervisorNameShort = s.SupervisorNameShort,
                d.SupervisorLogin     = s.SupervisorLogin,
                d.IdIDType            = s.IdIDType,
                d.Phone               = s.Phone,
                d.Email               = s.Email,
                d.CreateDate          = s.CreateDate,
                d.UpdateDate          = s.UpdateDate,
                d.IsActive            = s.IsActive
        FROM dbo.DimSupervisors d
        INNER JOIN #GoalSupervisors s ON s.IDNumber = d.IDNumber
        WHERE d.IdSupervisor <> 0
          AND d.SupervisorCode <> 'GENERAL'
          AND NOT EXISTS (
            SELECT d.SupervisorName, d.SupervisorNameShort, d.SupervisorLogin, d.IdIDType, d.Phone, d.Email,
                   d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.SupervisorName, s.SupervisorNameShort, s.SupervisorLogin,
                   s.IdIDType, s.Phone, s.Email, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para el que ya no tiene el cargo o ya no esta activo en Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimSupervisors d
        WHERE d.IdSupervisor <> 0
          AND d.SupervisorCode <> 'GENERAL'
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalSupervisors s WHERE s.IDNumber = d.IDNumber);

        COMMIT TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 6: avisos (nivel 10: se ven en la salida del job, pero no lo hacen fallar)
        ----------------------------------------------------------------------------------------
        SET @Msg = NULL;
        SELECT @Msg = LEFT(STRING_AGG(CONVERT(nvarchar(max), CONCAT(t.TeamCode, ' (', v.SupervisorCode, ')')), ', ')
                           WITHIN GROUP (ORDER BY t.TeamCode), 1800)
        FROM dbo.DimTeams t
        INNER JOIN dbo.DimSupervisors v ON v.IdSupervisor = t.IdSupervisor
        WHERE t.IsActive = 'A'
          AND v.IsActive = 'I';
        IF @Msg IS NOT NULL
            RAISERROR('Mesas activas con un supervisor inactivo (cambiar DimTeams.IdSupervisor): %s', 10, 1, @Msg) WITH NOWAIT;

        SET @Msg = NULL;
        SELECT @Msg = LEFT(STRING_AGG(CONVERT(nvarchar(max), CONCAT(v.SupervisorCode, ' ', v.SupervisorNameShort)), ', ')
                           WITHIN GROUP (ORDER BY v.SupervisorCode), 1800)
        FROM dbo.DimSupervisors v
        WHERE v.IdSupervisor <> 0
          AND v.SupervisorCode <> 'GENERAL'
          AND v.IsActive = 'A'
          AND NOT EXISTS (
            SELECT 1 FROM dbo.DimTeams t
            WHERE t.IdSupervisor = v.IdSupervisor
              AND t.IsActive = 'A'
        );
        IF @Msg IS NOT NULL
            RAISERROR('Supervisores activos sin mesa (asignar en DimTeams.IdSupervisor): %s', 10, 1, @Msg) WITH NOWAIT;

        SET @Msg = NULL;
        SELECT @Msg = LEFT(STRING_AGG(CONVERT(nvarchar(max), CONCAT(e.id, ' ', TRIM(e.full_name))), ', ')
                           WITHIN GROUP (ORDER BY e.id), 1800)
        FROM DW_PRT.goal.employees e
        INNER JOIN DW_PRT.goal.employee_positions p
            ON  p.id = e.employee_position_id
            AND p.company_id = @CompanyId
            AND p.status = 'A'
            AND TRIM(p.code) = @PositionCode
        WHERE e.company_id = @CompanyId
          AND e.status = 'A'
          AND NULLIF(TRIM(e.dni_number), '') IS NULL;
        IF @Msg IS NOT NULL
            RAISERROR('Empleados con el cargo %s sin DNI en Goal (no se cargan): %s', 10, 1, @PositionCode, @Msg) WITH NOWAIT;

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
