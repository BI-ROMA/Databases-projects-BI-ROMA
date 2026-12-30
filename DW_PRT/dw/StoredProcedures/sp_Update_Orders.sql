/*==================================================================================================
  dw.sp_Update_Orders
  Origen : goal.orders + goal.order_lines, solo company_id = 19, status = 'A' y sin deleted_at
  Destino: dw.Orders, una fila por linea de pedido. Se reemplaza el periodo completo, porque los
           pedidos cambian de estado.
  Filtro : order_date dentro del periodo. Tipos PV y SALE suman, RETURN resta; Q (cotizacion) y los
           borradores (is_draft = 'Y') no entran. Entran todos los estados, tambien los anulados:
           el estado va en Datamart_Pretoria.DimOrders.
  Unidad : Goal trae cantidad, precio y costo por unidad vendida (caja, paquete o pieza).
           UnitQuantity = cantidad vendida; Pieces = conversion_factor; Quantity = piezas.
           PriceBeforeDiscount y Cost quedan por pieza.
  Montos : TotalSaleWithoutIGV = line_total y TotalSaleWithIGV = line_gtotal (asi vienen del pedido).
           El descuento de cabecera (DiscountF) se informa prorrateado: Goal no lo resta del total.
  Bonif. : line_type = 'BONIFICATION' o descuento 100 -> IsBonus = 1 y costo total 0, como Roma.
  Codigos: pedido = order_number (200000537), el mismo codigo de Datamart_Pretoria.DimOrders;
           cliente sin domicilio (CL0009407-001 -> CL0009407) y el domicilio aparte en AddressCode
           (001); almacen de la linea o, si no viene, el de la cabecera. Item = numero de linea unico dentro del pedido (Goal repite line_number).
  Uso    : EXEC dw.sp_Update_Orders;                      -- mes actual
           EXEC dw.sp_Update_Orders @Period = '202612';
==================================================================================================*/
CREATE PROCEDURE [dw].[sp_Update_Orders]
    @Period char(6) = NULL   -- NULL = mes actual (yyyyMM)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este DW

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
    DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);

    BEGIN TRY

        BEGIN TRANSACTION;

        DELETE FROM dw.Orders WHERE Period = @Period;

        INSERT INTO dw.Orders (
            Period, DateKey, OrderCode, Item, ProductCode, CustomerCode, AddressCode, PortfolioCode, SellerCode,
            WarehouseCode, PromotionCode, IsBonus, Unit, Pieces, UnitQuantity, Quantity, IGVPercent,
            DiscountPercentP, DiscountPWithoutIGV, DiscountPWithIGV,
            DiscountPercentF, DiscountFWithoutIGV, DiscountFWithIGV,
            PriceBeforeDiscount, TotalSaleWithoutIGV, TotalSaleWithIGV,
            Cost, TotalCostWithoutIGV, TotalCostWithIGV, CreateDate, UpdateDate)
        SELECT
            @Period,
            CONVERT(char(8), o.order_date, 112),
            CONVERT(varchar(50), o.order_number),
            ROW_NUMBER() OVER (PARTITION BY o.id ORDER BY l.line_number, l.id),
            COALESCE(NULLIF(TRIM(p.code), ''), NULLIF(TRIM(l.product_code), '')),
            NULLIF(LEFT(c.Code, CHARINDEX('-', c.Code + '-') - 1), ''),
            NULLIF(LEFT(SUBSTRING(c.Code, CHARINDEX('-', c.Code + '-') + 1, 50), 10), ''),
            NULLIF(TRIM(pf.code), ''),
            CONVERT(int, o.seller_id),
            COALESCE(NULLIF(TRIM(wl.code), ''), NULLIF(TRIM(wo.code), '')),
            NULLIF(TRIM(l.promotion_code), ''),
            b.IsBonus,
            NULLIF(LEFT(TRIM(l.unit_of_measure), 20), ''),
            f.Pieces,
            s.Sign * l.quantity,
            s.Sign * l.quantity * f.Pieces,
            l.tax_rate,
            l.discount_percent,
            s.Sign * l.quantity * pr.Price * ISNULL(l.discount_percent, 0) / 100,
            s.Sign * l.quantity * pr.Price * ISNULL(l.discount_percent, 0) / 100 * (1 + ISNULL(l.tax_rate, 0) / 100),
            o.discount_percent,
            s.Sign * l.line_total  * ISNULL(o.discount_percent, 0) / 100,
            s.Sign * l.line_gtotal * ISNULL(o.discount_percent, 0) / 100,
            pr.Price / f.Pieces,
            s.Sign * l.line_total,
            s.Sign * l.line_gtotal,
            l.cost_price / f.Pieces,
            CASE WHEN b.IsBonus = 1 THEN 0 ELSE s.Sign * l.quantity * ISNULL(l.cost_price, 0) END,
            CASE WHEN b.IsBonus = 1 THEN 0 ELSE s.Sign * l.quantity * ISNULL(l.cost_price, 0) * (1 + ISNULL(l.tax_rate, 0) / 100) END,
            l.created_at,
            l.updated_at
        FROM goal.orders o
        INNER JOIN goal.order_lines l
            ON l.order_id = o.id AND l.company_id = @CompanyId AND l.status = 'A' AND l.deleted_at IS NULL
        LEFT JOIN goal.products p
            ON p.id = l.product_id AND p.company_id = @CompanyId
        LEFT JOIN goal.portfolios pf
            ON pf.id = o.portfolio_id AND pf.company_id = @CompanyId
        LEFT JOIN goal.warehouses wl
            ON wl.id = l.warehouse_id AND wl.company_id = @CompanyId
        LEFT JOIN goal.warehouses wo
            ON wo.id = o.warehouse_id AND wo.company_id = @CompanyId
        CROSS APPLY (VALUES (TRIM(o.customer_code))) c (Code)
        CROSS APPLY (VALUES (CASE WHEN o.order_type = 'RETURN' THEN -1 ELSE 1 END)) s (Sign)
        CROSS APPLY (VALUES (ISNULL(NULLIF(l.conversion_factor, 0), 1))) f (Pieces)
        CROSS APPLY (VALUES (COALESCE(l.price_before_discount, l.unit_price, 0))) pr (Price)
        CROSS APPLY (VALUES (CASE WHEN l.line_type = 'BONIFICATION' OR l.discount_percent = 100
                                  THEN 1 ELSE 0 END)) b (IsBonus)
        WHERE o.company_id = @CompanyId
          AND o.status = 'A'
          AND o.deleted_at IS NULL
          AND ISNULL(o.is_draft, 'N') <> 'Y'
          AND o.order_type IN ('PV', 'SALE', 'RETURN')
          AND o.order_date >= @Ini
          AND o.order_date <  @Fin
          AND o.order_number IS NOT NULL;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
