/*==================================================================================================
  prt_alicorp.sp_Extractor_Stock
  Que hace: arma el archivo de stock de Alicorp de Pretoria, con el mismo formato que
            Alicorp.Extractor_Stock de Roma: fila de titulos y una fila por almacen y producto.
  Origen  : BI.Datamart_Pretoria.dbo.Fact_Stock, DimWarehouses, DimProducts, DimBranches, DimSuppliers.
  Reglas  : - Proveedor ALICORP = DimSuppliers.SupplierCode 'PM0000001'.
            - Almacenes principales de cada sede (DimBranches.IdWarehouse).
            - La ultima foto de Fact_Stock hasta hoy (a las 23:00 es la de hoy, cargada a las 21:45).
              FECHA_INVENTARIO = la fecha de esa foto, no la de envio.
            - Columnas, largos y nulos iguales a Alicorp.Extractor_Stock (el envio es un paquete SSIS).
            - Piezas (INV_CANT_DIST, STOCK_UNID_MINI) enteras, redondeadas, como Roma (Goal trae algunas
              con fraccion); cajas = UnitMaxStock.
            - INV_ML_DIST sale de UnitMinValuedStock (hoy 0: Goal trae el costo de producto en 0).
            - Lectura remota a una #temporal; luego TRUNCATE, titulos y datos en una transaccion.
              Si no hay foto, avisa (nivel 10) y deja la tabla como estaba.
  Uso     : EXEC prt_alicorp.sp_Extractor_Stock;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Stock]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @Today      int          = CONVERT(int, CONVERT(char(8), GETDATE(), 112)),
            @IdSupplier smallint,
            @DateKey    int,
            @Rows       int,
            @SendDate   nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @StockDate  nvarchar(10);

    SELECT @IdSupplier = s.IdSupplier
    FROM BI.Datamart_Pretoria.dbo.DimSuppliers s
    WHERE s.SupplierCode = 'PM0000001';

    IF @IdSupplier IS NULL
        THROW 50001, 'No existe el proveedor PM0000001 (ALICORP) en Datamart_Pretoria.dbo.DimSuppliers.', 1;

    SELECT @DateKey = MAX(f.DateKey)
    FROM BI.Datamart_Pretoria.dbo.Fact_Stock f
    WHERE f.IdSupplier = @IdSupplier
      AND f.DateKey <= @Today;

    IF @DateKey IS NULL
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Stock: no hay fotos de stock de Alicorp; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SET @StockDate = CONVERT(nvarchar(10), CONVERT(date, CONVERT(char(8), @DateKey)), 103);

    DROP TABLE IF EXISTS #s;

    SELECT
        w.WarehouseCode, w.WarehouseName,
        p.ProductCode, p.ProductName,
        f.Pieces, f.UnitMinStock, f.UnitMinValuedStock, f.UnitMaxStock
    INTO #s
    FROM BI.Datamart_Pretoria.dbo.Fact_Stock f
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimWarehouses w ON w.IdWarehouse = f.IdWarehouse
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimProducts   p ON p.IdProduct   = f.IdProduct
    WHERE f.DateKey = @DateKey
      AND f.IdSupplier = @IdSupplier
      AND f.IdWarehouse IN (SELECT b.IdWarehouse FROM BI.Datamart_Pretoria.dbo.DimBranches b WHERE b.IdBranch > 0);

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Stock: la foto %d no tiene stock de Alicorp en los almacenes principales; la tabla queda como estaba.', 10, 1, @DateKey) WITH NOWAIT;
        RETURN;
    END;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Stock;

        INSERT INTO prt_alicorp.Extractor_Stock (
            FECHA_ENVIO, FECHA_INVENTARIO, COD_ALMACEN_DIST, ALMACEN_DIST, COD_MATERIAL_DIST, MATERIAL_DIST,
            COD_EAN_MATERIAL_PROVEEDOR, COD_TIPO_INVENTARIO_DIST, TIPO_INVENTARIO_DIST, INV_CANT_DIST, INV_ML_DIST,
            FACTOR_UM, STOCK_CAJAS_DIST, STOCK_UNID_MINI, COD_BONIFICACION, BONIFICACION, FECHA_VENCIMIENTO,
            TIPO_VENCIMIENTO, NUMERO_LOTE)
        VALUES (
            'FECHA_ENVIO', 'FECHA_INVENTARIO', 'COD_ALMACEN_DIST', 'ALMACEN_DIST', 'COD_MATERIAL_DIST', 'MATERIAL_DIST',
            'COD_EAN_MATERIAL_PROVEEDOR', 'COD_TIPO_INVENTARIO_DIST', 'TIPO_INVENTARIO_DIST', 'INV_CANT_DIST', 'INV_ML_DIST',
            'FACTOR_UM', 'STOCK_CAJAS_DIST', 'STOCK_UNID_MINI', 'COD_BONIFICACION', 'BONIFICACION', 'FECHA_VENCIMIENTO',
            'TIPO_VENCIMIENTO', 'NUMERO_LOTE');

        INSERT INTO prt_alicorp.Extractor_Stock (
            FECHA_ENVIO, FECHA_INVENTARIO, COD_ALMACEN_DIST, ALMACEN_DIST, COD_MATERIAL_DIST, MATERIAL_DIST,
            COD_EAN_MATERIAL_PROVEEDOR, COD_TIPO_INVENTARIO_DIST, TIPO_INVENTARIO_DIST, INV_CANT_DIST, INV_ML_DIST,
            FACTOR_UM, STOCK_CAJAS_DIST, STOCK_UNID_MINI, COD_BONIFICACION, BONIFICACION, FECHA_VENCIMIENTO,
            TIPO_VENCIMIENTO, NUMERO_LOTE)
        SELECT
            @SendDate,
            @StockDate,
            s.WarehouseCode,
            s.WarehouseName,
            ISNULL(s.ProductCode, 'SIN ASIGNAR'),
            s.ProductName,
            'SIN ASIGNAR',
            'PZA',
            'Piezas',
            CONVERT(nvarchar(50), CONVERT(int, ROUND(s.UnitMinStock, 0))),
            CONVERT(nvarchar(50), s.UnitMinValuedStock),
            CONVERT(nvarchar(50), s.Pieces),
            CONVERT(nvarchar(50), s.UnitMaxStock),
            CONVERT(nvarchar(50), CONVERT(int, ROUND(s.UnitMinStock, 0))),
            'P',
            'Producto',
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            'SIN ASIGNAR'
        FROM #s s
        ORDER BY s.WarehouseCode, s.ProductCode;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Stock: ', @Rows, ' filas de la foto ', @DateKey, '.');
END

GO

