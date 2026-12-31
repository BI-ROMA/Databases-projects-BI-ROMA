/*==================================================================================================
  dbo.sp_Update_Fact_Orders
  Origen  : DW_PRT.dw.Orders (lineas de pedido), periodo completo
  Requiere: dimensiones del dia ya cargadas (sp_Update_AllDimensions). Este SP refresca antes
            DimDates (hasta hoy) y DimOrders del periodo.
  Reglas  : - Cartera = la del pedido. Mesa, equipo, canal, supervisor y jefe de venta salen de
              DimHistoryPortfolios del periodo; si la cartera no tiene foto, de DimPortfolios/DimTeams.
            - Vendedor = el del pedido. Vacio o el generico de Goal ("-Ningun empleado del
              departamento de ventas-") -> SIN VENDEDOR (SellerCode = -1); no encontrado -> 0.
            - Territorio = el de la mesa de la linea (DimTeams.IdTerritory); sin mesa -> 0.
            - Cliente = la fila de DimCustomers de su direccion (CustomerCode + AddressCode del dw);
              si esa direccion no esta, la fila activa de menor codigo (la 001).
            - El giro y el ubigeo salen del cliente (DimCustomers); el cubo ve el giro por
              cube.DimCustomers (la vista del hecho no lo lleva). Tipo de venta: 1 = cliente
              'Interno' (VTAOFIC), 2 = externo (VTATOPE), 0 = cliente no encontrado.
            - Almacen: el que trae la linea o la cabecera del pedido; si no, el principal de la sede de la mesa
              (DimBranches.IdWarehouse).
            - Unidad: IdUnit = unidad de la linea (unit_of_measure) cruzada por codigo con DimUnits;
              si no cruza, 0 'SIN UNIDAD'.
            - Todo cruce que no encuentra su fila va a 0: no se pierde ninguna linea.
            - Bonificacion: peso en 0, como Roma. IsPromotion = la linea trae promocion o es bonificacion.
            - Promocion: por su codigo (PromotionCode). La linea con varias va a 'PROMOCIONES MULTIPLES'
              (codigo 'MULTIPLE') y PromotionList guarda cada una con su porcentaje y su descuento.
            - Cajas, piezas, precios, impuesto, descuentos, falta de stock y costo vienen calculados de
              dw.Orders (las reglas estan en dw.sp_Update_Orders). La linea quitada por falta de stock
              tiene cantidad y venta 0: solo lleva su precio y lo que falto (UnitMaxNoStock,
              UnitMinNoStock y NoStock*).
            - No se copia la "correccion de margen negativo" de Roma.
  Uso     : EXEC dbo.sp_Update_Fact_Orders;                      -- mes actual
            EXEC dbo.sp_Update_Fact_Orders @Period = '202612';
            Si dw no tiene filas para el periodo, avisa y no borra nada (como Roma).
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_Fact_Orders]
    @Period char(6) = NULL   -- NULL = mes actual (yyyyMM)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @DkIni int = CONVERT(int, @Period + '01'),
            @DkFin int = CONVERT(int, CONVERT(char(8), DATEADD(MONTH, 1, CONVERT(date, @Period + '01', 112)), 112));

    ----------------------------------------------------------------------------------------
    -- PASO 1: sin datos en el origen no se borra el periodo ya cargado
    ----------------------------------------------------------------------------------------
    IF NOT EXISTS (SELECT 1 FROM DW_PRT.dw.Orders a WHERE a.Period = @Period)
    BEGIN
        RAISERROR('DW_PRT.dw.Orders no tiene datos para el periodo %s. Fact_Orders no se modifico.', 10, 1, @Period) WITH NOWAIT;
        RETURN;
    END

    ----------------------------------------------------------------------------------------
    -- PASO 2: dimensiones que dependen del periodo (cada SP con su propia transaccion)
    ----------------------------------------------------------------------------------------
    EXEC dbo.sp_Update_DimDates @Forzar = 1;   -- DimDates solo llega hasta hoy
    EXEC dbo.sp_Update_DimOrders @Period = @Period;

    BEGIN TRY

        DECLARE @IdNoSeller smallint = (SELECT IdSeller FROM dbo.DimSellers WHERE SellerCode = -1);

        IF @IdNoSeller IS NULL
            THROW 50010, 'DimSellers no tiene la fila SIN VENDEDOR (SellerCode = -1). Ejecutar sp_Update_DimSellers.', 1;

        ----------------------------------------------------------------------------------------
        -- PASO 3: armar el hecho con los Ids de las dimensiones
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #Fact;

        SELECT
            CONVERT(int, a.DateKey)                                          AS DateKey,
            a.Period,
            ISNULL(p.IdPortfolio, 0)                                         AS IdPortfolio,
            ISNULL(t.IdTeam, 0)                                              AS IdTeam,
            ISNULL(t.IdTeamGroup, 0)                                         AS IdTeamGroup,
            ISNULL(t.IdTerritory, 0)                                         AS IdTerritory,
            ISNULL(COALESCE(h.IdChannel, p.IdChannel), 0)                    AS IdChannel,
            ISNULL(pr.IdSupplier, 0)                                         AS IdSupplier,
            ISNULL(pr.IdClassification, 0)                                   AS IdClassification,
            ISNULL(pr.IdProduct, 0)                                          AS IdProduct,
            ISNULL(pm.IdPromotion, 0)                                        AS IdPromotion,
            ISNULL(c.IdCustomer, 0)                                          AS IdCustomer,
            ISNULL(c.IdBusinessType, 0)                                      AS IdBusinessType,
            ISNULL(c.IdUbigeo, 0)                                            AS IdUbigeo,
            CASE WHEN a.SellerCode IS NULL
                   OR s.SellerName LIKE '%Ning_n empleado del departamento de ventas%' THEN @IdNoSeller
                 ELSE ISNULL(s.IdSeller, 0) END                              AS IdSeller,
            ISNULL(COALESCE(h.IdSupervisor, t.IdSupervisor), 0)              AS IdSupervisor,
            ISNULL(COALESCE(h.IdSalesHead, v.IdSalesHead), 0)                AS IdSalesHead,
            CASE WHEN ISNULL(c.IdCustomer, 0) = 0 THEN 0
                 WHEN c.CustomerType = 'Interno' THEN 1
                 ELSE 2 END                                                  AS IdSaleType,
            ISNULL(d.IdOrder, 0)                                              AS IdOrder,
            COALESCE(w.IdWarehouse, br.IdWarehouse, 0)                       AS IdWarehouse,
            a.IsBonus,
            CASE WHEN a.IsBonus = 1 OR NULLIF(a.PromotionCode, '') IS NOT NULL THEN 1 ELSE 0 END AS IsPromotion,
            a.Item,
            ISNULL(un.IdUnit, 0)                                             AS IdUnit,
            CONVERT(int, a.Pieces)                                           AS Pieces,
            a.UnitMaxQuantity,
            a.UnitMinQuantity,
            a.UnitMaxPriceWithoutIGV,
            a.UnitMaxPriceWithIGV,
            a.UnitMinPriceWithoutIGV,
            a.UnitMinPriceWithIGV,
            a.TotalSaleWithoutIGV,
            a.TaxPercent,
            a.TaxAmount,
            a.TotalSaleWithIGV,
            a.Cost,
            a.TotalCostWithoutIGV,
            a.TotalCostWithIGV,
            CASE WHEN a.IsBonus = 1 THEN 0 ELSE a.UnitMinQuantity * pr.Weight END AS Weight,
            a.UnitMaxNoStock,
            a.UnitMinNoStock,
            a.NoStockWithoutIGV,
            a.NoStockWithIGV,
            a.DiscountPercentP,
            a.DiscountPWithoutIGV,
            a.DiscountPWithIGV,
            a.PromotionPercent,
            a.PromotionDiscountWithoutIGV,
            a.PromotionDiscountWithIGV,
            a.PromotionList,
            a.DiscountPercentF,
            a.DiscountFWithoutIGV,
            a.DiscountFWithIGV,
            a.CreateDate,
            a.UpdateDate,
            a.PromotionCode                                                  -- solo para el resumen del PASO 5
        INTO #Fact
        FROM DW_PRT.dw.Orders a
        LEFT JOIN dbo.DimOrders d
            ON d.OrderCode = a.OrderCode COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimPortfolios p
            ON p.PortfolioCode = a.PortfolioCode COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimHistoryPortfolios h
            ON h.Period = @Period AND h.IdPortfolio = p.IdPortfolio
        LEFT JOIN dbo.DimTeams t
            ON t.IdTeam = COALESCE(h.IdTeam, p.IdTeam)
        LEFT JOIN dbo.DimSupervisors v
            ON v.IdSupervisor = t.IdSupervisor
        LEFT JOIN dbo.DimBranches br
            ON br.IdBranch = t.IdBranch
        LEFT JOIN dbo.DimSellers s
            ON s.SellerCode = a.SellerCode
        OUTER APPLY (   -- la fila de la direccion; si no esta, la activa de menor codigo (la 001)
            SELECT TOP (1) cx.IdCustomer, cx.IdBusinessType, cx.IdUbigeo, cx.CustomerType
            FROM dbo.DimCustomers cx
            WHERE cx.CustomerCode = a.CustomerCode COLLATE DATABASE_DEFAULT
            ORDER BY CASE WHEN cx.AddressCode = a.AddressCode COLLATE DATABASE_DEFAULT THEN 0 ELSE 1 END,
                     CASE WHEN cx.IsActive = 'A' THEN 0 ELSE 1 END,
                     cx.AddressCode
        ) c
        LEFT JOIN dbo.DimProducts pr
            ON pr.ProductCode = a.ProductCode COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimPromotions pm
            ON pm.PromotionCode = a.PromotionCode COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimWarehouses w
            ON w.WarehouseCode = a.WarehouseCode COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimUnits un
            ON un.UnitCode = a.Unit COLLATE DATABASE_DEFAULT
        WHERE a.Period = @Period;

        ----------------------------------------------------------------------------------------
        -- PASO 4: reemplazar el periodo completo
        ----------------------------------------------------------------------------------------
        BEGIN TRANSACTION;

        DELETE FROM dbo.Fact_Orders WHERE DateKey >= @DkIni AND DateKey < @DkFin;

        INSERT INTO dbo.Fact_Orders (
            DateKey, Period, IdPortfolio, IdTeam, IdTeamGroup, IdTerritory, IdChannel, IdSupplier,
            IdClassification, IdProduct, IdPromotion, IdCustomer, IdBusinessType, IdUbigeo, IdSeller,
            IdSupervisor, IdSalesHead,
            IdSaleType, IdOrder, IdWarehouse, IsBonus, IsPromotion, Item, IdUnit, Pieces, UnitMaxQuantity, UnitMinQuantity,
            UnitMaxPriceWithoutIGV, UnitMaxPriceWithIGV, UnitMinPriceWithoutIGV, UnitMinPriceWithIGV,
            TotalSaleWithoutIGV, TaxPercent, TaxAmount, TotalSaleWithIGV,
            Cost, TotalCostWithoutIGV, TotalCostWithIGV, Weight,
            UnitMaxNoStock, UnitMinNoStock, NoStockWithoutIGV, NoStockWithIGV,
            DiscountPercentP, DiscountPWithoutIGV, DiscountPWithIGV,
            PromotionPercent, PromotionDiscountWithoutIGV, PromotionDiscountWithIGV, PromotionList,
            DiscountPercentF, DiscountFWithoutIGV, DiscountFWithIGV, CreateDate, UpdateDate)
        SELECT
            DateKey, Period, IdPortfolio, IdTeam, IdTeamGroup, IdTerritory, IdChannel, IdSupplier,
            IdClassification, IdProduct, IdPromotion, IdCustomer, IdBusinessType, IdUbigeo, IdSeller,
            IdSupervisor, IdSalesHead,
            IdSaleType, IdOrder, IdWarehouse, IsBonus, IsPromotion, Item, IdUnit, Pieces, UnitMaxQuantity, UnitMinQuantity,
            UnitMaxPriceWithoutIGV, UnitMaxPriceWithIGV, UnitMinPriceWithoutIGV, UnitMinPriceWithIGV,
            TotalSaleWithoutIGV, TaxPercent, TaxAmount, TotalSaleWithIGV,
            Cost, TotalCostWithoutIGV, TotalCostWithIGV, Weight,
            UnitMaxNoStock, UnitMinNoStock, NoStockWithoutIGV, NoStockWithIGV,
            DiscountPercentP, DiscountPWithoutIGV, DiscountPWithIGV,
            PromotionPercent, PromotionDiscountWithoutIGV, PromotionDiscountWithIGV, PromotionList,
            DiscountPercentF, DiscountFWithoutIGV, DiscountFWithIGV, CreateDate, UpdateDate
        FROM #Fact;

        COMMIT TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 5: resumen para el log del job (lineas que no encontraron su dimension)
        ----------------------------------------------------------------------------------------
        DECLARE @Rows int, @NoProduct int, @NoCustomer int, @NoPortfolio int, @NoSeller int, @NoWarehouse int,
                @NoTerritory int, @NoUbigeo int, @NoPromotion int;

        SELECT @Rows        = COUNT(*),
               @NoProduct   = SUM(CASE WHEN IdProduct   = 0 THEN 1 ELSE 0 END),
               @NoCustomer  = SUM(CASE WHEN IdCustomer  = 0 THEN 1 ELSE 0 END),
               @NoPortfolio = SUM(CASE WHEN IdPortfolio = 0 THEN 1 ELSE 0 END),
               @NoSeller    = SUM(CASE WHEN IdSeller    = 0 THEN 1 ELSE 0 END),
               @NoWarehouse = SUM(CASE WHEN IdWarehouse = 0 THEN 1 ELSE 0 END),
               @NoTerritory = SUM(CASE WHEN IdTerritory = 0 THEN 1 ELSE 0 END),
               @NoUbigeo    = SUM(CASE WHEN IdUbigeo    = 0 THEN 1 ELSE 0 END),
               @NoPromotion = SUM(CASE WHEN IdPromotion = 0 AND PromotionCode IS NOT NULL THEN 1 ELSE 0 END)
        FROM #Fact;

        RAISERROR('Fact_Orders %s: %d lineas. En 0 -> producto %d, cliente %d, cartera %d, vendedor %d, almacen %d, territorio %d, ubigeo %d, promocion %d.',
                  10, 1, @Period, @Rows, @NoProduct, @NoCustomer, @NoPortfolio, @NoSeller, @NoWarehouse,
                  @NoTerritory, @NoUbigeo, @NoPromotion) WITH NOWAIT;

        DROP TABLE IF EXISTS #Fact;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
