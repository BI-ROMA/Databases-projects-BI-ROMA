/*==================================================================================================
  dbo.sp_Update_DimUbigeos
  Origen : DW_PRT.goal.ubigeos, status = 'A' (la tabla es comun a todas las empresas de Goal)
  Fila 0 : 'SIN UBIGEO'
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimUbigeos]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalUbigeos;
        CREATE TABLE #GoalUbigeos (
            UbigeoCode      char(6)      COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            UbigeoName      varchar(250) COLLATE DATABASE_DEFAULT NOT NULL,
            DepartamentCode char(2)      COLLATE DATABASE_DEFAULT NOT NULL,
            DepartamentName varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            ProvinceCode    char(2)      COLLATE DATABASE_DEFAULT NOT NULL,
            ProvinceName    varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            DistrictCode    char(2)      COLLATE DATABASE_DEFAULT NOT NULL,
            DistrictName    varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            CreateDate      datetime     NULL,
            UpdateDate      datetime     NULL,
            IsActive        char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalUbigeos (
            UbigeoCode, UbigeoName, DepartamentCode, DepartamentName, ProvinceCode, ProvinceName,
            DistrictCode, DistrictName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(u.code),
            ISNULL(LEFT(TRIM(u.name), 250), ''),
            ISNULL(TRIM(u.departament_code), '00'),
            ISNULL(LEFT(TRIM(u.departament_name), 100), ''),
            ISNULL(TRIM(u.province_code), '00'),
            ISNULL(LEFT(TRIM(u.province_name), 100), ''),
            ISNULL(TRIM(u.district_code), '00'),
            ISNULL(LEFT(TRIM(u.district_name), 100), ''),
            u.created_at,
            u.updated_at,
            'A'
        FROM DW_PRT.goal.ubigeos u
        WHERE u.status = 'A'
          AND NULLIF(TRIM(u.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimUbigeos WHERE IdUbigeo = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimUbigeos ON;
            INSERT INTO dbo.DimUbigeos (
                IdUbigeo, UbigeoCode, UbigeoName, DepartamentCode, DepartamentName, ProvinceCode,
                ProvinceName, DistrictCode, DistrictName, IsActive)
            VALUES (
                0, '000000', 'SIN UBIGEO', '00', 'SIN DEPARTAMENTO', '00', 'SIN PROVINCIA', '00',
                'SIN DISTRITO', 'A');
            SET IDENTITY_INSERT dbo.DimUbigeos OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las filas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimUbigeos (
            UbigeoCode, UbigeoName, DepartamentCode, DepartamentName, ProvinceCode, ProvinceName,
            DistrictCode, DistrictName, CreateDate, UpdateDate, IsActive)
        SELECT
            s.UbigeoCode, s.UbigeoName, s.DepartamentCode, s.DepartamentName, s.ProvinceCode,
            s.ProvinceName, s.DistrictCode, s.DistrictName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalUbigeos s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimUbigeos d
            WHERE d.UbigeoCode = s.UbigeoCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.UbigeoName      = s.UbigeoName,
                d.DepartamentCode = s.DepartamentCode,
                d.DepartamentName = s.DepartamentName,
                d.ProvinceCode    = s.ProvinceCode,
                d.ProvinceName    = s.ProvinceName,
                d.DistrictCode    = s.DistrictCode,
                d.DistrictName    = s.DistrictName,
                d.CreateDate      = s.CreateDate,
                d.UpdateDate      = s.UpdateDate,
                d.IsActive        = s.IsActive
        FROM dbo.DimUbigeos d
        INNER JOIN #GoalUbigeos s ON s.UbigeoCode = d.UbigeoCode
        WHERE NOT EXISTS (
            SELECT d.UbigeoName, d.DepartamentCode, d.DepartamentName, d.ProvinceCode, d.ProvinceName,
                   d.DistrictCode, d.DistrictName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.UbigeoName, s.DepartamentCode, s.DepartamentName, s.ProvinceCode, s.ProvinceName,
                   s.DistrictCode, s.DistrictName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimUbigeos d
        WHERE d.IdUbigeo <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalUbigeos s WHERE s.UbigeoCode = d.UbigeoCode);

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
