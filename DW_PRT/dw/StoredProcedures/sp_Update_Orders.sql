/*==================================================================================================
  dw.sp_Update_Orders
  Origen : goal.orders + goal.order_lines, solo company_id = 19, status = 'A' y sin deleted_at (la
           linea quitada por falta de stock si entra: ver Stock)
  Destino: dw.Orders, una fila por linea de pedido. Se reemplaza el periodo completo, porque los
           pedidos cambian de estado.
  Filtro : order_date dentro del periodo. Tipos PV y SALE suman, RETURN resta; Q (cotizacion) y los
           borradores (is_draft = 'Y') no entran. Entran todos los estados, tambien los anulados:
           el estado va en Datamart_Pretoria.DimOrders.
  Unidad : Goal trae cantidad, precio y costo por unidad vendida (caja, paquete o pieza).
           Pieces = conversion_factor, las piezas de esa unidad.
           UnitMinQuantity = piezas: cantidad x Pieces.
           UnitMaxQuantity = cajas o paquetes: la cantidad; si la linea se vendio en piezas, la
           cantidad / piezas por caja del producto (sell_product_factor).
           Price y Cost quedan por pieza: los de la unidad vendida / Pieces.
  Precio : Price = el de lista (unit_price), antes de descuentos: el mismo dato que PriceBefDiscExIGV
           en dw.Sales. La bonificacion trae precio 0.
  IGV    : el de la propia linea: TaxPercent = tax_percent (18, o 0 en lo exonerado, tax_code =
           'EXE_IGV'). Los montos terminan en ExIGV (sin IGV) o IncIGV (con IGV), y su impuesto va
           aparte, en Tax + el nombre: PriceExIGV + TaxPrice = PriceIncIGV, y lo mismo con TotalSale,
           Cost y TotalCost.
  Montos : TotalSaleExIGV = line_total, TaxTotalSale = tax_amount y TotalSaleIncIGV = line_gtotal
           (asi vienen del pedido). Los otros tres impuestos no vienen: se calculan con TaxPercent.
  Desctos: DiscountP = el de la linea y PromotionDiscount = el de sus promociones. Los dos ya estan
           restados: piezas x precio - DiscountP - PromotionDiscount = TotalSaleExIGV.
           DiscountF = el de la cabecera, prorrateado: Goal no lo resta del total.
  Promo. : la linea guarda su promocion por uuid. PromotionCode = el numero de esa promocion en
           goal.promotions. Si tiene varias (line_metadata.discounts), PromotionCode = 'MULTIPLE' y
           PromotionList = cada una con su porcentaje y su descuento sin IGV.
  Stock  : NoStock = lo pedido que no se atendio por falta de stock: la linea que Goal quito
           (deleted_at con reprocess_removed_reason = 'NO_STOCK'), que entra con cantidad y venta 0,
           y lo que bajo la cantidad de una linea (backordered_quantity). El monto es lo que se
           habria vendido. No cuentan la devolucion ni la linea que volvio a entrar en el pedido.
           La linea quitada sin ese motivo es una edicion del pedido y no entra.
  Bonif. : line_type = 'BONIFICATION' o descuento 100 -> IsBonus = 1 y costo total 0, como Roma.
  Costo  : el de Goal. Si no lo trae y la linea tiene venta, el habitual del producto en el mes (la
           mediana por pieza) o, si ese mes no tiene, el del mes vecino.
  Codigos: pedido = order_number (200000537), el mismo codigo de Datamart_Pretoria.DimOrders;
           cliente sin domicilio (CL0009407-001 -> CL0009407) y el domicilio aparte en AddressCode
           (001); almacen de la linea o, si no viene, el de la cabecera. Item = numero de linea unico
           dentro del pedido (Goal repite line_number); las quitadas van al final.
  Control: si una tabla de Goal esta vacia o con dos cargas de Airbyte a la vez, o si el periodo trae
           menos de la mitad de las lineas que ya habia, se detiene sin cambiar nada (error 50021).
           Si Goal bajo tanto a proposito, correrlo una vez con @ValidateGoal = 0.
  Uso    : EXEC dw.sp_Update_Orders;                      -- mes actual
           EXEC dw.sp_Update_Orders @Period = '202612';
==================================================================================================*/
CREATE PROCEDURE [dw].[sp_Update_Orders]
    @Period       char(6) = NULL,   -- NULL = mes actual (yyyyMM)
    @ValidateGoal bit     = 1       -- 0 = cargar sin validar Goal
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este DW

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
    DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);
    DECLARE @RowsBefore int, @RowsAfter int, @Message nvarchar(2000);

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: Goal completo: cada tabla con filas y con una sola carga de Airbyte
        ----------------------------------------------------------------------------------------
        IF @ValidateGoal = 1
        BEGIN
            SELECT @Message = STRING_AGG(CONCAT(g.TableName, IIF(g.Loads > 1, ' (Airbyte la esta cargando)', ' (vacia)')), ', ')
            FROM (
                SELECT 'orders' AS TableName, SUM(IIF(company_id = @CompanyId, 1, 0)) AS GoalRows, COUNT(DISTINCT _airbyte_generation_id) AS Loads FROM goal.orders
                UNION ALL SELECT 'order_lines', SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id) FROM goal.order_lines
                UNION ALL SELECT 'portfolios',  SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id) FROM goal.portfolios
                UNION ALL SELECT 'products',    SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id) FROM goal.products
                UNION ALL SELECT 'promotions',  SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id) FROM goal.promotions
                UNION ALL SELECT 'warehouses',  SUM(IIF(company_id = @CompanyId, 1, 0)), COUNT(DISTINCT _airbyte_generation_id) FROM goal.warehouses
            ) g
            WHERE ISNULL(g.GoalRows, 0) = 0 OR g.Loads > 1;

            IF @Message IS NOT NULL
            BEGIN
                SET @Message = CONCAT(N'Goal esta vacio o a medio cargar: ', @Message, N'. dw.Orders no cambio.');
                THROW 50021, @Message, 1;
            END
        END

        ----------------------------------------------------------------------------------------
        -- PASO 2: codigo de las promociones por uuid, y costo habitual por pieza de cada producto en
        --         el mes, el anterior y el siguiente
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #Promotions, #Cost;

        CREATE TABLE #Promotions (
            Uuid          varchar(50) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            PromotionCode varchar(50) COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #Promotions (Uuid, PromotionCode)
        SELECT LEFT(TRIM(uuid), 50), MIN(LEFT(TRIM(promotion_number), 50))   -- un uuid repetido no duplica lineas
        FROM goal.promotions
        WHERE company_id = @CompanyId
          AND NULLIF(TRIM(uuid), '') IS NOT NULL
          AND NULLIF(TRIM(promotion_number), '') IS NOT NULL
        GROUP BY LEFT(TRIM(uuid), 50);

        SELECT DISTINCT
            l.product_id AS ProductId,
            m.MonthDate,
            PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY l.cost_price / ISNULL(NULLIF(l.conversion_factor, 0), 1))
                OVER (PARTITION BY l.product_id, m.MonthDate) AS CostPiece
        INTO #Cost
        FROM goal.orders o
        INNER JOIN goal.order_lines l
            ON l.order_id = o.id AND l.company_id = @CompanyId AND l.status = 'A' AND l.deleted_at IS NULL AND l.cost_price > 0
        CROSS APPLY (VALUES (DATEFROMPARTS(YEAR(o.order_date), MONTH(o.order_date), 1))) m (MonthDate)
        WHERE o.company_id = @CompanyId
          AND o.status = 'A'
          AND o.deleted_at IS NULL
          AND o.order_date >= DATEADD(MONTH, -1, @Ini)
          AND o.order_date <  DATEADD(MONTH, 1, @Fin);

        ----------------------------------------------------------------------------------------
        -- PASO 3: reemplazar el periodo completo
        ----------------------------------------------------------------------------------------
        BEGIN TRANSACTION;

        DELETE FROM dw.Orders WHERE Period = @Period;
        SET @RowsBefore = @@ROWCOUNT;

        INSERT INTO dw.Orders (
            Period, DateKey, OrderCode, Item, ProductCode, CustomerCode, AddressCode, PortfolioCode, SellerCode,
            WarehouseCode, PromotionCode, IsBonus, Unit, Pieces, TaxPercent, UnitMaxQuantity, UnitMinQuantity,
            PriceExIGV, PriceIncIGV, TotalSaleExIGV, TotalSaleIncIGV,
            CostExIGV, CostIncIGV, TotalCostExIGV, TotalCostIncIGV,
            TaxPrice, TaxTotalSale, TaxCost, TaxTotalCost,
            UnitMaxNoStock, UnitMinNoStock, NoStockExIGV, NoStockIncIGV,
            DiscountPercentP, DiscountPExIGV, DiscountPIncIGV,
            PromotionPercent, PromotionDiscountExIGV, PromotionDiscountIncIGV, PromotionList,
            DiscountPercentF, DiscountFExIGV, DiscountFIncIGV, CreateDate, UpdateDate)
        SELECT
            @Period,
            CONVERT(char(8), o.order_date, 112),
            CONVERT(varchar(50), o.order_number),
            ROW_NUMBER() OVER (PARTITION BY o.id ORDER BY r.IsRemoved, l.line_number, l.id),
            COALESCE(NULLIF(TRIM(p.code), ''), NULLIF(TRIM(l.product_code), '')),
            NULLIF(LEFT(c.Code, CHARINDEX('-', c.Code + '-') - 1), ''),
            NULLIF(LEFT(SUBSTRING(c.Code, CHARINDEX('-', c.Code + '-') + 1, 50), 10), ''),
            NULLIF(TRIM(pf.code), ''),
            CONVERT(int, o.seller_id),
            COALESCE(NULLIF(TRIM(wl.code), ''), NULLIF(TRIM(wo.code), '')),
            CASE WHEN j.Promotions > 1 THEN 'MULTIPLE' ELSE COALESCE(pm.PromotionCode, j.PromotionCode) END,
            b.IsBonus,
            NULLIF(LEFT(TRIM(l.unit_of_measure), 20), ''),
            f.Pieces,
            l.tax_percent,
            IIF(f.Pieces = 1, q.Sold / f.ProductPieces, q.Sold),
            q.Sold * f.Pieces,
            pr.Price / f.Pieces,
            pr.Price * f.Tax / f.Pieces,
            s.Sign * l.line_total,
            s.Sign * l.line_gtotal,
            u.Cost / f.Pieces,
            u.Cost * f.Tax / f.Pieces,
            IIF(b.IsBonus = 1, 0, q.Sold * ISNULL(u.Cost, 0)),
            IIF(b.IsBonus = 1, 0, q.Sold * ISNULL(u.Cost, 0) * f.Tax),
            pr.Price * (f.Tax - 1) / f.Pieces,
            s.Sign * ISNULL(l.tax_amount, 0),
            u.Cost * (f.Tax - 1) / f.Pieces,
            IIF(b.IsBonus = 1, 0, q.Sold * ISNULL(u.Cost, 0) * (f.Tax - 1)),
            IIF(f.Pieces = 1, q.NoStock / f.ProductPieces, q.NoStock),
            q.NoStock * f.Pieces,
            ISNULL(q.NoStock * l.line_total  / NULLIF(l.quantity, 0), 0),
            ISNULL(q.NoStock * l.line_gtotal / NULLIF(l.quantity, 0), 0),
            l.discount_percent,
            s.Sign * ISNULL(l.discount_amount, 0),
            s.Sign * ISNULL(l.discount_amount, 0) * f.Tax,
            l.promotion_percent,
            s.Sign * ISNULL(l.promotion_discount, 0),
            s.Sign * ISNULL(l.promotion_discount, 0) * f.Tax,
            CASE WHEN j.Promotions > 1 AND r.IsRemoved = 0 THEN (
                SELECT d.PromotionCode, CONVERT(decimal(9, 2), d.Pct) AS [Percent], CONVERT(decimal(19, 2), s.Sign * d.Amount) AS Discount
                FROM OPENJSON(m.Metadata, '$.discounts')
                     WITH (PromotionCode varchar(50) '$.promotion_id', Pct decimal(19, 6) '$.discount_percentage', Amount decimal(19, 6) '$.value') d
                ORDER BY d.Amount DESC, d.PromotionCode
                FOR JSON PATH) END,
            o.discount_percent,
            s.Sign * l.line_total  * ISNULL(o.discount_percent, 0) / 100,
            s.Sign * l.line_gtotal * ISNULL(o.discount_percent, 0) / 100,
            l.created_at,
            l.updated_at
        FROM goal.orders o
        INNER JOIN goal.order_lines l
            ON l.order_id = o.id AND l.company_id = @CompanyId AND l.status = 'A'
        LEFT JOIN goal.products p
            ON p.id = l.product_id AND p.company_id = @CompanyId
        LEFT JOIN goal.portfolios pf
            ON pf.id = o.portfolio_id AND pf.company_id = @CompanyId
        LEFT JOIN goal.warehouses wl
            ON wl.id = l.warehouse_id AND wl.company_id = @CompanyId
        LEFT JOIN goal.warehouses wo
            ON wo.id = o.warehouse_id AND wo.company_id = @CompanyId
        LEFT JOIN #Promotions pm
            ON pm.Uuid = CONVERT(varchar(50), TRIM(l.promotion_code)) COLLATE DATABASE_DEFAULT
        CROSS APPLY (VALUES (TRIM(o.customer_code))) c (Code)
        CROSS APPLY (VALUES (IIF(l.deleted_at IS NULL, 0, 1))) r (IsRemoved)
        CROSS APPLY (VALUES (CASE WHEN r.IsRemoved = 1 THEN 0          -- la quitada no suma cantidad ni venta
                                  WHEN o.order_type = 'RETURN' THEN -1
                                  ELSE 1 END)) s (Sign)
        CROSS APPLY (VALUES (ISNULL(NULLIF(l.conversion_factor, 0), 1),
                             ISNULL(NULLIF(p.sell_product_factor, 0), 1),
                             1 + ISNULL(l.tax_percent, 0) / 100)) f (Pieces, ProductPieces, Tax)
        CROSS APPLY (VALUES (COALESCE(l.price_before_discount, l.unit_price, 0))) pr (Price)
        CROSS APPLY (VALUES (CASE WHEN l.line_type = 'BONIFICATION' OR l.discount_percent = 100
                                  THEN 1 ELSE 0 END)) b (IsBonus)
        CROSS APPLY (VALUES (s.Sign * l.quantity,
                             CASE WHEN o.order_type = 'RETURN' THEN 0
                                  WHEN r.IsRemoved = 1 THEN l.quantity
                                  WHEN l.backordered_quantity = l.original_quantity - l.quantity THEN l.backordered_quantity
                                  ELSE 0 END)) q (Sold, NoStock)
        OUTER APPLY (   -- solo la linea con venta y sin costo: el del mes o el del mes mas cercano
            SELECT TOP (1) kx.CostPiece
            FROM #Cost kx
            WHERE kx.ProductId = l.product_id AND l.line_total > 0 AND ISNULL(l.cost_price, 0) = 0
            ORDER BY ABS(DATEDIFF(MONTH, kx.MonthDate, @Ini)), kx.MonthDate DESC
        ) k
        CROSS APPLY (VALUES (COALESCE(NULLIF(l.cost_price, 0), k.CostPiece * f.Pieces, l.cost_price))) u (Cost)
        CROSS APPLY (VALUES (IIF(l.promotion_code IS NOT NULL AND ISJSON(l.line_metadata) = 1, l.line_metadata, '{}'))) m (Metadata)
        OUTER APPLY (   -- las promociones de descuento de la linea (las bonificaciones no traen discounts)
            SELECT COUNT(*) AS Promotions, MIN(d.PromotionCode) AS PromotionCode
            FROM OPENJSON(m.Metadata, '$.discounts') WITH (PromotionCode varchar(50) '$.promotion_id') d
        ) j
        WHERE o.company_id = @CompanyId
          AND o.status = 'A'
          AND o.deleted_at IS NULL
          AND ISNULL(o.is_draft, 'N') <> 'Y'
          AND o.order_type IN ('PV', 'SALE', 'RETURN')
          AND o.order_date >= @Ini
          AND o.order_date <  @Fin
          AND o.order_number IS NOT NULL
          AND (l.deleted_at IS NULL
               OR (    l.reprocess_removed_reason = 'NO_STOCK'
                   AND o.order_type <> 'RETURN'
                   AND NOT EXISTS (   -- la misma linea, creada despues y vigente: volvio a entrar en el pedido
                       SELECT 1
                       FROM goal.order_lines v
                       WHERE v.order_id = l.order_id AND v.company_id = @CompanyId AND v.status = 'A' AND v.deleted_at IS NULL
                         AND v.product_id = l.product_id AND v.line_type = l.line_type AND v.unit_of_measure = l.unit_of_measure
                         AND v.created_at > l.created_at)));
        SET @RowsAfter = @@ROWCOUNT;

        IF @ValidateGoal = 1 AND @RowsBefore >= 1000 AND @RowsAfter < @RowsBefore / 2.0
        BEGIN
            SET @Message = CONCAT(N'Goal trae ', @RowsAfter, N' lineas de pedido en ', @Period, N' y dw.Orders tenia ', @RowsBefore, N'. dw.Orders no cambio.');
            THROW 50021, @Message, 1;
        END

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
