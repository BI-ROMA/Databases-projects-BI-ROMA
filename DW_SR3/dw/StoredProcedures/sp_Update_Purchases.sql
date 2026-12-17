CREATE procedure [dw].[sp_Update_Purchases] @period char(6)
as
begin


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --declare @period char(6) = 202609
        DROP TABLE IF EXISTS #sub_region_costs, #reporteCompras

        DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
        DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);



        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        select
            convert(char(8), a.TaxDate, 112) DateKey,

            a.DocEntry,
            a.DocType,
            a.U_BPP_MDTD, 
            isnull(a.U_BPP_MDSD,a.U_BPP_MDSO) U_BPP_MDSD,
            a.U_BPP_MDCD,

            b.whscode,
            a.CardCode, 
            b.ItemCode, 

            b.NumPerMsr Pieces,

            b.unitMsr UnitMax,
            b.unitMsr2 UnitMin,
        
            b.DiscPrcnt/100 DiscPrcnt,

            (b.PriceBefDi) UnitMaxCostBeforeDiscount,
            case when b.NumPerMsr = 0 then 0 else (b.PriceBefDi/b.NumPerMsr) end UnitMinCostBeforeDiscount,
        
            (b.Price) UnitMaxCost,        
            case when b.NumPerMsr = 0 then 0 else (b.Price/b.NumPerMsr) end UnitMinCost,

            convert(decimal(18,4), 0) UnitMaxCostOfficial,        
            convert(decimal(18,4), 0) UnitMinCostOfficial,

            (b.Quantity) UnitMaxQuantity,
            (b.Quantity*NumPerMsr) UnitMinQuantity,
        
            b.LineTotal
    
        into #reporteCompras
        from sap.OPCH a 
        inner join sap.PCH1 b on a.DocEntry=b.DocEntry 
        WHERE TaxDate >= @Ini AND TaxDate <  @Fin;
    


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        update #reporteCompras set U_BPP_MDTD = 'FA' where U_BPP_MDTD in ('01')
        update #reporteCompras set U_BPP_MDTD = 'ND' where U_BPP_MDTD in ('08', '19')
        update #reporteCompras set U_BPP_MDTD = 'OT' where U_BPP_MDTD in ('21')
        update #reporteCompras set U_BPP_MDTD = 'TG' where U_BPP_MDTD in ('38')


    
         ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        SELECT *
        INTO #sub_region_costs
        FROM sap.gProc_vw_sub_region_costs
        WHERE date_for >= @Ini AND date_for <  @Fin; 



        update a
            set a.UnitMaxCostOfficial = (b.current_cost*Pieces), a.UnitMinCostOfficial = (b.current_cost)
        from #reporteCompras a
        inner join #sub_region_costs b on a.ItemCode = b.ItemCode and a.WhsCode = b.WhsCode and a.DateKey = convert(char(8), b.date_for, 112) 



        DELETE FROM [dw].[REPORTE_COMPRAS] WHERE [Period] = @period



        INSERT INTO [dw].[REPORTE_COMPRAS]
        SELECT @period, * FROM #reporteCompras   



        DROP TABLE IF EXISTS #sub_region_costs, #reporteCompras

end

GO

