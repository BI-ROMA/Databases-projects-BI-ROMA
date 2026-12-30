/*==================================================================================================
  dbo.sp_Update_DimProducts
  Origen  : DW_PRT.goal.products, solo company_id = 19 y status = 'A'
  Requiere: DimSuppliers, DimClassifications, DimBrands y DimUnits ya cargadas (sin dato o inactivo -> Id 0)
  Empaque : IdUnitMax y Pieces = medida y factor de VENTA (sell_product_measure / sell_product_factor).
            La medida se cruza por codigo con DimUnits; vacia o sin cruce -> 0 'SIN UNIDAD'.
            Factor 0, vacio o fuera de rango (INT) en Goal -> NULL.
            IdUnitMin = PZA (pieza), fija para todos los productos.
  IsActive: 'A' si viene con status = 'A'; 'I' cuando deja de venir activo.
  Promotion: 'Y' = bonificacion o promocion. Regla provisional: por palabras en el nombre, por el
            4to caracter del codigo o por la clase/familia. Solo se llena si esta en NULL, asi que
            respeta lo corregido a mano. Para recalcular un producto, ponerla en NULL.
  Contenido: ProductContent sale del nombre (Goal no lo tiene): la primera medida, numero + GR, ML, KG,
            LT, MT u OZ, con o sin espacio ('400 ML', '1.3 KG'; en un pack, la del producto principal).
            Si no hay medida, el primer conteo 'x N palabra' ('3 UND', '4 ROLLOS'). Si no hay ninguno, NULL
            (el cubo muestra 'SIN CONTENIDO'). Solo se llena si esta en NULL, como Promotion: respeta lo
            corregido a mano, y un producto sin contenido se vuelve a calcular en cada corrida.
  Codigo X: ProductCodeX es el codigo del proveedor: supplier_catalog_code y, si viene vacio, external_code.
            Los dos vacios -> NULL.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
  Sin origen en Goal (quedan NULL): RetailPrice, WholeMarginPercent, RetailMarginPercent.
  Fila 0  : 'SIN PRODUCTO' (la identidad empieza en 1; la fila 0 se crea con IDENTITY_INSERT para que
            los hechos de ventas tengan donde poner un producto que no cruza)
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimProducts]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Unidad minima: la pieza (0 'SIN UNIDAD' si DimUnits no tiene PZA)
    DECLARE @IdUnitPza smallint = ISNULL((SELECT IdUnit FROM dbo.DimUnits WHERE UnitCode = 'PZA'), 0);

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con los tipos y la collation del destino.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalProducts;
        CREATE TABLE #GoalProducts (
            ProductCode      varchar(20)    COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            ProductName      varchar(250)   COLLATE DATABASE_DEFAULT NULL,
            ProductContent   varchar(30)    COLLATE DATABASE_DEFAULT NULL,
            IdClassification smallint       NOT NULL,
            IdSupplier       smallint       NOT NULL,
            IdBrand          smallint       NOT NULL,
            CreateDate       datetime       NULL,
            UpdateDate       datetime       NULL,
            Promotion        char(1)        COLLATE DATABASE_DEFAULT NOT NULL,
            IdUnitMax        smallint       NOT NULL,
            Pieces           int            NULL,
            IdUnitMin        smallint       NOT NULL,
            AvgCost          decimal(18, 4) NULL,
            WholePrice       decimal(18, 4) NULL,
            Weight           decimal(18, 6) NOT NULL,
            ProductCodeX     varchar(250)   COLLATE DATABASE_DEFAULT NULL,
            IsActive         char(1)        COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalProducts (
            ProductCode, ProductName, ProductContent, IdClassification, IdSupplier, IdBrand, CreateDate, UpdateDate, Promotion,
            IdUnitMax, Pieces, IdUnitMin, AvgCost, WholePrice, Weight, ProductCodeX, IsActive)
        SELECT
            TRIM(p.code),
            LEFT(TRIM(p.name), 250),
            pc.ProductContent,
            ISNULL(dc.IdClassification, 0),
            ISNULL(ds.IdSupplier, 0),
            ISNULL(db.IdBrand, 0),
            p.created_at,
            p.updated_at,
            CASE WHEN p.name LIKE '%PROMO%'  OR p.name LIKE '%BONIF%'  OR p.name LIKE '%OBSEQUIO%'
                   OR p.name LIKE '%GRATIS%' OR p.name LIKE '%SORTEO%'
                   OR SUBSTRING(TRIM(p.code), 4, 1) = 'P'
                   OR dc.ClassName  LIKE '%MERCHANDISING%' OR dc.ClassName  LIKE '%OTRO%'
                   OR dc.FamilyName LIKE '%MERCHANDISING%' OR dc.FamilyName LIKE '%OTRO%'
                 THEN 'Y' ELSE 'N' END,
            ISNULL(du.IdUnit, 0),
            NULLIF(TRY_CONVERT(int, p.sell_product_factor), 0),
            @IdUnitPza,
            p.cost,                  -- por pieza; por confirmar en Goal: promedio o ultimo
            p.price,                 -- por confirmar en Goal: que equivale a la lista mayorista
            ISNULL(p.weight, 0),     -- por confirmar en Goal: kg por unidad
            NULLIF(LEFT(COALESCE(NULLIF(TRIM(p.supplier_catalog_code), ''), TRIM(p.external_code)), 250), ''),
            'A'
        FROM DW_PRT.goal.products p
        LEFT JOIN DW_PRT.goal.suppliers s
            ON s.id = p.supplier_id AND s.company_id = @CompanyId AND s.status = 'A'
        LEFT JOIN dbo.DimSuppliers ds
            ON ds.SupplierCode = TRIM(s.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.product_clasifications c
            ON c.id = p.product_clasification_id AND c.company_id = @CompanyId AND c.status = 'A'
        LEFT JOIN dbo.DimClassifications dc
            ON dc.LineCode = TRIM(c.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.brands b
            ON b.id = p.brand_id AND b.company_id = @CompanyId AND b.status = 'A'
        LEFT JOIN dbo.DimBrands db
            ON db.BrandCode = TRIM(b.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimUnits du
            ON du.UnitCode = TRIM(p.sell_product_measure) COLLATE DATABASE_DEFAULT
        -- Contenido: el nombre en mayusculas, con un espacio al inicio y al final
        CROSS APPLY (SELECT ' ' + UPPER(TRIM(p.name)) + ' ' AS s) nm
        OUTER APPLY (   -- la primera medida del nombre: numero + unidad, con o sin espacio
            SELECT TOP (1) u.Unit, x.Pos
            FROM (VALUES ('GR'), ('ML'), ('KG'), ('LT'), ('MT'), ('OZ')) u (Unit)
            CROSS APPLY (VALUES (PATINDEX('%[0-9] ' + u.Unit + '[^A-Z]%', nm.s)),
                                (PATINDEX('%[0-9]'  + u.Unit + '[^A-Z]%', nm.s))) x (Pos)
            WHERE x.Pos > 0
            ORDER BY x.Pos
        ) ms
        OUTER APPLY (SELECT LEFT(nm.s, ms.Pos) AS l) msl                                      -- hasta el ultimo digito
        OUTER APPLY (SELECT RIGHT(msl.l, PATINDEX('%[^0-9.]%', REVERSE(msl.l)) - 1) AS Num) msn   -- el numero
        OUTER APPLY (SELECT NULLIF(PATINDEX('% X [0-9]%', nm.s), 0) AS Pos) ct                  -- el primer 'x N'
        OUTER APPLY (SELECT SUBSTRING(nm.s, ct.Pos + 3, 200) AS r) ctr                         -- desde el numero
        OUTER APPLY (SELECT LEFT(ctr.r, PATINDEX('%[^0-9]%', ctr.r) - 1) AS Num) ctn
        OUTER APPLY (SELECT LTRIM(SUBSTRING(ctr.r, LEN(ctn.Num) + 1, 200)) AS r) ctw
        OUTER APPLY (SELECT LEFT(ctw.r, PATINDEX('%[^A-Z]%', ctw.r + ' ') - 1) AS Word) ctx    -- la palabra que sigue
        CROSS APPLY (SELECT CASE
                WHEN ms.Pos IS NOT NULL AND msn.Num LIKE '[0-9]%' AND TRY_CONVERT(decimal(18, 4), msn.Num) IS NOT NULL
                    THEN LEFT(CONCAT(msn.Num, ' ', ms.Unit), 30)
                WHEN ct.Pos IS NOT NULL AND ctn.Num <> '' AND ctx.Word <> ''
                    THEN LEFT(CONCAT(ctn.Num, ' ', IIF(ctx.Word = 'U', 'UND', ctx.Word)), 30)
            END AS ProductContent) pc
        WHERE p.company_id = @CompanyId
          AND p.status = 'A'
          AND NULLIF(TRIM(p.code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 1b: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimProducts WHERE IdProduct = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimProducts ON;
            INSERT INTO dbo.DimProducts (
                IdProduct, ProductCode, ProductName, ProductContent, IdClassification, IdSupplier, IdBrand, Promotion,
                IdUnitMax, IdUnitMin, Weight, IsActive)
            VALUES (
                0, '-', 'SIN PRODUCTO', 'SIN CONTENIDO', 0, 0, 0, 'N', 0, @IdUnitPza, 0, 'A');
            SET IDENTITY_INSERT dbo.DimProducts OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 2: insertar productos nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimProducts (
            ProductCode, ProductName, ProductContent, IdClassification, IdSupplier, IdBrand, CreateDate, UpdateDate, Promotion,
            IdUnitMax, Pieces, IdUnitMin, AvgCost, WholePrice, Weight, ProductCodeX, IsActive)
        SELECT
            s.ProductCode, s.ProductName, s.ProductContent, s.IdClassification, s.IdSupplier, s.IdBrand, s.CreateDate, s.UpdateDate, s.Promotion,
            s.IdUnitMax, s.Pieces, s.IdUnitMin, s.AvgCost, s.WholePrice, s.Weight, s.ProductCodeX, s.IsActive
        FROM #GoalProducts s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimProducts d
            WHERE d.ProductCode = s.ProductCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 3: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL).
        --         Un solo UPDATE = un solo disparo del trigger.
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.ProductName      = s.ProductName,
                d.ProductContent   = ISNULL(d.ProductContent, s.ProductContent),
                d.IdClassification = s.IdClassification,
                d.IdSupplier       = s.IdSupplier,
                d.IdBrand          = s.IdBrand,
                d.CreateDate       = s.CreateDate,
                d.UpdateDate       = s.UpdateDate,
                d.Promotion        = ISNULL(d.Promotion, s.Promotion),
                d.IdUnitMax        = s.IdUnitMax,
                d.Pieces           = s.Pieces,
                d.IdUnitMin        = s.IdUnitMin,
                d.AvgCost          = s.AvgCost,
                d.WholePrice       = s.WholePrice,
                d.Weight           = s.Weight,
                d.ProductCodeX     = s.ProductCodeX,
                d.IsActive         = s.IsActive
        FROM dbo.DimProducts d
        INNER JOIN #GoalProducts s ON s.ProductCode = d.ProductCode
        WHERE NOT EXISTS (
            SELECT d.ProductName, d.ProductContent, d.IdClassification, d.IdSupplier, d.IdBrand, d.CreateDate, d.UpdateDate, d.Promotion,
                   d.IdUnitMax, d.Pieces, d.IdUnitMin, d.AvgCost, d.WholePrice, d.Weight, d.ProductCodeX, d.IsActive
            INTERSECT
            SELECT s.ProductName, ISNULL(d.ProductContent, s.ProductContent), s.IdClassification, s.IdSupplier, s.IdBrand, s.CreateDate, s.UpdateDate, ISNULL(d.Promotion, s.Promotion),
                   s.IdUnitMax, s.Pieces, s.IdUnitMin, s.AvgCost, s.WholePrice, s.Weight, s.ProductCodeX, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: 'I' para los que ya no vienen activos de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimProducts d
        WHERE d.IdProduct <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalProducts s WHERE s.ProductCode = d.ProductCode);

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
