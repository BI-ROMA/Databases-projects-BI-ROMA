/*==================================================================================================
  dw.sp_Update_Sales
  Origen : goal.sales_invoices + goal.sales_invoice_lines, solo company_id = 19, comprobantes validos
           (status = 'posted'; los 'voided' no entran) y sin deleted_at. Del pedido (order_id y
           order_line_id) salen cartera, vendedor, promocion, bonificacion y costo.
  Destino: dw.Sales, una fila por linea de comprobante. Se reemplaza el periodo completo.
  Fecha  : la del pedido (order_date), como Roma; invoice_date solo si el comprobante no tiene pedido.
  Tipo   : document_type_sunat 01 = FT, 03 = BV, 07 = NC. La nota de credito (07) resta.
  Unidad : cantidad y precio por unidad vendida, como en el pedido. Quantity = piezas;
           PriceBefDiscExIGV (unit_price) y Cost quedan por pieza.
  Montos : terminan en ExIGV (sin IGV) o IncIGV (con IGV). En la linea de factura line_subtotal es SIN
           IGV y line_total es CON IGV (al reves que en la linea de pedido).
  Costo  : la factura no trae costo: se toma el cost_price de la linea de pedido, llevado a pieza.
  Bonif. : line_type = 'BONIFICATION' en el pedido o descuento 100 -> IsBonus = 1 y costo total 0.
  Codigos: pedido = order_number, como dw.Orders;
           producto por product_code (product_id viene vacio en muchas lineas); cliente sin
           domicilio y el domicilio aparte en AddressCode (CL0009407-001 -> CL0009407 y 001); almacen
           del comprobante, si no el de la linea de pedido, si no el del pedido.
  Copias : Goal a veces emite dos veces el mismo comprobante (12/12/2026: 75 pedidos). Si dos
           comprobantes validos del mismo pedido y tipo tienen las mismas lineas (linea de pedido,
           cantidad y monto), se carga solo el primero (menor id) y se avisa cuantos se omitieron.
  Uso    :EXEC dw.sp_Update_Sales;                      -- mes actual
           EXEC dw.sp_Update_Sales @Period = '202612';
==================================================================================================*/
CREATE PROCEDURE [dw].[sp_Update_Sales]
    @Period char(6) = NULL   -- NULL = mes actual (yyyyMM)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este DW

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
    DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);
    DECLARE @Repeated int;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- Comprobantes repetidos: copia exacta de otro valido del mismo pedido y tipo (mismas
        -- lineas de pedido, cantidades y montos). Se queda el primero emitido (menor id).
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #Repeated;

        SELECT x.id
        INTO #Repeated
        FROM (
            SELECT si.id,
                   ROW_NUMBER() OVER (PARTITION BY si.order_id, si.document_type_sunat, l.Signature
                                      ORDER BY si.id) AS Rn
            FROM goal.sales_invoices si
            INNER JOIN goal.orders o
                ON o.id = si.order_id AND o.company_id = @CompanyId
            CROSS APPLY (
                SELECT HASHBYTES('SHA2_256',
                           STRING_AGG(CONVERT(varchar(max), CONCAT(il.order_line_id, ':', il.quantity, ':', il.line_subtotal)), ',')
                               WITHIN GROUP (ORDER BY il.order_line_id, il.quantity, il.line_subtotal))
                FROM goal.sales_invoice_lines il
                WHERE il.sales_invoice_id = si.id AND il.company_id = @CompanyId
                  AND il.status = 'A' AND il.deleted_at IS NULL
            ) l (Signature)
            WHERE si.company_id = @CompanyId
              AND si.status = 'posted'
              AND si.deleted_at IS NULL
              AND o.order_date >= @Ini
              AND o.order_date <  @Fin
        ) x
        WHERE x.Rn > 1;

        SET @Repeated = @@ROWCOUNT;

        BEGIN TRANSACTION;

        DELETE FROM dw.Sales WHERE Period = @Period;

        INSERT INTO dw.Sales (
            Period, DateKey, DocumentCode, OrderCode, Item, ProductCode, CustomerCode, AddressCode, PortfolioCode,
            SellerCode, WarehouseCode, PromotionCode, IsBonus, Unit, Pieces, UnitQuantity, Quantity,
            IGVPercent, DiscountPercentP, DiscountPExIGV, DiscountPIncIGV,
            DiscountPercentF, DiscountFExIGV, DiscountFIncIGV,
            PriceBefDiscExIGV, TotalSaleExIGV, TotalSaleIncIGV,
            Cost, TotalCostExIGV, TotalCostIncIGV, CreateDate, UpdateDate)
        SELECT
            @Period,
            CONVERT(char(8), d.SaleDate, 112),
            TRIM(si.document_code),
            CONVERT(varchar(50), o.order_number),
            ROW_NUMBER() OVER (PARTITION BY si.id ORDER BY il.line_number, il.id),
            COALESCE(NULLIF(TRIM(il.product_code), ''), NULLIF(TRIM(ol.product_code), '')),
            NULLIF(LEFT(c.Code, CHARINDEX('-', c.Code + '-') - 1), ''),
            NULLIF(LEFT(SUBSTRING(c.Code, CHARINDEX('-', c.Code + '-') + 1, 50), 10), ''),
            NULLIF(TRIM(pf.code), ''),
            CONVERT(int, o.seller_id),
            COALESCE(NULLIF(TRIM(wi.code), ''), NULLIF(TRIM(wl.code), ''), NULLIF(TRIM(wo.code), '')),
            NULLIF(TRIM(ol.promotion_code), ''),
            b.IsBonus,
            NULLIF(LEFT(TRIM(il.unit_of_measure), 20), ''),
            f.Pieces,
            s.Sign * il.quantity,
            s.Sign * il.quantity * f.Pieces,
            il.tax_rate,
            il.discount_percent,
            s.Sign * il.quantity * ISNULL(il.unit_price, 0) * ISNULL(il.discount_percent, 0) / 100,
            s.Sign * il.quantity * ISNULL(il.unit_price, 0) * ISNULL(il.discount_percent, 0) / 100 * (1 + ISNULL(il.tax_rate, 0) / 100),
            si.discount_percent,
            s.Sign * il.line_subtotal * ISNULL(si.discount_percent, 0) / 100,
            s.Sign * il.line_total    * ISNULL(si.discount_percent, 0) / 100,
            il.unit_price / f.Pieces,
            s.Sign * il.line_subtotal,
            s.Sign * il.line_total,
            k.CostPiece,
            CASE WHEN b.IsBonus = 1 THEN 0 ELSE s.Sign * il.quantity * f.Pieces * ISNULL(k.CostPiece, 0) END,
            CASE WHEN b.IsBonus = 1 THEN 0 ELSE s.Sign * il.quantity * f.Pieces * ISNULL(k.CostPiece, 0) * (1 + ISNULL(il.tax_rate, 0) / 100) END,
            il.created_at,
            il.updated_at
        FROM goal.sales_invoices si
        INNER JOIN goal.sales_invoice_lines il
            ON il.sales_invoice_id = si.id AND il.company_id = @CompanyId AND il.status = 'A' AND il.deleted_at IS NULL
        LEFT JOIN goal.orders o
            ON o.id = si.order_id AND o.company_id = @CompanyId
        LEFT JOIN goal.order_lines ol
            ON ol.id = il.order_line_id AND ol.company_id = @CompanyId
        LEFT JOIN goal.portfolios pf
            ON pf.id = o.portfolio_id AND pf.company_id = @CompanyId
        LEFT JOIN goal.warehouses wi
            ON wi.id = si.warehouse_id AND wi.company_id = @CompanyId
        LEFT JOIN goal.warehouses wl
            ON wl.id = ol.warehouse_id AND wl.company_id = @CompanyId
        LEFT JOIN goal.warehouses wo
            ON wo.id = o.warehouse_id AND wo.company_id = @CompanyId
        CROSS APPLY (VALUES (ISNULL(o.order_date, si.invoice_date))) d (SaleDate)
        CROSS APPLY (VALUES (COALESCE(NULLIF(TRIM(si.customer_code), ''), TRIM(o.customer_code)))) c (Code)
        CROSS APPLY (VALUES (CASE WHEN si.document_type_sunat = '07' THEN -1 ELSE 1 END)) s (Sign)
        CROSS APPLY (VALUES (ISNULL(NULLIF(il.conversion_factor, 0), 1))) f (Pieces)
        CROSS APPLY (VALUES (ol.cost_price / ISNULL(NULLIF(ol.conversion_factor, 0), 1))) k (CostPiece)
        CROSS APPLY (VALUES (CASE WHEN ol.line_type = 'BONIFICATION' OR il.discount_percent = 100
                                  THEN 1 ELSE 0 END)) b (IsBonus)
        WHERE si.company_id = @CompanyId
          AND si.status = 'posted'
          AND si.deleted_at IS NULL
          AND d.SaleDate >= @Ini
          AND d.SaleDate <  @Fin
          AND NULLIF(TRIM(si.document_code), '') IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM #Repeated r WHERE r.id = si.id);

        COMMIT TRANSACTION;

        IF @Repeated > 0
            RAISERROR('dw.Sales %s: %d comprobantes repetidos no se cargaron (copia exacta de otro del mismo pedido).',
                      10, 1, @Period, @Repeated) WITH NOWAIT;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
