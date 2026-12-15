# Notas de datos ENFR / REDES

## Fuentes
- ENFR 2005, 2009, 2013, 2018 (microdatos INDEC, base usuario) en `Bases de datos/ENFR/` y `Datos_BID/`.
- .xls "enviadas por INDEC" con COBERTURA_REDES (fuente del tratamiento): `Datos_BID/Enviadas_INDEC/`.
- Documentos del programa y manuales de base usuario: `Manuales de ENFR/` y `docs/referencias/`.
- Fechas de campo: 2009 (oct–dic), 2013 (oct–dic), 2018 (24-sep a 26-nov); 2005 sin confirmar.

## Problemas conocidos (resueltos)
- `cobertura_redes_t` es inutilizable (correlación ~-0,10 con la verdad de referencia; concordancia con `plan_redes` cercana al azar; cambia la unidad de agregación entre olas).
- `ponderador` viene como string en Stata: `destring ponderador, replace`.
- `year` viene como float: `recast int year` antes de `csdid`.
- `plan_redes` falta en 2018 en la base unificada: reconstruir desde `plan_redes_18`.
- `redes_d` no sirve como `gvar` de `csdid`.
- Marcar REDES con 2009 como equivalente a Redes 1 falla: 23/24 provincias quedan marcadas (incluye Tierra del Fuego, que entró en 2015) y 7 firmaron Redes 2 en 2014.
- Asignación por localidad: solo ~21,5% de la muestra 2013 queda asignada unívocamente.
- Sin provincias nunca tratadas: el grupo de comparación en `csdid` es `notyet`.

## Cronología del programa
Redes 1 desde 2010 (Tucumán, Chubut, Jujuy, Santiago del Estero, Formosa, Misiones, Neuquén, Río Negro; más provincias en 2011 y 2013). Redes 2 desde fines de 2014/2015. Redes 3 (préstamo 3772/OC-AR) desde mayo/junio de 2017.
