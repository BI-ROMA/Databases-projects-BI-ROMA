CREATE procedure  [dw].[sp_Update_Promotions] @period char(6)
as

BEGIN
    
    --declare @period char(6) = 202609
    declare @datekey date = CONVERT(date, DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 1, 0))


    If OBJECT_ID('tempdb..#reportePromociones', N'U') Is Not Null Drop Table #reportePromociones
    

    ;with
        dCosto as (
            SELECT
                itemcode, current_cost, whscode, date_for
            FROM sap.gProc_vw_sub_region_costs
            WHERE date_for >= @datekey
        ),
        dPedidos as (
            SELECT 
                p.idpedido, p.PromoInstance, p.FechaPedido, p.CanalSede,
                TaxDate = isnull(f.TaxDate, '19000101' ), p.CodigoSede, 
                isnull(f.U_BPV_SERI,'') Serie, 
                isnull(f.U_BPV_NCON2, 0) Correlative, 
                isnull(f.DocTotal, 0) DocTotal,
                SlpCode= p.CodigoVendedor , codprog =  f.NumAtCard,
                CodDom = f.U_BKS_DOMICILIO, f.CardCode, f.CardName, v.SlpName, 
                Anulado = isnull( case when   f.DocStatus = 'C' and InvntSttus = 'C' then 'SI' else 'NO' end, 'NO')
            FROM sap.gProc_vw_gped p
            INNER JOIN sap.v_oinv f on   f.U_BKP_PEDNEXTEL =  p.IdPedido
            LEFT JOIN sap.oslp  v on v.SlpCode = p.CodigoVendedor
            WHERE p.FechaPedido>= @datekey
            
            UNION
            
            SELECT 
                p.idpedido, p.PromoInstance , p.FechaPedido, p.CanalSede,
                TaxDate = isnull(f.TaxDate, '19000101' ), p.CodigoSede, 
                isnull(f.U_BPV_SERI,'') Serie, 
                isnull(f.U_BPV_NCON2 , 0) Correlative, 
                isnull(f.DocTotal, 0 ) DocTotal,
                SlpCode = p.CodigoVendedor, codprog =  p.hr,
                CodDom = f.U_BKS_DOMICILIO, f.CardCode, f.CardName, v.SlpName,
                Anulado = isnull( case when   DocStatus = 'C' and InvntSttus = 'C' then 'SI' else 'NO' end, 'NO')
                FROM sap.gProc_vw_gped p
                INNER JOIN sap.v_ordr  f on   f.U_BKP_PEDNEXTEL =  p.IdPedido and DocStatus  = 'O' and CANCELED = 'N'
                LEFT JOIN sap.oslp  v on v.SlpCode = p.CodigoVendedor
                WHERE p. FechaPedido>= @datekey
        ),
        dDetalle
        as
        (
            SELECT
                p.FechaPedido, 
                p.TaxDate, 

                [Proveedor] =   r.cardcode,
                p.CodigoSede, 
                p.CanalSede, 
                p.IdPedido, 
                
                p.CardCode, 
                p.CodDom, 
                p.SlpCode, 

                p.Serie, 
                p.Correlative , 
                l.ItemCode,

                l.PromoId, 
                p.Anulado,

                l.Ordered, 
                l.Promo,

                 l.Assigned,

                 current_cost =  isnull( c.current_cost, i.AvgPrice ),
                 l.PriceBefDi, 
                 l.DiscPrcnt,

                 l.Price,
                 LineTotal = cast (    CASE    l.BoniType when  'P'  then  l.Assigned   when 'DP' then  l.DiscPrcnt/100.00  else 0    end  *  isnull( c.current_cost, i.AvgPrice )  as decimal (12,2))
                 /*
                r.U_BKP_PromDesc PromoName ,  i.ItemName, l.OrderedValue, 
                  
                , 
                , l.VatPercent
                , GTotal =  cast (  CASE    l.BoniType when  'P'  then  l.Assigned   when 'DP' then  l.DiscPrcnt/100.00  else 0    end  *  isnull( c.current_cost, i.AvgPrice)  * (1+  l.VatPercent/100)  as decimal (12,2))
                , l.BoniType, l.BoniValue
                
                --, r.U_BKP_Proveedor supplier
                
                --  , l.*
                , Proveedor =   r.cardcode --+ ' ' +  b.CardName
                , codprog  = isnull ( p.codprog, -1)
                */
                FROM dPedidos p
                    -- inner join gproc.gped_lines   l on l.DocEntry = p.IdPedido
                    inner join sap.gProc_vw_promo_instances_bon   l on l.DocEntry = p.IdPedido and p.promoInstance   = l.instanceid
                    left join sap.[@BKV_REGPROCAB] r on r.docEntry = l.promoid
                    INNER JOIN sap.oitm   i ON i. itemcode  =  l.ItemCode
                    --left join sap.ocrd   b on b.CardCode =  r.cardcode        
                    left join sap.gproc_gprog   pr on pr.codprog =  p.codprog
                    left join dCosto  c on c.itemcode =  l.ItemCode AND c.whscode = isnull(l.whscode, pr.whscode) and c.date_for = convert(date, p.TaxDate)
            )

    SELECT
        convert(char(6), TaxDate, 112) Periodo,
        convert(char(8), TaxDate, 112) Fecha,
        Proveedor,
        CodigoSede,
        CanalSede,
        IdPedido, 
        
        CardCode,
        CodDom, 
        SlpCode,
         
        Serie, 
        Correlative,
        ItemCode,
       
        PromoId,
        Anulado,

        Ordered, 
        Promo,

        Assigned,
        
        current_cost,
        PriceBefDi,
        DiscPrcnt/100 DiscPrcnt,
        Price,

        LineTotal    
        
    INTO #reportePromociones
    FROM dDetalle
    where Anulado = 'NO'

    /*
    delete from reportes.reporte_promociones where DateKey >= convert(char(8), cast (DATEADD(DAY, - cast (600 as int ) ,CURRENT_TIMESTAMP ) as date), 112)


    insert into reportes.reporte_promociones
    select * from #reportePromociones where Fecha >= convert(char(8), cast (DATEADD(DAY, - cast (600 as int ) ,CURRENT_TIMESTAMP ) as date), 112)
    */

    delete from dw.reporte_promociones where [period] = @period


    insert into dw.reporte_promociones
    select * from #reportePromociones where [Periodo] = @period

    -- select * from reportes.reporte_promociones where DateKey >= convert(char(8), cast (DATEADD(DAY, - cast (45 as int ) ,CURRENT_TIMESTAMP ) as date), 112)
END

GO

