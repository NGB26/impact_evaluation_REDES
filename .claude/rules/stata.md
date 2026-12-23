---
paths:
  - "**/*.do"
---
# Reglas para do-files de Stata
- Encabezado: objetivo, inputs, outputs, autor, fecha.
- Al cargar ENFR: `destring ponderador, replace` (viene como string) y `recast int year` (viene como float; `csdid` lo exige).
- `plan_redes` falta en 2018 en la base unificada: `02_cobertura_plan_redes.do` lo incorpora para 2009, 2013 y 2018 por `id` + `year`; 2005 queda fuera del análisis.
- `redes_d` NO es un `gvar` válido para `csdid` (es binaria variante en el tiempo, no un identificador de cohorte).
- En `csdid` usar `preserve` / `keep` y no condiciones `if`: `data_check()` valida el `gvar` sobre toda la base en memoria.
- A nivel persona hay controles nunca tratados (`plan_redes == 0`): `csdid` con `nevertreated` y `notyet`; `gvar` viene de `04_tratamiento_cohortes.do`.
- Ponderadores: `iweight=ponderador`; `method(dripw)` en csdid.
- Un do-file = una etapa; guardar log y no sobrescribir bases originales.
- Comando batch (completar con la ruta de Stata instalada):
  `"C:\Program Files\Stata<VERSION>\Stata<MP|SE>-64.exe" /e do "<archivo>.do"`
