/*==================================================================================================
  cube.DimUbigeos: vista del cubo tabular de Pretoria
  Muestra: Los ubigeos: departamento > provincia > distrito. UbigeoName es unico por distrito.
  Lee de : dbo.DimUbigeos
  Llave  : IdUbigeo
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimUbigeos]
AS
SELECT
    u.IdUbigeo,
    u.UbigeoCode,
    u.UbigeoName,
    u.DepartamentCode,
    u.DepartamentName,
    u.ProvinceCode,
    u.ProvinceName,
    u.DistrictCode,
    u.DistrictName
FROM dbo.DimUbigeos u;
GO
