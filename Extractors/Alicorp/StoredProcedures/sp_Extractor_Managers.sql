
create procedure [Alicorp].[sp_Extractor_Managers]
AS


BEGIN

    drop table if exists #Extractor_Managers

    ;with dt as (
        select distinct COD_JEFEVENTA_SO from [Alicorp].Extractor_Sale
    )
    select 
        FECHA_ENVIO = CONVERT(varchar, GETDATE(), 103),
        COD_JEFEVENTA_SO =  a.ManagerCode,
        JEFEVENTA_SO = a.ManagerName,
        ESTADO_JEFEVENTA_SO = a.Active
    into #Extractor_Managers
    from BI.Datamart_Roma.dbo.DimManagers a
    where exists (select * from dt where a.ManagerCode = dt.COD_JEFEVENTA_SO)

    delete from [Alicorp].Extractor_Managers


    insert into [Alicorp].Extractor_Managers
    select
        'FECHA_ENVIO'
        ,'COD_JEFEVENTA_SO'
        ,'JEFEVENTA_SO'
        ,'ESTADO_JEFEVENTA_SO'




    insert into [Alicorp].Extractor_Managers
    select * from #Extractor_Managers

END

GO

