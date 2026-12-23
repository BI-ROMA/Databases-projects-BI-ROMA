/*==================================================================================================
  cube.DimTeams: vista del cubo tabular de Pretoria
  Muestra: Las mesas, con su equipo de venta (FERRATA, ITALICA, ...). Jerarquia: equipo > mesa. El
           equipo va aqui y no como dimension aparte: los hechos del cubo no llevan IdTeamGroup.
           La zona y la sede (territorio) de la mesa van en cube.DimTerritories.
  Lee de : dbo.DimTeams, dbo.DimTeamGroups
  Llave  : IdTeam
  Reglas : cada mesa es de un solo equipo (la FK lo asegura). Conserva la fila 0 ('SIN ...'), porque
           los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimTeams]
AS
SELECT
    t.IdTeam,
    t.TeamCode,
    t.TeamName,
    g.TeamGroupCode,
    g.TeamGroupName,
    t.IsActive
FROM dbo.DimTeams t
INNER JOIN dbo.DimTeamGroups g
    ON g.IdTeamGroup = t.IdTeamGroup;
GO
