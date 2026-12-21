/*==================================================================================================
  cube.DimSuppliers: vista del cubo tabular de Pretoria
  Muestra: Los proveedores.
  Lee de : dbo.DimSuppliers
  Llave  : IdSupplier
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimSuppliers]
AS
SELECT
    s.IdSupplier,
    s.SupplierCode,
    s.SupplierName,
    s.SupplierNameShort,
    s.Segment,
    s.IsActive
FROM dbo.DimSuppliers s;
GO
