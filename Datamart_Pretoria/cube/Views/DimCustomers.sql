/*==================================================================================================
  cube.DimCustomers: vista del cubo tabular de Pretoria
  Muestra: Los clientes, con su tipo de documento. El ubigeo va en cube.DimUbigeos, relacionado
           con los hechos.
  Lee de : dbo.DimCustomers, dbo.DimIDTypes
  Llave  : IdCustomer
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimCustomers]
AS
SELECT
    c.IdCustomer,
    c.CustomerCode,
    c.CustomerName,
    c.CustomerType,
    i.IDTypeCode,
    c.IDNumber,
    c.IsActive
FROM dbo.DimCustomers c
LEFT JOIN dbo.DimIDTypes i
    ON i.IdIDType = c.IdIDType;
GO
