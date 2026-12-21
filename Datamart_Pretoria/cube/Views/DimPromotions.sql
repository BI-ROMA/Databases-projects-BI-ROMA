/*==================================================================================================
  cube.DimPromotions: vista del cubo tabular de Pretoria
  Muestra: Las promociones (bonificacion o descuento).
  Lee de : dbo.DimPromotions
  Llave  : IdPromotion
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimPromotions]
AS
SELECT
    p.IdPromotion,
    p.PromotionCode,
    p.PromotionName,
    p.PromotionType,
    p.DiscountPercent,
    p.IsActive
FROM dbo.DimPromotions p;
GO
