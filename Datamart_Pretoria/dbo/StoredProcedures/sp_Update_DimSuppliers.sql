/*==================================================================================================
  dbo.sp_Update_DimSuppliers
  Origen : DW_PRT.goal.suppliers, solo company_id = 19 y status = 'A', con al menos un producto igual
  Fila 0 : 'SIN PROVEEDOR'
  Manual : SupplierLogin, Segment (este SP no los toca)
  Corto  : SupplierNameShort = una o dos palabras, sin genericas (ZUR DISTRIBUIDORA S.A.C. -> ZUR).
           Solo se llena si esta en NULL, asi que respeta lo corregido a mano. Para recalcularlo,
           ponerlo en NULL.
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimSuppliers]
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
        --         Solo entran activos; los que dejan de venir pasan a 'I' en el PASO 6.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalSuppliers;
        CREATE TABLE #GoalSuppliers (
            SupplierCode      varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            SupplierName      varchar(200) COLLATE DATABASE_DEFAULT NULL,
            SupplierNameShort varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate        datetime     NULL,
            UpdateDate        datetime     NULL,
            IsActive          char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalSuppliers (SupplierCode, SupplierName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(s.code),
            LEFT(TRIM(s.name), 200),
            s.created_at,
            s.updated_at,
            'A'
        FROM DW_PRT.goal.suppliers s
        WHERE s.company_id = @CompanyId
          AND s.status = 'A'
          AND NULLIF(TRIM(s.code), '') IS NOT NULL
          AND EXISTS (SELECT 1 FROM DW_PRT.goal.products p
                      WHERE p.supplier_id = s.id AND p.company_id = @CompanyId AND p.status = 'A');

        ----------------------------------------------------------------------------------------
        -- PASO 2: nombre corto, maximo dos palabras en mayusculas.
        --         Primera: la primera palabra que no es generica (Kind = 'G').
        --         Segunda: la que le sigue, solo si es palabra propia (Kind = 'N').
        --         Kind = 'X' puede abrir el nombre (LA CALERA), pero no cerrarlo (NESTLE PERU).
        --         Para ajustar la regla basta con agregar palabras a estas listas.
        ----------------------------------------------------------------------------------------
        WITH Words AS (
            SELECT
                g.SupplierCode,
                w.Word,
                ROW_NUMBER() OVER (PARTITION BY g.SupplierCode ORDER BY x.ordinal) AS Position,
                CASE WHEN REPLACE(w.Word, '.', '') COLLATE Latin1_General_CI_AI IN (
                              -- forma legal
                              'SA', 'SAC', 'SAA', 'SRL', 'SCRL', 'EIRL', 'LTDA', 'INC', 'CIA', 'COMPANIA', 'EMPRESA',
                              'SOCIEDAD', 'ANONIMA', 'CERRADA', 'ABIERTA', 'INDIVIDUAL', 'RESPONSABILIDAD', 'LIMITADA',
                              'CORPORACION', 'CORP', 'COMPANY', 'GRUPO', 'HOLDING',
                              -- giro
                              'DISTRIBUIDOR', 'DISTRIBUIDORA', 'DISTRIBUIDORES', 'DISTRIBUIDORAS', 'DISTRIBUCION', 'DISTRIBUCIONES',
                              'COMERCIAL', 'COMERCIALES', 'COMERCIALIZADORA', 'COMERCIO', 'REPRESENTACIONES', 'INVERSIONES',
                              'IMPORTADORA', 'IMPORTACIONES', 'EXPORTADORA', 'EXPORTACIONES', 'INTERNACIONAL',
                              'INDUSTRIA', 'INDUSTRIAS', 'INDUSTRIAL', 'INDUSTRIALES', 'FABRICA', 'PRODUCTOS',
                              'AGROINDUSTRIA', 'AGROINDUSTRIAS', 'AGROINDUSTRIAL', 'PANIFICADORA', 'BODEGA', 'BODEGAS',
                              'NEGOCIOS', 'NEGOCIACIONES', 'SERVICIOS', 'LOGISTICA', 'TRANSPORTES',
                              -- enlaces
                              'DE', 'DEL', 'Y', 'E', '&', 'EN', 'PARA') THEN 'G'
                     WHEN REPLACE(w.Word, '.', '') COLLATE Latin1_General_CI_AI IN (
                              'LA', 'EL', 'LOS', 'LAS', 'PERU', 'PERUANA', 'PERUANO')
                          OR LEN(REPLACE(w.Word, '.', '')) = 1 THEN 'X'
                     ELSE 'N' END AS Kind
            FROM #GoalSuppliers g
            CROSS APPLY STRING_SPLIT(REPLACE(g.SupplierName, ',', ' '), ' ', 1) x
            CROSS APPLY (VALUES (UPPER(TRIM(' -()"' FROM x.value)))) w (Word)
            WHERE w.Word <> ''
        ),
        Firsts AS (   -- si todas son genericas, queda la primera
            SELECT SupplierCode, Word, Position,
                   ROW_NUMBER() OVER (PARTITION BY SupplierCode
                                      ORDER BY CASE WHEN Kind = 'G' THEN 1 ELSE 0 END, Position) AS Pick
            FROM Words
        )
        UPDATE g
            SET g.SupplierNameShort = LEFT(CONCAT(a.Word, ' ' + b.Word), 100)
        FROM #GoalSuppliers g
        INNER JOIN Firsts a ON a.SupplierCode = g.SupplierCode AND a.Pick = 1
        LEFT JOIN Words b ON b.SupplierCode = a.SupplierCode AND b.Position = a.Position + 1 AND b.Kind = 'N';

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 3: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimSuppliers WHERE IdSupplier = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimSuppliers ON;
            INSERT INTO dbo.DimSuppliers (IdSupplier, SupplierCode, SupplierName, SupplierNameShort, IsActive)
            VALUES (0, '-', 'SIN PROVEEDOR', 'SIN PROVEEDOR', 'A');
            SET IDENTITY_INSERT dbo.DimSuppliers OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 4: insertar proveedores nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimSuppliers (SupplierCode, SupplierName, SupplierNameShort, CreateDate, UpdateDate, IsActive)
        SELECT s.SupplierCode, s.SupplierName, s.SupplierNameShort, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalSuppliers s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimSuppliers d
            WHERE d.SupplierCode = s.SupplierCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.SupplierName      = s.SupplierName,
                d.SupplierNameShort = ISNULL(d.SupplierNameShort, s.SupplierNameShort),
                d.CreateDate        = s.CreateDate,
                d.UpdateDate        = s.UpdateDate,
                d.IsActive          = s.IsActive
        FROM dbo.DimSuppliers d
        INNER JOIN #GoalSuppliers s ON s.SupplierCode = d.SupplierCode
        WHERE NOT EXISTS (
            SELECT d.SupplierName, d.SupplierNameShort, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.SupplierName, ISNULL(d.SupplierNameShort, s.SupplierNameShort), s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 6: 'I' para los que ya no vienen activos de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimSuppliers d
        WHERE d.IdSupplier <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalSuppliers s WHERE s.SupplierCode = d.SupplierCode);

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
