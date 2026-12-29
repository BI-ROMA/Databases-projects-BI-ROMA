/*==================================================================================================
  dbo.sp_Update_DimSellers
  Origen  : DW_PRT.goal.sellers, solo company_id = 19 y status = 'A'
  Requiere: DimIDTypes (tabla fija)
  Codigo  : SellerCode = sellers.id. Goal no tiene codigo de vendedor y el login puede cambiar.
  Fila 0  : 'VENDEDOR NO DEFINIDO' = dato que no cruza
  Fila -1 : SellerCode = -1 'SIN VENDEDOR' = cartera vacante (sin vendedor en Goal o con el generico
            "-Ningun empleado del departamento de ventas-"). Fija: nunca pasa a 'I'.
  Cartera : no va aqui. Un vendedor puede tener varias: la cartera dice quien es su vendedor
            (DimPortfolios.IdSeller).
  Corto   : SellerNameShort = nombre y primer apellido (first_name + last_name) de su ficha de
            empleado en DW_PRT.goal.employees (company 19, status 'A'), cruzada por el login
            (employees.username = sellers.username). Sin ficha: las dos primeras palabras del nombre.
            Sale siempre de Goal: un cambio a mano se pierde en la siguiente corrida.
  DNI     : IDNumber = los 8 digitos finales del login, cuando los trae (A_12345678).
            Se llena solo si esta en NULL, asi que respeta lo corregido a mano.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimSellers]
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
        DROP TABLE IF EXISTS #GoalSellers;
        CREATE TABLE #GoalSellers (
            SellerCode      int          NOT NULL PRIMARY KEY,
            SellerName      varchar(120) COLLATE DATABASE_DEFAULT NULL,
            SellerNameShort varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            SellerLogin     varchar(100) COLLATE DATABASE_DEFAULT NULL,
            Email           varchar(150) COLLATE DATABASE_DEFAULT NULL,
            IdIDType        smallint     NOT NULL,
            IDNumber        varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            CreateDate      datetime     NULL,
            UpdateDate      datetime     NULL,
            IsActive        char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalSellers (
            SellerCode, SellerName, SellerNameShort, SellerLogin, Email, IdIDType, IDNumber, CreateDate,
            UpdateDate, IsActive)
        SELECT
            CONVERT(int, s.id),
            LEFT(n.Name, 120),
            LEFT(COALESCE(
                NULLIF(UPPER(CONCAT_WS(' ', NULLIF(TRIM(e.first_name), ''), NULLIF(TRIM(e.last_name), ''))), ''),
                NULLIF(TRIM(LEFT(n.Name, CHARINDEX(' ', n.Name + '  ', CHARINDEX(' ', n.Name + ' ') + 1) - 1)), '')), 50),
            NULLIF(LEFT(n.Login, 100), ''),
            NULLIF(LEFT(TRIM(s.email), 150), ''),
            CASE WHEN n.Login LIKE '%[_][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]' THEN 1 ELSE 0 END,   -- 1 = DNI
            CASE WHEN n.Login LIKE '%[_][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]' THEN RIGHT(n.Login, 8) END,
            s.created_at,
            s.updated_at,
            'A'
        FROM DW_PRT.goal.sellers s
        CROSS APPLY (VALUES (TRIM(s.name), TRIM(s.username))) n (Name, Login)
        OUTER APPLY (   -- ficha de empleado del vendedor, para el nombre corto
            SELECT TOP 1 x.first_name, x.last_name
            FROM DW_PRT.goal.employees x
            WHERE x.company_id = @CompanyId
              AND x.status = 'A'
              AND TRIM(x.username) = n.Login
            ORDER BY x.id
        ) e
        WHERE s.company_id = @CompanyId
          AND s.status = 'A'
          AND s.id IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = dato que no cruza; fila SellerCode -1 = cartera sin vendedor
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimSellers WHERE IdSeller = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimSellers ON;
            INSERT INTO dbo.DimSellers (
                IdSeller, SellerCode, SellerName, SellerNameShort, IdIDType, IsActive)
            VALUES (
                0, 0, 'VENDEDOR NO DEFINIDO', 'VENDEDOR NO DEFINIDO', 0, 'A');
            SET IDENTITY_INSERT dbo.DimSellers OFF;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.DimSellers WHERE SellerCode = -1)
            INSERT INTO dbo.DimSellers (
                SellerCode, SellerName, SellerNameShort, IdIDType, IsActive)
            VALUES (
                -1, 'SIN VENDEDOR', 'SIN VENDEDOR', 0, 'A');

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los vendedores nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimSellers (
            SellerCode, SellerName, SellerNameShort, SellerLogin, Email, IdIDType, IDNumber, CreateDate,
            UpdateDate, IsActive)
        SELECT
            s.SellerCode, s.SellerName, s.SellerNameShort, s.SellerLogin, s.Email, s.IdIDType,
            s.IDNumber, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalSellers s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimSellers d
            WHERE d.SellerCode = s.SellerCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.SellerName      = s.SellerName,
                d.SellerNameShort = s.SellerNameShort,
                d.SellerLogin     = s.SellerLogin,
                d.Email           = s.Email,
                d.IdIDType        = CASE WHEN d.IDNumber IS NULL THEN s.IdIDType ELSE d.IdIDType END,
                d.IDNumber        = ISNULL(d.IDNumber, s.IDNumber),
                d.CreateDate      = s.CreateDate,
                d.UpdateDate      = s.UpdateDate,
                d.IsActive        = s.IsActive
        FROM dbo.DimSellers d
        INNER JOIN #GoalSellers s ON s.SellerCode = d.SellerCode
        WHERE NOT EXISTS (
            SELECT d.SellerName, d.SellerNameShort, d.SellerLogin, d.Email, d.IdIDType, d.IDNumber,
                   d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.SellerName, s.SellerNameShort, s.SellerLogin, s.Email,
                   CASE WHEN d.IDNumber IS NULL THEN s.IdIDType ELSE d.IdIDType END,
                   ISNULL(d.IDNumber, s.IDNumber), s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimSellers d
        WHERE d.IdSeller <> 0
          AND d.SellerCode <> -1
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalSellers s WHERE s.SellerCode = d.SellerCode);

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
