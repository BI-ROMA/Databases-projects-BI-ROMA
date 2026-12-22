CREATE procedure [Alicorp].[sp_Extractor_Sellers]
AS


BEGIN

    drop table if exists #Extractor_Sellers

    ;with dt as (
        select distinct COD_VENDEDOR_SO from [Alicorp].Extractor_Sale
    )
    select 
        FECHA_ENVIO = CONVERT(varchar, GETDATE(), 103),
        COD_VENDEDOR_SO = CONVERT(varchar,a.SellerCode),
        VENDEDOR_SO = a.SellerName,
        DNI_VENDEDOR_SO = a.IDNumber,
        COD_FFVV_SO = b.TeamCode,
        FFVV_SO = c.TeamGroupName,
        ESTADO_VENDEDOR_SO = a.Active,
        TELEFONO_VENDEDOR = 'SIN ASIGNAR'
    into #Extractor_Sellers
    from BI.Datamart_Roma.dbo.DimSellers a
    inner join BI.Datamart_Roma.dbo.DimTeams b on a.IdTeam = b.IdTeam
    inner join BI.Datamart_Roma.dbo.DimTeamGroups c on b.IdTeamGroup = c.IdTeamGroup
    WHERE exists (select * from dt where CONVERT(varchar, a.SellerCode) = dt.COD_VENDEDOR_SO)

    delete from [Alicorp].Extractor_Sellers



    insert into [Alicorp].Extractor_Sellers
    select
    'FECHA_ENVIO'
    ,'COD_VENDEDOR_SO'
    ,'VENDEDOR_SO'
    ,'DNI_VENDEDOR_SO'
    ,'COD_FFVV_SO'
    ,'FFVV_SO'
    ,'ESTADO_VENDEDOR_SO'
    ,'TELEFONO_VENDEDOR'





    insert into [Alicorp].Extractor_Sellers
    select * from #Extractor_Sellers

END

GO

