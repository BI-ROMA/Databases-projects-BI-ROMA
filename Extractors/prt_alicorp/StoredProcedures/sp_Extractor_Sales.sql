/*==================================================================================================
  prt_alicorp.sp_Extractor_Sales
  Que hace: arma el archivo de ventas de Alicorp de Pretoria (Chiclayo, Jaen y Piura juntos), con el
            mismo formato que Alicorp.Extractor_Sale de Roma: primero la fila de titulos y luego una fila
            por linea de venta. Los textos se guardan como se envian.
  Origen  : BI.Datamart_Pretoria.dbo.Fact_Sales y sus dimensiones (servidor vinculado BI = RBI).
  Reglas  : - Proveedor ALICORP = DimSuppliers.SupplierCode 'PM0000001' (se busca por codigo).
            - Solo venta de operaciones (IdSaleType = 2) de los almacenes principales de cada sede
              (DimBranches.IdWarehouse); no hay almacenes fijos en el codigo.
            - Ventana como Roma: hasta el dia 10, mes anterior y mes actual; despues, solo el mes actual.
            - TIPO_DOCUMENTO con los codigos que Alicorp recibe de Roma: FT -> FA, BV -> BO; NC y ND igual.
              COD_TIPO_DOCUMENTO: 'D' para NC, 'V' para el resto. La NC va con su propia fecha
              (Pretoria no guarda la factura de referencia).
            - RUTA_SO = codigo de cartera + ' - ' + nombre de la mesa (Pretoria no tiene nombre de cartera).
            - CONDICION_COMPRA = 'CONTADO' (todos los comprobantes de Goal son contado). Dia de visita,
              EAN y combo de fila 'SIN ASIGNAR' como Roma.
            - Columnas, largos y nulos iguales a Alicorp.Extractor_Sale (el envio es un paquete SSIS):
              los textos se cortan al largo de Roma, lo que va a una columna NOT NULL sin dato sale
              'SIN ASIGNAR', y VTA_CANT_DIST y VTA_UNID_MINI llevan 6 decimales, como Roma.
            - Los cruces son LEFT JOIN: no se pierde ninguna linea de venta.
            - La lectura remota va a una #temporal fuera de la transaccion; despues, en una sola transaccion:
              TRUNCATE, fila de titulos y datos. Si no hay ventas, avisa (nivel 10) y deja la tabla como estaba.
  Uso     : EXEC prt_alicorp.sp_Extractor_Sales;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Sales]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @Today      date          = CAST(GETDATE() AS date),
            @IdSupplier smallint,
            @DateFrom   int,
            @Rows       int,
            @SendDate   nvarchar(10),
            @Bonus      nvarchar(20)  = N'Bonificaci' + NCHAR(243) + N'n';

    SET @SendDate = CONVERT(nvarchar(10), @Today, 103);

    SELECT @IdSupplier = s.IdSupplier
    FROM BI.Datamart_Pretoria.dbo.DimSuppliers s
    WHERE s.SupplierCode = 'PM0000001';

    IF @IdSupplier IS NULL
        THROW 50001, 'No existe el proveedor PM0000001 (ALICORP) en Datamart_Pretoria.dbo.DimSuppliers.', 1;

    -- Hasta el dia 10: desde el 1 del mes anterior; despues: desde el 1 del mes actual
    SET @DateFrom = CONVERT(int, CONVERT(char(8),
                        DATEADD(MONTH, IIF(DAY(@Today) <= 10, -1, 0), DATEFROMPARTS(YEAR(@Today), MONTH(@Today), 1)), 112));

    DROP TABLE IF EXISTS #s;

    SELECT
        f.DateKey, f.Item, f.IsBonus, f.Quantity, f.TotalSaleWithoutIGV, f.DiscountFWithoutIGV, f.PriceBeforeDiscount,
        d.DocumentType, d.Series, d.Number, d.DocumentDate,
        c.CustomerCode, c.CustomerName,
        p.ProductCode, p.ProductName, p.Pieces, p.Promotion,
        sl.SellerCode, sl.SellerName,
        sv.SupervisorCode, sv.SupervisorName,
        sh.SalesHeadCode, sh.SalesHeadName,
        t.TeamCode, t.TeamName,
        po.PortfolioCode,
        te.TerritoryCode, te.TerritoryName,
        ch.ChannelName
    INTO #s
    FROM BI.Datamart_Pretoria.dbo.Fact_Sales f
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimDocuments   d  ON d.IdDocument   = f.IdDocument
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimCustomers   c  ON c.IdCustomer   = f.IdCustomer
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimProducts    p  ON p.IdProduct    = f.IdProduct
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimSellers     sl ON sl.IdSeller    = f.IdSeller
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimSupervisors sv ON sv.IdSupervisor = f.IdSupervisor
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimSalesHeads  sh ON sh.IdSalesHead = f.IdSalesHead
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimTeams       t  ON t.IdTeam       = f.IdTeam
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimPortfolios  po ON po.IdPortfolio = f.IdPortfolio
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimTerritories te ON te.IdTerritory = f.IdTerritory
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimChannels    ch ON ch.IdChannel   = f.IdChannel
    WHERE f.IdSupplier = @IdSupplier
      AND f.IdSaleType = 2
      AND f.DateKey >= @DateFrom
      AND f.IdWarehouse IN (SELECT b.IdWarehouse FROM BI.Datamart_Pretoria.dbo.DimBranches b WHERE b.IdBranch > 0);

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Sales: no hay ventas de Alicorp desde %d; la tabla queda como estaba.', 10, 1, @DateFrom) WITH NOWAIT;
        RETURN;
    END;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Sale;

        INSERT INTO prt_alicorp.Extractor_Sale (
            FECHA_ENVIO, FECHA_DOCUMENTO_VENTA, COD_CLIENTE_SO, CLIENTE_SO, COD_MATERIAL_DIST, MATERIAL_DIST,
            COD_EAN_MATERIAL_PROVEEDOR, COD_TIPO_DOCUMENTO, TIPO_DOCUMENTO, SERIE_DOCUMENTO, NUMERO_DOCUMENTO,
            COD_TIPO_VTA_DIST, TIPO_VTA_DIST, VTA_CANT_DIST, VTA_ML_DIST, DESCUENTO, PRECIO_UNITARIO_ML_DIST,
            FACTOR_UM, VTA_CAJAS_DIST, VTA_UNID_MINI, COD_VENDEDOR_SO, VENDEDOR_SO, COD_SUPERVISOR_SO,
            SUPERVISOR_SO, COD_JEFEVENTA_SO, JEFEVENTA_SO, COD_MESA_SO, MESA_SO, COD_RUTA_SO, RUTA_SO,
            COD_ZONA_SO, ZONA_SO, COD_DIAVISITA_SO, DIAVISITA_SO, COD_BONIFICACION, BONIFICACION,
            INDICADOR_COMBO, CONDICION_COMPRA, LISTA_PRECIO)
        VALUES (
            'FECHA_ENVIO', 'FECHA_DOCUMENTO_VENTA', 'COD_CLIENTE_SO', 'CLIENTE_SO', 'COD_MATERIAL_DIST', 'MATERIAL_DIST',
            'COD_EAN_MATERIAL_PROVEEDOR', 'COD_TIPO_DOCUMENTO', 'TIPO_DOCUMENTO', 'SERIE_DOCUMENTO', 'NUMERO_DOCUMENTO',
            'COD_TIPO_VTA_DIST', 'TIPO_VTA_DIST', 'VTA_CANT_DIST', 'VTA_ML_DIST', 'DESCUENTO', 'PRECIO_UNITARIO_ML_DIST',
            'FACTOR_UM', 'VTA_CAJAS_DIST', 'VTA_UNID_MINI', 'COD_VENDEDOR_SO', 'VENDEDOR_SO', 'COD_SUPERVISOR_SO',
            'SUPERVISOR_SO', 'COD_JEFEVENTA_SO', 'JEFEVENTA_SO', 'COD_MESA_SO', 'MESA_SO', 'COD_RUTA_SO', 'RUTA_SO',
            'COD_ZONA_SO', 'ZONA_SO', 'COD_DIAVISITA_SO', 'DIAVISITA_SO', 'COD_BONIFICACION', 'BONIFICACION',
            'INDICADOR_COMBO', 'CONDICION_COMPRA', 'LISTA_PRECIO');

        INSERT INTO prt_alicorp.Extractor_Sale (
            FECHA_ENVIO, FECHA_DOCUMENTO_VENTA, COD_CLIENTE_SO, CLIENTE_SO, COD_MATERIAL_DIST, MATERIAL_DIST,
            COD_EAN_MATERIAL_PROVEEDOR, COD_TIPO_DOCUMENTO, TIPO_DOCUMENTO, SERIE_DOCUMENTO, NUMERO_DOCUMENTO,
            COD_TIPO_VTA_DIST, TIPO_VTA_DIST, VTA_CANT_DIST, VTA_ML_DIST, DESCUENTO, PRECIO_UNITARIO_ML_DIST,
            FACTOR_UM, VTA_CAJAS_DIST, VTA_UNID_MINI, COD_VENDEDOR_SO, VENDEDOR_SO, COD_SUPERVISOR_SO,
            SUPERVISOR_SO, COD_JEFEVENTA_SO, JEFEVENTA_SO, COD_MESA_SO, MESA_SO, COD_RUTA_SO, RUTA_SO,
            COD_ZONA_SO, ZONA_SO, COD_DIAVISITA_SO, DIAVISITA_SO, COD_BONIFICACION, BONIFICACION,
            INDICADOR_COMBO, CONDICION_COMPRA, LISTA_PRECIO)
        SELECT
            @SendDate,
            CONVERT(nvarchar(10), s.DocumentDate, 103),
            ISNULL(s.CustomerCode, 'SIN ASIGNAR'),
            LEFT(s.CustomerName, 150),
            ISNULL(s.ProductCode, 'SIN ASIGNAR'),
            LEFT(s.ProductName, 150),
            'SIN ASIGNAR',
            IIF(s.DocumentType = 'NC', 'D', 'V'),
            CASE s.DocumentType WHEN 'FT' THEN 'FA' WHEN 'BV' THEN 'BO' ELSE s.DocumentType END,
            s.Series,
            s.Number,
            'PZA',
            'Piezas',
            CONVERT(nvarchar(50), CONVERT(decimal(38, 6), s.Quantity)),
            CONVERT(nvarchar(50), s.TotalSaleWithoutIGV),
            CONVERT(nvarchar(50), CONVERT(decimal(19, 6), IIF(s.IsBonus = 1, s.Quantity * s.PriceBeforeDiscount, s.DiscountFWithoutIGV))),
            CONVERT(nvarchar(50), s.PriceBeforeDiscount),
            CONVERT(nvarchar(50), s.Pieces),
            CONVERT(nvarchar(50), CONVERT(decimal(19, 6), s.Quantity / NULLIF(s.Pieces, 0))),
            CONVERT(nvarchar(50), CONVERT(decimal(38, 6), s.Quantity)),
            CONVERT(nvarchar(50), s.SellerCode),
            s.SellerName,
            ISNULL(s.SupervisorCode, 'SIN ASIGNAR'),
            s.SupervisorName,
            ISNULL(s.SalesHeadCode, 'SIN ASIGNAR'),
            s.SalesHeadName,
            ISNULL(s.TeamCode, 'SIN ASIGNAR'),
            ISNULL(s.TeamName, 'SIN ASIGNAR'),
            ISNULL(s.PortfolioCode, 'SIN ASIGNAR'),
            LEFT(CONCAT(s.PortfolioCode, ' - ', s.TeamName), 50),
            s.TerritoryCode,
            s.TerritoryName,
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            IIF(s.IsBonus = 1, 'B', 'P'),
            IIF(s.IsBonus = 1, @Bonus, N'Producto'),
            s.Promotion,
            'CONTADO',
            LEFT(s.ChannelName, 50)
        FROM #s s
        ORDER BY s.DocumentDate, s.Series, s.Number, s.Item;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Sale: ', @Rows, ' lineas desde ', @DateFrom, '.');
END

GO

