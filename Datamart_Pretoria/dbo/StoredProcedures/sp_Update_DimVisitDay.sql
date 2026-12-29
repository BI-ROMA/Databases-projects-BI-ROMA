/*==================================================================================================
  dbo.sp_Update_DimVisitDay
  Origen : DW_PRT.goal.sales_schedules, solo company_id = 19 y status = 'A'
  Fila 0 : 'SIN DIA DE VISITA', corto '-'
  Codigo : cada digito es un dia, sin contar los ceros de relleno de la izquierda (0000356 = dias 3,
           5 y 6): 1 lunes ... 6 sabado; 0 o 7 domingo (el 0 que va despues de un dia: 1234560).
  Nombre : se arma desde el codigo, en mayuscula y sin tildes, igual para todas las filas:
           'MARTES Y JUEVES', 'MIERCOLES, VIERNES Y SABADO', 'LUNES A SABADO', 'LUNES A DOMINGO';
           sin dias, 'NINGUNO'. El texto de Goal no es parejo y no se usa, salvo que el codigo traiga
           otro caracter: entonces va el nombre de Goal en mayuscula, el corto en NULL y el SP avisa.
  Corto  : VisitDayNameShort = las iniciales de los dias unidas con '-' (L M X J V S D; miercoles
           es X): 'M-J', 'X-V-S', 'L-M-X-J-V-S'; sin dias, '-'.
           Nombre y corto se calculan siempre (no se corrigen a mano).
  Frec.  : VisitDayFrequency = cantidad de dias (0000356 -> 3; 1234560 -> 7)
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
            VisitDayNameShort varchar(20)  COLLATE DATABASE_DEFAULT NULL,
            VisitDayFrequency smallint     NULL,
            CreateDate        datetime     NULL,
            UpdateDate        datetime     NULL,
            IsActive          char(1)      COLLATE DATABASE_DEFAULT NOT NULL,
            Days              varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL,   -- codigo sin el relleno
            GoalName          varchar(100) COLLATE DATABASE_DEFAULT NULL        -- solo si no se puede armar
        );

        INSERT INTO #GoalVisitDay (VisitDayCode, Days, GoalName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(v.code),
            SUBSTRING(TRIM(v.code), PATINDEX('%[^0]%', TRIM(v.code) + 'x'), 20),
            LEFT(UPPER(TRIM(v.name)), 100),
            v.created_at,
            v.updated_at,
            'A'
        FROM DW_PRT.goal.sales_schedules v
        WHERE v.company_id = @CompanyId
          AND v.status = 'A'
          AND NULLIF(TRIM(v.code), '') IS NOT NULL;

        -- Un renglon por dia del codigo, en su orden (DayName NULL si el caracter no es un dia)
        DROP TABLE IF EXISTS #Days;
        SELECT g.VisitDayCode, p.Pos, LEN(g.Days) AS LastPos, m.DayName, m.DayLetter
        INTO #Days
        FROM #GoalVisitDay g
        CROSS JOIN (VALUES (1), (2), (3), (4), (5), (6), (7), (8), (9), (10),
                           (11), (12), (13), (14), (15), (16), (17), (18), (19), (20)) p (Pos)
        LEFT JOIN (VALUES ('1', 'LUNES', 'L'), ('2', 'MARTES', 'M'), ('3', 'MIERCOLES', 'X'),
                          ('4', 'JUEVES', 'J'), ('5', 'VIERNES', 'V'), ('6', 'SABADO', 'S'),
                          ('7', 'DOMINGO', 'D'), ('0', 'DOMINGO', 'D')) m (Digit, DayName, DayLetter)
            ON m.Digit = SUBSTRING(g.Days, p.Pos, 1)
        WHERE p.Pos <= LEN(g.Days);

        -- Nombre, corto y frecuencia desde los dias. Los agregados no reciben NULL, para que el job no
        -- muestre el aviso 'Null value is eliminated by an aggregate'.
        UPDATE g
            SET g.VisitDayName      = CASE WHEN x.Unknown > 0                     THEN g.GoalName
                                           WHEN x.DayCount = 0                    THEN 'NINGUNO'
                                           WHEN g.Days = '123456'                 THEN 'LUNES A SABADO'
                                           WHEN g.Days IN ('1234560', '1234567')  THEN 'LUNES A DOMINGO'
                                           WHEN x.DayCount = 1                    THEN x.LastDay
                                           ELSE LEFT(x.AllDays, LEN(x.AllDays) - LEN(x.LastDay) - 2) + ' Y ' + x.LastDay END,
                g.VisitDayNameShort = CASE WHEN x.Unknown > 0  THEN NULL
                                           WHEN x.DayCount = 0 THEN '-'
                                           ELSE x.Letters END,
                g.VisitDayFrequency = x.DayCount
        FROM #GoalVisitDay g
        OUTER APPLY (
            SELECT COUNT(*) AS DayCount,
                   SUM(CASE WHEN d.DayName IS NULL THEN 1 ELSE 0 END) AS Unknown,
                   STRING_AGG(ISNULL(d.DayLetter, '?'), '-') WITHIN GROUP (ORDER BY d.Pos) AS Letters,
                   STRING_AGG(ISNULL(d.DayName, '?'), ', ') WITHIN GROUP (ORDER BY d.Pos) AS AllDays,
                   MAX(CASE WHEN d.Pos = d.LastPos THEN ISNULL(d.DayName, '?') ELSE '' END) AS LastDay
            FROM #Days d
            WHERE d.VisitDayCode = g.VisitDayCode
        ) x;

        DECLARE @Unknown int = (SELECT COUNT(*) FROM #GoalVisitDay WHERE VisitDayNameShort IS NULL);
        IF @Unknown > 0
            RAISERROR('sp_Update_DimVisitDay: %d codigos de Goal traen un caracter que no es un dia; van con el nombre de Goal.', 10, 1, @Unknown) WITH NOWAIT;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimVisitDay WHERE IdVisitDay = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimVisitDay ON;
            INSERT INTO dbo.DimVisitDay (IdVisitDay, VisitDayCode, VisitDayName, VisitDayNameShort, VisitDayFrequency, IsActive)
            VALUES (0, '-', 'SIN DIA DE VISITA', '-', 0, 'A');
            SET IDENTITY_INSERT dbo.DimVisitDay OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las filas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimVisitDay (VisitDayCode, VisitDayName, VisitDayNameShort, VisitDayFrequency, CreateDate, UpdateDate, IsActive)
        SELECT s.VisitDayCode, s.VisitDayName, s.VisitDayNameShort, s.VisitDayFrequency, s.CreateDate, s.UpdateDate, s.IsActive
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
                d.VisitDayNameShort = s.VisitDayNameShort,
                d.VisitDayFrequency = s.VisitDayFrequency,
                d.CreateDate        = s.CreateDate,
                d.UpdateDate        = s.UpdateDate,
                d.IsActive          = s.IsActive
        FROM dbo.DimVisitDay d
        INNER JOIN #GoalVisitDay s ON s.VisitDayCode = d.VisitDayCode
        WHERE NOT EXISTS (
            SELECT d.VisitDayName, d.VisitDayNameShort, d.VisitDayFrequency, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.VisitDayName, s.VisitDayNameShort, s.VisitDayFrequency, s.CreateDate, s.UpdateDate, s.IsActive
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
