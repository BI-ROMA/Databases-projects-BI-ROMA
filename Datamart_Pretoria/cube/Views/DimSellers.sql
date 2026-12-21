/*==================================================================================================
  cube.DimSellers: vista del cubo tabular de Pretoria
  Muestra: Los vendedores.
  Lee de : dbo.DimSellers
  Llave  : IdSeller
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimSellers]
AS
SELECT
    s.IdSeller,
    s.SellerCode,
    s.SellerName,
    s.SellerNameShort,
    s.IsActive
FROM dbo.DimSellers s;
GO
