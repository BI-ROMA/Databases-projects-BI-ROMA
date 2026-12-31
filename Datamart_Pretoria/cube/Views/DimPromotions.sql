/*==================================================================================================
  cube.DimPromotions: vista del cubo tabular de Pretoria
  Muestra: Las promociones de Goal (bonificacion o descuento), con su condicion, escalas, vigencia,
           proveedor y estado de Goal.
  Lee de : dbo.DimPromotions y dbo.DimSuppliers (el proveedor va como texto: la vista no lleva
           IdSupplier, para no armar otra relacion con proveedores en el modelo)
  Llave  : IdPromotion
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
           'PROMOCIONES MULTIPLES' es la de las lineas de pedido con varias promociones a la vez.
           Los pedidos llevan su promocion; las ventas van todavia a la fila 0.
==================================================================================================*/
CREATE VIEW [cube].[DimPromotions]
AS
SELECT
    p.IdPromotion,
    p.PromotionCode,
    p.PromotionName,
    p.PromotionType,
    p.PromotionCondition,
    p.PromotionScale,
    p.DiscountPercent,
    p.StartDate,
    p.EndDate,
    s.SupplierCode,
    s.SupplierNameShort,
    p.PromotionStatus,
    p.IsActive
FROM dbo.DimPromotions p
LEFT JOIN dbo.DimSuppliers s
    ON s.IdSupplier = p.IdSupplier;
GO
