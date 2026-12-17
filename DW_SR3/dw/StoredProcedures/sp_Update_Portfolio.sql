CREATE procedure [dw].[sp_Update_Portfolio] @period char(6)
as
begin


        --declare @period char(6) = 202609


        DROP TABLE IF EXISTS #CarteraInicial, #Vendedores, #BKS_CLIENTE_MESA_PREV, #BKS_CLIENTE_MESA
		


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        SELECT  
            U_BKS_CodSed, 
            U_BKS_Mesa, 
            U_BKS_CodCart, 
            SlpCode
        INTO #Vendedores
        FROM sap.OSLP
        WHERE U_BKS_ESTATUS = 'A'

        SELECT 
            U_BKP_CLIENTE,
            U_BKP_CODDOM,
            U_BKP_CODMESA,
            U_BKP_CODVEN,
            U_BKP_CODCNL,
            U_BKP_CODDIA,
            U_BKP_CODRUT,
            U_BKP_ESTADO
        INTO #BKS_CLIENTE_MESA_PREV
        FROM sap.[@BKS_CLIENTE_MESA]
        WHERE U_BKP_ESTADO = 'A' --AND U_BKP_CODVEN IN (SELECT U_BKS_CodCart FROM #Vendedores)


        update a 
            set a.U_BKP_CODVEN = b.U_BKS_CodCart
        from #BKS_CLIENTE_MESA_PREV a
        inner join #Vendedores b on a.U_BKP_CODVEN = convert(varchar, b.SlpCode)
        --select * from #BKS_CLIENTE_MESA where u_bkp_cliente IN (   'CL00930663'    ) and u_bkp_codmesa = '002'

        SELECT *
        INTO #BKS_CLIENTE_MESA
        FROM #BKS_CLIENTE_MESA_PREV
        WHERE U_BKP_CODVEN IN (SELECT U_BKS_CodCart FROM #Vendedores)



        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        UPDATE #BKS_CLIENTE_MESA
            SET U_BKP_CODVEN = 'TIC00'
        WHERE
            (U_BKP_ESTADO = 'A' AND LEFT(U_BKP_CLIENTE, 2) = 'EM')
            OR (U_BKP_ESTADO = 'A' AND U_BKP_CODMESA = '000')
            OR (U_BKP_ESTADO = 'A' and (U_BKP_CODVEN IS NULL OR U_BKP_CODVEN IN ('', '0', '00000')));

       

        --SELECT U_BKP_CODVEN, COUNT(DISTINCT U_BKP_CLIENTE) FROM #BKS_CLIENTE_MESA GROUP BY U_BKP_CODVEN
        --SELECT * FROM SAP.OSLP WHERE U_BKS_ESTATUS = 'A' AND U_BKS_CodCart = 'TPS22K06'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        SELECT DISTINCT
            @Period                                               AS [Period],
            'A'                                                       AS [Status],
            a.U_BKS_Mesa                                     AS TeamCode,
            SUBSTRING(b.U_BKP_CODCNL, 3, 2)  AS TerritoryCode,
            TRIM(a.U_BKS_CodCart)                      AS PortfolioCode,
            b.U_BKP_CLIENTE                                AS CustomerCode,
            SUBSTRING(b.U_BKP_CODCNL, 5, 2)   AS ChannelCode,
            b.U_BKP_CODDOM                              AS AddressCode,
            b.U_BKP_CODDIA                                AS VisitCodeDay,
            b.U_BKP_CODRUT                                AS RouteCode            
        INTO #CarteraInicial
        FROM #Vendedores a
        INNER JOIN #BKS_CLIENTE_MESA b ON b.U_BKP_CODMESA = a.U_BKS_Mesa AND b.U_BKP_CODVEN  = a.U_BKS_CodCart
        


        
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        DELETE [dw].[REPORTE_CARTERA] WHERE [Period] = @Period



        INSERT INTO [dw].[REPORTE_CARTERA]
        SELECT * FROM #CarteraInicial



        DROP TABLE IF EXISTS #CarteraInicial, #Vendedores

end

GO

