/*==================================================================================================
  dbo.sp_Update_DimProducts
  Origen  : DW_PRT.goal.products, solo company_id = 19 y status = 'A'
  Requiere: DimSuppliers, DimClassifications y DimBrands ya cargadas (sin dato o inactivo -> Id 0)
  Empaque : UnitMax y Pieces = medida y factor de VENTA (sell_product_measure / sell_product_factor).
            Factor 0, vacio o fuera de rango (INT) en Goal -> NULL.
  IsActive: 'A' si viene con status = 'A'; 'I' cuando deja de venir activo.
  Promotion: 'Y' = bonificacion o promocion. Regla provisional: por palabras en el nombre, por el
            4to caracter del codigo o por la linea/categoria. Solo se llena si esta en NULL, asi que
            respeta lo corregido a mano. Para recalcular un producto, ponerla en NULL.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
  Sin origen en Goal (quedan NULL): RetailPrice, WholeMarginPercent, RetailMarginPercent.
  Manual  : UME (default 0; este SP no la toca)
  Fila 0  : 'SIN PRODUCTO' (la identidad empieza en 1; la fila 0 se crea con IDENTITY_INSERT para que
            los hechos de ventas tengan donde poner un producto que no cruza)
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimProducts]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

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
            IdClassification smallint       NOT NULL,
            IdSupplier       smallint       NOT NULL,
            IdBrand          smallint       NOT NULL,
            CreateDate       datetime       NULL,
            UpdateDate       datetime       NULL,
            Promotion        char(1)        COLLATE DATABASE_DEFAULT NOT NULL,
            UnitMax          char(3)        COLLATE DATABASE_DEFAULT NULL,
            Pieces           int            NULL,
            UnitMin          char(3)        COLLATE DATABASE_DEFAULT NOT NULL,
            AvgCost          decimal(18, 4) NULL,
            WholePrice       decimal(18, 4) NULL,
            Weight           decimal(18, 6) NOT NULL,
            ProductCodeX     varchar(250)   COLLATE DATABASE_DEFAULT NULL,
            IsActive         char(1)        COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalProducts (
            ProductCode, ProductName, IdClassification, IdSupplier, IdBrand, CreateDate, UpdateDate, Promotion,
            UnitMax, Pieces, UnitMin, AvgCost, WholePrice, Weight, ProductCodeX, IsActive)
        SELECT
            TRIM(p.code),
            LEFT(TRIM(p.name), 250),
            ISNULL(dc.IdClassification, 0),
            ISNULL(ds.IdSupplier, 0),
            ISNULL(db.IdBrand, 0),
            p.created_at,
            p.updated_at,
            CASE WHEN p.name LIKE '%PROMO%'  OR p.name LIKE '%BONIF%'  OR p.name LIKE '%OBSEQUIO%'
                   OR p.name LIKE '%GRATIS%' OR p.name LIKE '%SORTEO%'
                   OR SUBSTRING(TRIM(p.code), 4, 1) = 'P'
                   OR dc.Name_Line     LIKE '%MERCHANDISING%' OR dc.Name_Line     LIKE '%OTRO%'
                   OR dc.Name_Category LIKE '%MERCHANDISING%' OR dc.Name_Category LIKE '%OTRO%'
                 THEN 'Y' ELSE 'N' END,
            NULLIF(LEFT(TRIM(p.sell_product_measure), 3), ''),
            NULLIF(TRY_CONVERT(int, p.sell_product_factor), 0),
            'PZA',
            p.cost,                  -- por pieza; por confirmar en Goal: promedio o ultimo
            p.price,                 -- por confirmar en Goal: que equivale a la lista mayorista
            ISNULL(p.weight, 0),     -- por confirmar en Goal: kg por unidad
            NULLIF(LEFT(TRIM(p.external_code), 250), ''),
            'A'
        FROM DW_PRT.goal.products p
        LEFT JOIN DW_PRT.goal.suppliers s
            ON s.id = p.supplier_id AND s.company_id = @CompanyId AND s.status = 'A'
        LEFT JOIN dbo.DimSuppliers ds
            ON ds.SupplierCode = TRIM(s.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.product_clasifications c
            ON c.id = p.product_clasification_id AND c.company_id = @CompanyId AND c.status = 'A'
        LEFT JOIN dbo.DimClassifications dc
            ON dc.ClassificationCode = TRIM(c.code) COLLATE DATABASE_DEFAULT
        LEFT JOIN DW_PRT.goal.brands b
            ON b.id = p.brand_id AND b.company_id = @CompanyId AND b.status = 'A'
        LEFT JOIN dbo.DimBrands db
            ON db.BrandCode = TRIM(b.code) COLLATE DATABASE_DEFAULT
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
                IdProduct, ProductCode, ProductName, IdClassification, IdSupplier, IdBrand, Promotion,
                UnitMin, Weight, UME, IsActive)
            VALUES (
                0, '-', 'SIN PRODUCTO', 0, 0, 0, 'N', 'PZA', 0, 0, 'A');
            SET IDENTITY_INSERT dbo.DimProducts OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 2: insertar productos nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimProducts (
            ProductCode, ProductName, IdClassification, IdSupplier, IdBrand, CreateDate, UpdateDate, Promotion,
            UnitMax, Pieces, UnitMin, AvgCost, WholePrice, Weight, ProductCodeX, IsActive)
        SELECT
            s.ProductCode, s.ProductName, s.IdClassification, s.IdSupplier, s.IdBrand, s.CreateDate, s.UpdateDate, s.Promotion,
            s.UnitMax, s.Pieces, s.UnitMin, s.AvgCost, s.WholePrice, s.Weight, s.ProductCodeX, s.IsActive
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
                d.IdClassification = s.IdClassification,
                d.IdSupplier       = s.IdSupplier,
                d.IdBrand          = s.IdBrand,
                d.CreateDate       = s.CreateDate,
                d.UpdateDate       = s.UpdateDate,
                d.Promotion        = ISNULL(d.Promotion, s.Promotion),
                d.UnitMax          = s.UnitMax,
                d.Pieces           = s.Pieces,
                d.UnitMin          = s.UnitMin,
                d.AvgCost          = s.AvgCost,
                d.WholePrice       = s.WholePrice,
                d.Weight           = s.Weight,
                d.ProductCodeX     = s.ProductCodeX,
                d.IsActive         = s.IsActive
        FROM dbo.DimProducts d
        INNER JOIN #GoalProducts s ON s.ProductCode = d.ProductCode
        WHERE NOT EXISTS (
            SELECT d.ProductName, d.IdClassification, d.IdSupplier, d.IdBrand, d.CreateDate, d.UpdateDate, d.Promotion,
                   d.UnitMax, d.Pieces, d.UnitMin, d.AvgCost, d.WholePrice, d.Weight, d.ProductCodeX, d.IsActive
            INTERSECT
            SELECT s.ProductName, s.IdClassification, s.IdSupplier, s.IdBrand, s.CreateDate, s.UpdateDate, ISNULL(d.Promotion, s.Promotion),
                   s.UnitMax, s.Pieces, s.UnitMin, s.AvgCost, s.WholePrice, s.Weight, s.ProductCodeX, s.IsActive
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
