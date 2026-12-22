CREATE procedure [Kcp].[sp_ExtractorCustomers]
as

BEGIN

    drop table if exists #Extractor_Customers

    ;with dt as (
        select distinct COD_CLIENTE_SO from Kcp.Extractor_Sale
    )
    select 
        FECHA_ENVIO = CONVERT(varchar, GETDATE(), 103),
        COD_CLIENTE_SO = a.CustomerCodeX,
        CLIENTE_SO = a.CustomerName,
        COMERCIAL_CLIENTE_SO = 'SIN ASIGNAR',
        COD_TIPO_IDENTIFICACION = b.IDTypeCode,
        TIPO_IDENTIFICACION = b.IDTypeName,
        NRO_IDENTIFICACION = a.IDNumber,
        COD_CANAL_SO = 'SIN ASIGNAR',
        CANAL_SO = 'SIN ASIGNAR',
        COD_GIRO_NEGOCIO = LEFT(c.BusinessTypeName,3),
        GIRO_NEGOCIO = c.BusinessTypeName,
        COD_PAIS = 'PER',
        PAIS = 'PERU',
        COD_DEPARTAMENTO = TRIM(d.DepartamentCode) ,
        DEPARTAMENTO = d.DepartamentName,
        COD_PROVINCIA = TRIM(d.ProvinceCode),
        PROVINCIA = d.ProvinceName,
        COD_DISTRITO = TRIM(d.DistrictCode),
        DISTRITO = d.DistrictName,
        DIRECCION = replace(a.AddressName,';', ''),
        ESTADO_CLIENTE_SO = 'ACTIVO',
        LATITUD = isnull(a.Latitude,''),
        LONGITUD = isnull(a.Longitude,''),
        TELEFONO_CLIENTE = 'SIN ASIGNAR',
        CORREO_CLIENTE = 'SIN ASIGNAR',
        COD_TRANSPORTISTA = 'SIN ASIGNAR',
        TRANSPORTISTA = 'SIN ASIGNAR'
    into #Extractor_Customers
    from BI.Datamart_Roma.dbo.DimCustomers a
    left join BI.Datamart_Roma.dbo.DimIDTypes b on a.IdIDType = b.IdIDType
    left join BI.Datamart_Roma.dbo.DimBusinessType c on a.IdBusinessType = c.IdBusinessType
    left join BI.Datamart_Roma.dbo.DimUbigeos d on a.IdUbigeo = d.IdUbigeo
    where exists (select * from dt where a.CustomerCodeX = dt.COD_CLIENTE_SO)

    

    delete from Kcp.Extractor_Customers



    insert into Kcp.Extractor_Customers
    select 
       'FECHA_ENVIO'
      ,'COD_CLIENTE_SO'
      ,'CLIENTE_SO'
      ,'COMERCIAL_CLIENTE_SO'
      ,'COD_TIPO_IDENTIFICACION'
      ,'TIPO_IDENTIFICACION'
      ,'NRO_IDENTIFICACION'
      ,'COD_CANAL_SO'
      ,'CANAL_SO'
      ,'COD_GIRO_NEGOCIO'
      ,'GIRO_NEGOCIO'
      ,'COD_PAIS'
      ,'PAIS'
      ,'COD_DEPARTAMENTO'
      ,'DEPARTAMENTO'
      ,'COD_PROVINCIA'
      ,'PROVINCIA'
      ,'COD_DISTRITO'
      ,'DISTRITO'
      ,'DIRECCION'
      ,'ESTADO_CLIENTE_SO'
      ,'LATITUD'
      ,'LONGITUD'
      ,'TELEFONO_CLIENTE'
      ,'CORREO_CLIENTE'
      ,'COD_TRANSPORTISTA'
      ,'TRANSPORTISTA'




    insert into Kcp.Extractor_Customers
    select * from #Extractor_Customers

END

GO

