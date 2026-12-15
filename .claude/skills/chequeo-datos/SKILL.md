---
name: chequeo-datos
description: Chequeos de integridad de la base unificada ENFR/REDES antes de estimar
disable-model-invocation: true
argument-hint: [ruta-a-la-base.dta]
---
Para la base $ARGUMENTS (si no se indica, `Bases de datos/ENFR/base_enfr_unificada.dta`):
1. Leé @docs/DATOS.md y @.claude/rules/stata.md.
2. Con Python (`pyreadstat`/`pandas`) verificá, sin modificar la base:
   - tipo de `ponderador` y `year`; faltantes de `plan_redes` por año (esperado: solo 2013/2018 válidos).
   - N por año y provincia; que `cobertura==0` y edad >= 40 sean consistentes con la muestra analítica.
   - Si se usa `cobertura_redes_t`, advertir que es inutilizable.
3. Reportá una tabla corta de hallazgos con severidad y qué do-file debería corregirlo.
4. Si algo cambia una decisión, proponé la entrada para `docs/DECISIONES.md` sin escribirla.
