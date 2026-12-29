/*==================================================================================================
  dbo.sp_Update_DimBusinessType
  Origen : DW_PRT.goal.business_types (arbol de 2 niveles por parent_id), status = 'A', solo los que
           tiene algun cliente activo de company_id = 19 (la tabla de Goal no tiene company_id).
  Niveles: nivel 1 = BusinessType, nivel 2 = SubBusinessType. Un cliente asignado directo al nivel 1
           queda con 'SIN SUBTIPO'.
  Llave  : BusinessTypeCode + SubBusinessTypeCode. Goal tiene el arbol repetido con los mismos
           codigos; si un par se repite, manda el id mas alto.
  Fila 0 : 'SIN TIPO DE NEGOCIO'
  Manual : SubBusinessTypeName2 (este SP no lo toca; la agrupacion se copio una vez de Roma)
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimBusinessType]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        -- Un tercer nivel detiene la carga con error, en vez de cargar una jerarquia incompleta
        IF EXISTS (
            SELECT 1
            FROM DW_PRT.goal.business_types n
            INNER JOIN DW_PRT.goal.business_types p ON p.id = n.parent_id
            INNER JOIN DW_PRT.goal.business_types g ON g.id = p.parent_id
            WHERE n.status = 'A'
              AND EXISTS (SELECT 1 FROM DW_PRT.goal.business_partners b
                          WHERE b.business_type_id = n.id AND b.company_id = @CompanyId AND b.status = 'A')
        )
            THROW 50003, 'goal.business_types tiene clientes con mas de 2 niveles de tipo de negocio.', 1;

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         n = tipo asignado al cliente; p = su padre.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalBusinessType;
        CREATE TABLE #GoalBusinessType (
            BusinessTypeCode    varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL,
            BusinessTypeName    varchar(100) COLLATE DATABASE_DEFAULT NULL,
            SubBusinessTypeCode varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL,
            SubBusinessTypeName varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate          datetime     NULL,
            UpdateDate          datetime     NULL,
            IsActive            char(1)      COLLATE DATABASE_DEFAULT NOT NULL,
            PRIMARY KEY (BusinessTypeCode, SubBusinessTypeCode)
        );

        INSERT INTO #GoalBusinessType (
            BusinessTypeCode, BusinessTypeName, SubBusinessTypeCode, SubBusinessTypeName, CreateDate,
            UpdateDate, IsActive)
        SELECT
            x.BusinessTypeCode, x.BusinessTypeName, x.SubBusinessTypeCode, x.SubBusinessTypeName,
            x.CreateDate, x.UpdateDate, 'A'
        FROM (
            SELECT
                v.TypeCode                                                      AS BusinessTypeCode,
                LEFT(TRIM(ISNULL(p.name, n.name)), 100)                         AS BusinessTypeName,
                v.SubCode                                                       AS SubBusinessTypeCode,
                CASE WHEN p.id IS NULL THEN 'SIN SUBTIPO'
                     ELSE LEFT(TRIM(n.name), 100) END                           AS SubBusinessTypeName,
                n.created_at                                                    AS CreateDate,
                n.updated_at                                                    AS UpdateDate,
                ROW_NUMBER() OVER (PARTITION BY v.TypeCode, v.SubCode
                                   ORDER BY n.id DESC)                          AS Pick
            FROM DW_PRT.goal.business_types n
            LEFT JOIN DW_PRT.goal.business_types p ON p.id = n.parent_id
            CROSS APPLY (VALUES (
                TRIM(ISNULL(p.code, n.code)),
                CASE WHEN p.id IS NULL THEN '-' ELSE TRIM(n.code) END
            )) v (TypeCode, SubCode)
            WHERE n.status = 'A'
              AND NULLIF(TRIM(n.code), '') IS NOT NULL
              AND EXISTS (SELECT 1 FROM DW_PRT.goal.business_partners b
                          WHERE b.business_type_id = n.id AND b.company_id = @CompanyId AND b.status = 'A')
        ) x
        WHERE x.Pick = 1;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimBusinessType WHERE IdBusinessType = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimBusinessType ON;
            INSERT INTO dbo.DimBusinessType (
                IdBusinessType, BusinessTypeCode, BusinessTypeName, SubBusinessTypeCode,
                SubBusinessTypeName, SubBusinessTypeName2, IsActive)
            VALUES (
                0, '-', 'SIN TIPO DE NEGOCIO', '-', 'SIN SUBTIPO', 'SIN SUBTIPO', 'A');
            SET IDENTITY_INSERT dbo.DimBusinessType OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los tipos nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimBusinessType (
            BusinessTypeCode, BusinessTypeName, SubBusinessTypeCode, SubBusinessTypeName, CreateDate,
            UpdateDate, IsActive)
        SELECT
            s.BusinessTypeCode, s.BusinessTypeName, s.SubBusinessTypeCode, s.SubBusinessTypeName,
            s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalBusinessType s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimBusinessType d
            WHERE d.BusinessTypeCode = s.BusinessTypeCode AND d.SubBusinessTypeCode = s.SubBusinessTypeCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.BusinessTypeName    = s.BusinessTypeName,
                d.SubBusinessTypeName = s.SubBusinessTypeName,
                d.CreateDate          = s.CreateDate,
                d.UpdateDate          = s.UpdateDate,
                d.IsActive            = s.IsActive
        FROM dbo.DimBusinessType d
        INNER JOIN #GoalBusinessType s ON s.BusinessTypeCode = d.BusinessTypeCode AND s.SubBusinessTypeCode = d.SubBusinessTypeCode
        WHERE NOT EXISTS (
            SELECT d.BusinessTypeName, d.SubBusinessTypeName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.BusinessTypeName, s.SubBusinessTypeName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimBusinessType d
        WHERE d.IdBusinessType <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalBusinessType s WHERE s.BusinessTypeCode = d.BusinessTypeCode AND s.SubBusinessTypeCode = d.SubBusinessTypeCode);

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
