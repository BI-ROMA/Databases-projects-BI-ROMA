
CREATE procedure [dw].[sp_Update_Sales] @Period char(6)

as
    BEGIN
        SET NoCount ON 
        
        --declare @Period char(6) = '202609'



        DROP TABLE IF EXISTS  #OITM, #ORDR, #INV1, #tmp1, #tmp2, #tmpdata, #result, #TmpInv, 
                                                #TmpOrders, #Tmpdev1, #Tmpdev2, #datadev, #sub_region_costs



        DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
        DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);
        --SELECT @Ini, @Fin
		

        /*ITEMS TABLE*/
        SELECT *
        INTO #OITM
        FROM sap.OITM



        /*ORDERS TABLE*/
        SELECT 
            TaxDate,
            Docentry 
        INTO #ORDR
        FROM sap.v_ORDR
        WHERE TaxDate >= @Ini AND TaxDate <  @Fin; 

        CREATE INDEX #idx_ORDR ON #ORDR(DocEntry)


        
        /*SUB_REGION_COSTS TABLE*/
        SELECT 
                itemcode,           
                whscode, 
                date_for,
                MAX(current_cost) AS current_cost
        INTO #sub_region_costs
        FROM sap.gProc_vw_sub_region_costs
        WHERE date_for >= @Ini AND date_for <  @Fin
        GROUP BY itemcode, whscode, date_for;

        CREATE INDEX #idx_sub_region_costs ON #sub_region_costs(itemcode, date_for, whscode)

        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------

        /*INVOICES TABLE WITH ORDER DATE*/
        SELECT 
            b.DocEntry,
            b.BaseEntry,
            b.WhsCode,
            b.ItemCode,
            b.Dscription,
            b.LineNum,
            b.LineTotal,
            b.GTotal,
            b.Quantity,
            b.vatprcnt,
            b.pricebefdi,
            b.U_BKS_Boni,
            b.U_BKS_CodProm,
            b.DiscPrcnt,
            b.price,
            b.BaseType,
            b.unitMsr,
            CONVERT(DATE, c.TaxDate) Taxdate
        INTO #INV1
        FROM sap.v_INV1 b
        INNER JOIN #ORDR c ON b.BaseEntry = c.DocEntry
        AND c.TaxDate >= @Ini AND c.TaxDate < @Fin        
       
        CREATE INDEX idx_#INV1 ON #INV1(DocEntry, TaxDate);

        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------    
        
        SELECT 
            a.CardCode, isnull(a.U_BKS_DOMICILIO, '001') CodDom, a.DocEntry, b.BaseEntry, b.WhsCode, b.ItemCode, c.SWW, b.Dscription, 'V' TypeSale, a.U_BKP_CODMESA, 
            c.CardCode SupplierCode, c.U_BKS_CTACONTABLE CategoryCode, a.SlpCode, SUBSTRING(a.U_BKP_CANAL, 5, 2) codcanal, b.TaxDate, b.LineTotal, b.GTotal,
            b.unitMsr, b.Quantity, CASE isnull(b.U_BKS_Boni, 'N') WHEN 'N' THEN 'N' ELSE 'Y' END PromotionFlag, b.VatPrcnt, b.PriceBefDi, 
            b.U_BKS_CodProm, b.Price, a.GroupNum, a.U_BPV_SERI Series, a.U_BPV_NCON2 Number, (CASE WHEN b.DiscPrcnt = 100 THEN 'B' ELSE 'P' END) BonusFlag, 
            b.DiscPrcnt DiscPrcntP, 
            ((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi) DiscPLineTotal, 
            ((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi*((b.VatPrcnt/100)+1)) DiscPGTotal, 
            a.DiscPrcnt DiscPrcntF, 
            (b.LineTotal * a.DiscPrcnt/100) DiscFLineTotal, 
            (b.GTotal * a.DiscPrcnt/100) DiscFGTotal,
            a.U_BKP_TIPO, SUBSTRING(a.U_BKP_CANAL, 3, 2) TerritoryCode, b.LineNum, a.Address, a.U_BKP_PEDNEXTEL, a.NumAtCard, a.U_BKS_EM
        INTO #tmp1
        FROM sap.v_OINV a
        INNER JOIN #INV1 b ON a.DocEntry = b.DocEntry AND b.Quantity > 0 AND b.BaseType = 17
        INNER JOIN #OITM c ON b.ItemCode = c.ItemCode
        

        
        SELECT 
            a.CardCode, isnull(a.U_BKS_DOMICILIO, '001') CodDom, a.DocEntry, b.BaseEntry, b.WhsCode, b.ItemCode, c.SWW, b.Dscription, 'V' TypeSale, a.U_BKP_CODMESA, 
            c.CardCode SupplierCode, c.U_BKS_CTACONTABLE CategoryCode, a.SlpCode, SUBSTRING(a.U_BKP_CANAL, 5, 2) codcanal, a.TaxDate, b.LineTotal, b.GTotal,
            b.unitMsr, b.Quantity, CASE isnull(b.U_BKS_Boni, 'N') WHEN 'N' THEN 'N' ELSE 'Y' END PromotionFlag, b.VatPrcnt, b.PriceBefDi, 
            b.U_BKS_CodProm, b.price Price, a.GroupNum, a.U_BPV_SERI Series, a.U_BPV_NCON2 Number, (CASE WHEN b.DiscPrcnt = 100 THEN 'B' ELSE 'P' END) BonusFlag, 
            b.DiscPrcnt DiscPrcntP, 
            ((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi) DiscPLineTotal, 
            ((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi*((b.VatPrcnt/100)+1)) DiscPGTotal,
            a.DiscPrcnt DiscPrcntF, 
            (b.LineTotal * a.DiscPrcnt/100) DiscFLineTotal, 
            (b.GTotal * a.DiscPrcnt/100) DiscFGTotal,
            a.U_BKP_TIPO, SUBSTRING(a.U_BKP_CANAL, 3, 2) TerritoryCode, b.LineNum, a.Address, a.U_BKP_PEDNEXTEL, a.NumAtCard, a.U_BKS_EM
        INTO #tmp2
        FROM sap.v_OINV a
        INNER JOIN #INV1 b ON a.DocEntry = b.DocEntry AND a.TaxDate >= @Ini AND a.TaxDate < @Fin AND b.Quantity > 0 AND b.BaseType = -1
        INNER JOIN #OITM c ON b.ItemCode = c.ItemCode


        /*UNION TWO TABLES*/
        INSERT INTO #tmp1
        SELECT * FROM #tmp2
                


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------     
        /*CALCULATE COST*/
        SELECT 
            a.*,
            isnull(b.current_cost, 0) Cost,
            a.Quantity*isnull(b.current_cost, 0) LineTotalCost,
            a.Quantity*isnull(b.current_cost, 0)*(1+a.VatPrcnt/100) GTotalCost
        into #tmpdata 
        from #tmp1 a
        LEFT JOIN #sub_region_costs b ON a.ItemCode = b.ItemCode AND a.taxdate = b.date_for and a.WhsCode = b.whscode

        
        update #tmpdata set LineTotalCost = 0, GTotalCost = 0 where BonusFlag = 'B'
        


        /*UPDATE DISCOUNT IN HEAD LEVEL*/
        UPDATE #tmpdata
            SET 
                LineTotal = LineTotal*(100-DiscPrcntF)/100,
                GTotal = GTotal*(100-DiscPrcntF)/100
        where DiscPrcntF > 0 
        
        

        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------   
        /*INSERT IN #RESULT TEMPORAL TABLE*/
        SELECT 
            TypeSale, (CASE WHEN LEFT(Series, 1) = 'B' THEN 'BV' ELSE 'FT' END) TypeDocSale, U_BKP_CODMESA, SupplierCode,
            CategoryCode, ItemCode, TaxDate, TerritoryCode, CardCode, CodDom, SlpCode, GroupNum, codcanal, U_BKP_TIPO,
            LineTotal, GTotal, Quantity, LineNum, BonusFlag, DocEntry, WhsCode, Address, PriceBefDi, VatPrcnt, U_BKS_CodProm, 
            DiscPrcntP, DiscPLineTotal, DiscPGTotal, DiscPrcntF, DiscFLineTotal, DiscFGTotal, Price, Cost, LineTotalCost, GTotalCost, 
            U_BKP_PEDNEXTEL, NumAtCard, U_BKS_EM
        INTO #result
        FROM #tmpdata 

        


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------   
        Select distinct docentry into #TmpInv From #tmpdata
        create index idx_tmpinv on #TmpInv(docentry)


        Select distinct y.TrgetEntry as DocEntry, x.TaxDate 
        into #TmpOrders From #ordr x, sap.v_RDR1 y 
        Where x.docentry=y.DocEntry and x.TaxDate >= @Ini AND x.TaxDate < @Fin	
        create index idx_TmpOrdersers on #TmpOrders(docentry)




        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------     

        SELECT
            a.CardCode, ISNULL(a.U_BKS_DOMICILIO, '001') CodDom, a.DocEntry, b.BaseEntry, b.WhsCode, b.ItemCode, d.SWW, b.Dscription, 'D' TypeSale, c.U_BKP_CODMESA,
            d.CardCode SupplierCode, d.U_BKS_CTACONTABLE CategoryCode, c.SlpCode, SUBSTRING(c.U_BKP_CANAL, 5, 2) codcanal, ISNULL(e.TaxDate, c.TaxDate) as TaxDate, b.LineTotal, b.GTotal,
            b.unitMsr, b.Quantity, (case isnull(b.U_BKS_boni,'N')  when 'N' then 'N' else 'Y' end) as PromotionFlag,
            b.VatPrcnt, b.PriceBefDi, b.U_BKS_CodProm, b.Price, a.GroupNum, (case when b.discPrcnt = 100 then 'B' else 'P' end) BonusFlag,
            b.DiscPrcnt DiscPrcntP, 
            (((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi)*-1) DiscPLineTotal, 
            (((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi*((b.VatPrcnt/100)+1))*-1) DiscPGTotal,
            a.DiscPrcnt DiscPrcntF, 
            ((b.LineTotal * a.DiscPrcnt/100)*-1) DiscFLineTotal, 
            ((b.GTotal * a.DiscPrcnt/100)*-1) DiscFGTotal,
            a.U_BKP_TIPO, SUBSTRING(c.U_BKP_CANAL, 3, 2) TerritoryCode, b.LineNum, a.Address, a.U_BKP_PEDNEXTEL, a.NumAtCard, a.U_BKS_EM
        INTO #tmpdev1
        FROM sap.v_ORIN a 
        INNER JOIN sap.v_RIN1 b ON a.docentry = b.docentry
        INNER JOIN sap.v_OINV c ON b.baseentry = c.DocEntry and c.TaxDate >= @Ini AND c.TaxDate < @Fin 
        INNER JOIN #OITM d ON b.ItemCode = d.ItemCode
        INNER JOIN #TmpOrders e ON e.DocEntry = c.DocEntry
        WHERE EXISTS (SELECT 1 FROM #TmpInv f WHERE f.DocEntry = c.DocEntry)
       


        SELECT 
            a.CardCode, ISNULL(a.U_BKS_DOMICILIO, '001') CodDom, a.DocEntry, b.BaseEntry,b.WhsCode, b.ItemCode, d.SWW, b.Dscription, 'D' TypeSale, c.U_BKP_CODMESA,
            d.CardCode SupplierCode, d.U_BKS_CTACONTABLE CategoryCode, c.SlpCode, SUBSTRING(c.U_BKP_CANAL, 5, 2) codcanal, c.TaxDate, b.LineTotal, b.GTotal,
            b.unitMsr, b.Quantity, (case isnull(b.U_BKS_boni,'N')  when 'N' then 'N' else 'Y' end) as PromotionFlag,
            b.VatPrcnt, b.PriceBefDi, b.U_BKS_CodProm, b.Price, a.GroupNum, (case when b.discPrcnt = 100 then 'B' else 'P' end) BonusFlag,
            b.DiscPrcnt DiscPrcntP,
            (((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi)*-1) DiscPLineTotal, 
            (((b.DiscPrcnt/100)*b.Quantity*b.PriceBefDi*((b.VatPrcnt/100)+1))*-1) DiscPGTotal,
            a.DiscPrcnt DiscPrcntF, 
            ((b.LineTotal * a.DiscPrcnt/100)*-1) DiscFLineTotal, 
            ((b.GTotal * a.DiscPrcnt/100)*-1) DiscFGTotal,
            a.U_BKP_TIPO, SUBSTRING(c.U_BKP_CANAL, 3, 2) TerritoryCode, b.LineNum, a.Address, a.U_BKP_PEDNEXTEL, a.NumAtCard, a.U_BKS_EM
        INTO #tmpdev2
        FROM sap.v_ORIN a
        INNER JOIN sap.v_RIN1 b ON a.DocEntry = b.DocEntry
        INNER JOIN sap.v_OINV c ON b.BaseEntry =  c.DocEntry and c.TaxDate >= @Ini AND c.TaxDate < @Fin
        INNER JOIN #OITM d ON b.ItemCode = d.ItemCode
        WHERE EXISTS (SELECT 1 FROM #TmpInv e WHERE e.DocEntry = c.DocEntry)

        

        /*UNION TWO TABLES*/
        INSERT INTO #tmpdev1
        SELECT * FROM #tmpdev2 a where not exists (select 1 from #tmpdev1 b where b.docentry = a.docentry)

        /*********************************************************************************************************************************************************************/    
        /*CALCULATE COST*/
        
        SELECT 
            a.*,
            isnull(b.current_cost, 0) Cost,
            a.Quantity/**a.NumPerMsr*/*isnull(b.current_cost, 0) LineTotalCost,
            a.Quantity/**a.NumPerMsr*/*isnull(b.current_cost, 0)*(1+a.VatPrcnt/100) GTotalCost
        into #datadev
        from #tmpdev1 a
        LEFT JOIN #sub_region_costs b ON a.ItemCode = b.ItemCode AND a.taxdate = b.date_for and a.WhsCode = b.whscode
 
        update #datadev set LineTotalCost = 0, GTotalCost = 0 where BonusFlag = 'B'



        /*UPDATE DISCOUNT IN HEAD LEVEL*/
        UPDATE #datadev
            SET 
                LineTotal = LineTotal*(100-DiscPrcntF)/100,
                GTotal = GTotal*(100-DiscPrcntF)/100
        where abs(DiscPrcntF) > 0

        /*********************************************************************************************************************************************************************/    
        /*INSERT IN #RESULT TEMPORAL TABLE*/
        INSERT INTO #result
        SELECT
            TypeSale, 'NC' TypeDocSale, U_BKP_CODMESA, SupplierCode, CategoryCode, ItemCode, TaxDate, TerritoryCode,
            CardCode, CodDom, SlpCode, GroupNum, codcanal, null, (LineTotal*-1) LineTotal, (GTotal*-1) GTotal, 
            (Quantity*-1) Quantity, LineNum, BonusFlag, DocEntry, WhsCode, Address, PriceBefDi, VatPrcnt, U_BKS_CodProm, 
            DiscPrcntP, DiscPLineTotal, DiscPGTotal, DiscPrcntF, DiscFLineTotal, DiscFGTotal, Price, Cost, (LineTotalCost*-1) LineTotalCost, (GTotalCost*-1) GTotalCost, 
	        U_BKP_PEDNEXTEL, NumAtCard, U_BKS_EM
        FROM #datadev
        --select TypeSale, sum(gtotal) from #result group by TypeSale
        /*********************************************************************************************************************************************************************/    
        
        delete from #Result where itemcode like '%percep%'
        --select * from #result where day(taxdate)=Day(Getdate())
        /*
        If convert(char(6), Getdate(), 112) = @Period
        Begin
            delete from #Result Where day(taxdate)=Day(Getdate())
        End
        */
        --actualizar 
        /*
        update a set a.SlpCode = b.usr_pk 
        from #Result a
        inner join roma_productiva.gProc.vw_tbl_pedido b on a.U_BKP_PEDNEXTEL = b.ped_pk
        where a.SlpCode <> b.usr_pk
        */
        /*********************************************************************************************************************************************************************/    
 

        delete from dw.REPORTE_VENTAS where TaxDate >= @Ini AND TaxDate < @Fin

        insert into dw.REPORTE_VENTAS
        select @Period,* from #result



        DROP TABLE IF EXISTS  #OITM, #ORDR, #INV1, #tmp1, #tmp2, #tmpdata, #result, #TmpInv, 
                                                #TmpOrders, #Tmpdev1, #Tmpdev2, #datadev, #sub_region_costs


    END

GO

