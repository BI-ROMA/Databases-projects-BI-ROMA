/*==================================================================================================
  prt_alicorp.sp_Extractor_Products
  Que hace: arma el archivo de productos de Alicorp de Pretoria (formato de Alicorp.Extractor_Products de
            Roma): fila de titulos y una fila por producto que aparece en ventas o en stock.
  Origen  : prt_alicorp.Extractor_Sale y prt_alicorp.Extractor_Stock (sin sus filas de titulos) y
            BI.Datamart_Pretoria.dbo.DimProducts, DimClassifications y DimBrands.
  Reglas  : - Correr despues de sp_Extractor_Sales y sp_Extractor_Stock.
            - Categoria = la familia (nivel 2) de DimClassifications (FamilyCode / FamilyName).
            - Marca de DimBrands; sin marca (fila 0) -> 'M000000' / 'OTROS', como Roma.
            - COD_MATERIAL_PROVEEDOR = ProductCodeX (external_code de Goal, el codigo de Alicorp) y
              MATERIAL_PROVEEDOR el nombre del producto; si no hay codigo, los dos 'SIN ASIGNAR'.
              (Roma ponia el codigo y nombre del proveedor en todos los productos.)
            - ESTADO_MATERIAL_DIST = 'ACTIVO' o 'INACTIVO' segun DimProducts.IsActive.
            - Columnas, largos y nulos iguales a Alicorp.Extractor_Products (el envio es un paquete SSIS):
              marca y codigo del proveedor se cortan a 50; todas las columnas son NOT NULL, lo que no
              tiene dato sale 'SIN ASIGNAR'.
            - TRUNCATE, titulos y datos en una transaccion. Sin productos, avisa (nivel 10) y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Products;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Products]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #p, #d;

    SELECT x.ProductCode
    INTO #p
    FROM (
        SELECT e.COD_MATERIAL_DIST AS ProductCode FROM prt_alicorp.Extractor_Sale e WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
        UNION
        SELECT k.COD_MATERIAL_DIST FROM prt_alicorp.Extractor_Stock k WHERE k.FECHA_ENVIO <> 'FECHA_ENVIO'
    ) x
    WHERE x.ProductCode IS NOT NULL;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Products: ventas y stock no tienen productos; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SELECT
        p.ProductCode, p.ProductName, p.ProductCodeX, p.IsActive, p.IdBrand,
        c.FamilyCode, c.FamilyName,
        b.BrandCode, b.BrandName
    INTO #d
    FROM BI.Datamart_Pretoria.dbo.DimProducts p
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimClassifications c ON c.IdClassification = p.IdClassification
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimBrands          b ON b.IdBrand          = p.IdBrand;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Products;

        INSERT INTO prt_alicorp.Extractor_Products (
            FECHA_ENVIO, COD_MATERIAL_DIST, MATERIAL_DIST, COD_CATEGORIA_DIST, CATEGORIA_DIST, COD_PRESENTACION,
            PRESENTACION_DIST, COD_MARCA_DIST, MARCA_DIST, COD_MATERIAL_PROVEEDOR, MATERIAL_PROVEEDOR,
            COD_EAN_MATERIAL_PROVEEDOR, COD_LINEA_DIST, LINEA_DIST, ESTADO_MATERIAL_DIST)
        VALUES (
            'FECHA_ENVIO', 'COD_MATERIAL_DIST', 'MATERIAL_DIST', 'COD_CATEGORIA_DIST', 'CATEGORIA_DIST', 'COD_PRESENTACION',
            'PRESENTACION_DIST', 'COD_MARCA_DIST', 'MARCA_DIST', 'COD_MATERIAL_PROVEEDOR', 'MATERIAL_PROVEEDOR',
            'COD_EAN_MATERIAL_PROVEEDOR', 'COD_LINEA_DIST', 'LINEA_DIST', 'ESTADO_MATERIAL_DIST');

        INSERT INTO prt_alicorp.Extractor_Products (
            FECHA_ENVIO, COD_MATERIAL_DIST, MATERIAL_DIST, COD_CATEGORIA_DIST, CATEGORIA_DIST, COD_PRESENTACION,
            PRESENTACION_DIST, COD_MARCA_DIST, MARCA_DIST, COD_MATERIAL_PROVEEDOR, MATERIAL_PROVEEDOR,
            COD_EAN_MATERIAL_PROVEEDOR, COD_LINEA_DIST, LINEA_DIST, ESTADO_MATERIAL_DIST)
        SELECT
            @SendDate,
            p.ProductCode,
            ISNULL(d.ProductName, 'SIN ASIGNAR'),
            ISNULL(d.FamilyCode, 'SIN ASIGNAR'),
            ISNULL(d.FamilyName, 'SIN ASIGNAR'),
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            ISNULL(IIF(ISNULL(d.IdBrand, 0) = 0, 'M000000', d.BrandCode), 'SIN ASIGNAR'),
            ISNULL(LEFT(IIF(ISNULL(d.IdBrand, 0) = 0, 'OTROS', d.BrandName), 50), 'SIN ASIGNAR'),
            LEFT(ISNULL(NULLIF(TRIM(d.ProductCodeX), ''), 'SIN ASIGNAR'), 50),
            ISNULL(IIF(NULLIF(TRIM(d.ProductCodeX), '') IS NULL, 'SIN ASIGNAR', d.ProductName), 'SIN ASIGNAR'),
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO')
        FROM #p p
        LEFT JOIN #d d ON d.ProductCode COLLATE DATABASE_DEFAULT = p.ProductCode
        ORDER BY p.ProductCode;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Products: ', @Rows, ' productos.');
END

GO

