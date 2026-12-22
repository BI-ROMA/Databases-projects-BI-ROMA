CREATE procedure [Andina].[sp_ExtractorRoutes]
AS
BEGIN



	drop table if exists #ExtractorRoutes



	;WITH dt AS (
		SELECT DISTINCT b.SellerCode, c.RouteCode, c.RouteName, d.VisitDayCode
		FROM [BI].[Datamart_Roma].dbo.Fact_Portfolio a
		left join [BI].[Datamart_Roma].dbo.DimSellers b on a.IdPortfolio = b.IdPortfolio and b.Active = 'A'
		left join [BI].[Datamart_Roma].dbo.DimRoutes c on a.IdRoute = c.IdRoute
		left join [BI].[Datamart_Roma].dbo.DimVisitDay d on a.IdVisitDay = d.IdVisitDay
		WHERE a.[Period] = CONVERT(VARCHAR(6), GETDATE(), 112)
	), NumberSequence AS (
		-- Generar secuencia de números (ajusta el rango según necesites)
		SELECT 1 AS num
		UNION ALL
		SELECT num + 1 FROM NumberSequence WHERE num < 10
	), VisitDaySeller as (
		SELECT distinct 
			SellerCode,
			RouteCode,
			RouteName,
			SUBSTRING(VisitDayCode, num, 1) AS VisitDay
		FROM dt
		CROSS JOIN NumberSequence
		WHERE num <= LEN(VisitDayCode)
	)
	select distinct a.CodigoDistribuidor, a.CodigoVendedor, b.RouteCode, b.RouteName, b.VisitDay
	into #ExtractorRoutes
	from andina.ExtractorSales a
	inner join VisitDaySeller b on a.CodigoVendedor = b.SellerCode
	where b.VisitDay <> '0'




	delete from Andina.ExtractorRoutes



	insert into Andina.ExtractorRoutes
	select * from #ExtractorRoutes



END

GO

