/*==================================================================================================
  cube.DimSalesForce: vista del cubo tabular de Pretoria
  Muestra: La fuerza de ventas de cada mes: jefe de venta, supervisor, vendedor y cartera, con sus
           codigos y nombres. Una fila por cartera y mes. Jerarquia: jefe > supervisor > vendedor >
           cartera. El vendedor es el que tenia la cartera en la foto del mes, no el que tomo el pedido.
  Lee de : dbo.DimHistoryPortfolios (foto mensual), dbo.DimSalesHeads, dbo.DimSupervisors,
           dbo.DimSellers, dbo.DimPortfolios, y dbo.Fact_Sales / dbo.Fact_Orders / dbo.Fact_Goals
           (solo para las carteras con venta, pedido o cuota en un mes sin foto)
  Llave  : IdSalesForce = DateKey * 100000 + IdPortfolio (bigint). DateKey = primer dia del mes
           (yyyyMM01). Las vistas de hechos calculan la misma llave con su DateKey y su cartera.
  Reglas : - Una cartera con venta, pedido o cuota en un mes sin foto (p. ej. creada despues del cierre
             del dia 25, o con cuota de un mes que aun no tiene foto)
             toma su estructura de hoy (DimPortfolios, DimTeams, DimSupervisors), como el SP del hecho.
           - SellerIsActive = estado del vendedor de la cartera en la foto del mes. Con 'I' la cartera
             tiene un vendedor dado de baja en Goal. Sin foto, el estado de hoy (DimSellers).
           - DateKey sirve para contar carteras o vendedores por mes: en el modelo su relacion con
             DimDates va inactiva (los hechos ya filtran por fecha) y se usa con USERELATIONSHIP.
           - Sin fechas de carga, logins ni correos.
==================================================================================================*/
CREATE VIEW [cube].[DimSalesForce]
AS
WITH FactMonths AS (   -- carteras y meses con venta, pedido o cuota
    SELECT DISTINCT f.DateKey / 100 * 100 + 1 AS DateKey, f.IdPortfolio FROM dbo.Fact_Sales f
    UNION
    SELECT DISTINCT o.DateKey / 100 * 100 + 1, o.IdPortfolio FROM dbo.Fact_Orders o
    UNION
    SELECT DISTINCT g.DateKey, g.IdPortfolio FROM dbo.Fact_Goals g
),
SalesForce AS (
    SELECT h.DateKey, h.IdPortfolio, h.IdSeller, h.IdSupervisor, h.IdSalesHead, h.SellerIsActive
    FROM dbo.DimHistoryPortfolios h
    UNION ALL
    SELECT m.DateKey, m.IdPortfolio, p.IdSeller, t.IdSupervisor, v.IdSalesHead, ds.IsActive
    FROM FactMonths m
    INNER JOIN dbo.DimPortfolios p ON p.IdPortfolio = m.IdPortfolio
    INNER JOIN dbo.DimTeams t ON t.IdTeam = p.IdTeam
    INNER JOIN dbo.DimSupervisors v ON v.IdSupervisor = t.IdSupervisor
    INNER JOIN dbo.DimSellers ds ON ds.IdSeller = p.IdSeller
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.DimHistoryPortfolios h
        WHERE h.DateKey = m.DateKey AND h.IdPortfolio = m.IdPortfolio
    )
)
SELECT
    CONVERT(bigint, x.DateKey) * 100000 + x.IdPortfolio AS IdSalesForce,
    x.DateKey,
    j.SalesHeadCode,
    j.SalesHeadName,
    j.SalesHeadNameShort,
    v.SupervisorCode,
    v.SupervisorName,
    v.SupervisorNameShort,
    s.SellerCode,
    s.SellerName,
    s.SellerNameShort,
    p.PortfolioCode,
    x.SellerIsActive
FROM SalesForce x
INNER JOIN dbo.DimSalesHeads j ON j.IdSalesHead = x.IdSalesHead
INNER JOIN dbo.DimSupervisors v ON v.IdSupervisor = x.IdSupervisor
INNER JOIN dbo.DimSellers s ON s.IdSeller = x.IdSeller
INNER JOIN dbo.DimPortfolios p ON p.IdPortfolio = x.IdPortfolio;
GO
