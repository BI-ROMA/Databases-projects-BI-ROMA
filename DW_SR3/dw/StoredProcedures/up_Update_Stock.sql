CREATE procedure [dw].[up_Update_Stock] @DateKey char(8) 

as

begin

        --DECLARE @Datekey  char(8) = CONVERT(CHAR(8), GETDATE(), 112)
       DROP TABLE IF EXISTS #tmpStock

        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'Generate temporal table stock with cost'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        select 
            WhsCode,
            CardCode,
            ItemCode,
            SalUnitMsr,
            NumInBuy,
            PackageCost,
            UnitCost,
            PackageStock,
            UnitStock,
            PackageCommitted,
            UnitCommitted,
            CreateDate
        into #tmpStock
        from [sap].[gProc_vw_stock]



        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'Generate temporal table stock with cost'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        DELETE FROM dw.REPORTE_STOCK WHERE datekey = @Datekey



        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --Insert data in dw table 
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        insert into dw.reporte_stock
        select @Datekey, * from #tmpStock
    

        /*
        IF DAY(GETDATE()) BETWEEN 3 AND 5
        BEGIN
	        delete from [dw].[Reporte_Stock] where Datekey < CONVERT(CHAR, DATEADD(DAY, 1, EOMONTH(GETDATE(), -2)), 112)
        END
        */

        DROP TABLE IF EXISTS  #tmpStock



end

GO

