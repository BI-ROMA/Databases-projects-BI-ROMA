CREATE procedure [dw].[sp_Update_Orders] @DateKey char(8)
as

BEGIN


        
        --DECLARE @Datekey  char(8) = CONVERT(CHAR(8), GETDATE(), 112) 

        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #ventadigitado



        DECLARE @Ini datetime = CONVERT(date, @DateKey, 112);
        DECLARE @Fin datetime = DATEADD(DAY, 1, @Ini);
        select @Ini, @Fin
        


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------
        select
            a.ped_pk,
	        b.det_pk,
            convert(char(8), a.ped_fecregistro, 112) FechaKey,
            a.ped_fecregistro fecha_hora_registro,
            DatePart(HOUR, a.ped_fecregistro) Hora, 
            DatePart(MINUTE, a.ped_fecregistro) Minuto,
            left(a.cli_codigo, 10)  codigocliente,
            Right(a.cli_codigo, 3)  codigodomicilio,
            b.pro_codigo codpro,
            '' codcat,
            b.pro_codigo ItemCode,
            Convert(varchar(10), null) codcar,
            Convert(varchar(10), null) codmesa,
            Convert(varchar(10), null) codsede,
            Convert(varchar(10), null) codcanal,

            a.usr_pk slpcode,
            Convert(varchar(10), null) codsup,
            Convert(varchar(10), null) codjv,

            Convert(int, null) item,

            ((b.det_caja * b.NumInSale) + b.det_botella) Totalpza,

            b.det_preciopaq precio_paq,
            b.det_caja cantidad_paq,
        
            b.det_preciound precio_pza,
            b.det_botella cantidad_pza,
        
            convert(decimal(14,4), b.det_monto) det_monto,  
        
            Convert(decimal(14,4), null) ume,
            Convert(decimal(14,4), null) peso,

            isnull(a.ped_nopedido, '0000') ped_nopedido,
            a.ped_estado,
            '' order_source,
            Convert(decimal(14,4), null) discount,
            Convert(decimal(14,4), null) origdiscount,
            Convert(decimal(14,4), null) value
        into #ventadigitado
        from sap.gproc_vw_tbl_pedido a
        left join sap.gproc_vw_tbl_pedido_detalle b on a.ped_pk = b.ped_pk
        WHERE a.ped_fecregistro >= @Ini AND a.ped_fecregistro < @Fin 



        ------------------------------------------------------------------------------------------------------------------------------------------------------
        --'object'
        ------------------------------------------------------------------------------------------------------------------------------------------------------ 

        delete from dw.REPORTE_DIGITACION where datekey = @DateKey

        insert into dw.REPORTE_DIGITACION
        select * from #ventadigitado

        /*
        IF DAY(GETDATE()) BETWEEN 3 AND 5
        BEGIN
	        delete from [dw].[Reporte_Digitacion] where Datekey <  CONVERT(CHAR, DATEADD(DAY, 1, EOMONTH(GETDATE(), -2)), 112)
        END
        */
    
        DROP TABLE IF EXISTS #ventadigitado
    
END

GO

