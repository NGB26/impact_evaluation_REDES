---
name: diagnosticos-did
description: Diagnósticos obligatorios de DiD (Goodman-Bacon, twowayfeweights) antes de cualquier TWFE
disable-model-invocation: true
argument-hint: [outcome]
---
Para el outcome $ARGUMENTS:
1. Leé @docs/DECISIONES.md y confirmá cómo está construido el tratamiento (COBERTURA_REDES x 11 provincias Redes 1).
2. Escribí un do-file nuevo (no modifiques los existentes) que corra `bacondecomp`/descomposición de Goodman-Bacon y `twowayfeweights`.
3. Indicá el comando batch pero NO ejecutes Stata sin confirmación del usuario.
4. Al interpretar: reportá pesos negativos y qué comparaciones "prohibidas" dominan; recordá que el estimador principal es `did_multiplegt_dyn`.
5. Dejá resultados en una carpeta `output/` y sugerí la entrada de `docs/DECISIONES.md`.
