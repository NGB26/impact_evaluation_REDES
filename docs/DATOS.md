# Notas de datos ENFR / REDES

## Fuentes
- ENFR 2005, 2009, 2013, 2018 (microdatos INDEC, base usuario) en `Bases de datos/ENFR/` y `Datos_BID/`.
- .xls "enviadas por INDEC" con COBERTURA_REDES: `Datos_BID/Enviadas_INDEC/` (2005, 2009, 2013). Solo la de 2005 se usa en el análisis (decisión 2026-12-17).
- `plan_redes` (variable de tratamiento válida desde 2009): 2009 en `Datos_BID/enfr_2009_indec_planredes.txt`; 2013 en `ENFR/Bases plan redes/plan_redes_id_limpio`; 2018 en `ENFR/Bases plan redes/ENFR 2018 - Base para Plan Redes.txt`. Codificación 0 = no redes, 1 = R1, 2 = R2, 3 = R3 (el 4 original se recodifica a 0).
- Etapas, localidades y efectores de REDES (insumo de `code/03_localidades_intensidad_tiempo.do`; el do-file los espera en `Datos_BID/Etapas_REDES/`): `Cuadro_resumen_etapas_de_REDES.xlsx` (hoja Resumen: fechas de ingreso por provincia y etapa; el resto de las hojas trae datos de contacto de funcionarios y no se usa ni se versiona), `localidades_Redes_ENFR_corregido.xlsx` (clasificación de localidades por etapa; hojas ENFR2013 y ENFR2018 = localidades de la muestra) y `Consolidado_Efectores_Dpto_-_Localidad.xlsx` (efectores por provincia, departamento, localidad y etapa).
- Documentos del programa y manuales de base usuario: `Manuales de ENFR/` y `docs/referencias/`.
- Fechas de campo: 2009 (oct–dic), 2013 (oct–dic), 2018 (24-sep a 26-nov); 2005 sin confirmar.

## Problemas conocidos (resueltos)
- `enfr_analitica.dta` incluye 2005 sin tratamiento (`d_valida == 0`): al usarla, filtrar por `d_valida`, `analisis` o `year >= 2009` si no se quiere 2005.
- `redes1_ferrante` (en `enfr_unificada_redes.dta`, desde 02): REDES 1 según Ferrante, 2005, 2009 y 2013. La ola 2009 no es comparable con 2005 y 2013 (otra clasificación de la marca).
- `cobertura_redes_t` es inutilizable (correlación ~-0,10 con la verdad de referencia; concordancia con `plan_redes` cercana al azar; cambia la unidad de agregación entre olas).
- `ponderador` viene como string en Stata: `destring ponderador, replace`.
- `year` viene como float: `recast int year` antes de `csdid`.
- `plan_redes` falta en 2018 en la base unificada: `02_cobertura_plan_redes.do` lo incorpora para 2009, 2013 y 2018 con `merge m:1 id year`.
- Los merges con archivos de INDEC van siempre por `id` + `year`: `m:m` y `id` solo mezclaban olas, y el `drop` de ambas copias duplicadas borraba personas. Duplicados: mismo valor, una copia; valores en conflicto, missing (decisión 2026-12-17).
- `hipertenso` y `trat_hiper` de 2018 estaban mal construidos en `main_dofile.do` (operadores `&`/`|`); corregidos en `01_enfr_unificada.do`.
- `redes_d` no sirve como `gvar` de `csdid`.
- Marcar REDES con 2009 como equivalente a Redes 1 falla: 23/24 provincias quedan marcadas (incluye Tierra del Fuego, que entró en 2015) y 7 firmaron Redes 2 en 2014.
- Asignación por localidad: solo ~21,5% de la muestra 2013 queda asignada unívocamente.
- Controles nunca tratados: a nivel persona existen (`plan_redes == 0` dentro de cada provincia); `csdid` puede usar `nevertreated` y `notyet` (decisión 2026-12-21).

## Pendientes de verificación
- `plan_redes` es la etapa fija de la localidad (decisión 2026-12-21, de N. García Balus). Verificado con `tab year plan_redes, row`: dentro de cada provincia la estructura de etapas se mantiene relativamente constante entre olas, con diferencias leves por posibles cambios en el muestreo (comentario de N. García Balus en el PR #4).
- `trat_diab` y `biha05_02` de 2018: verificados contra el manual 2018 y corregidos el 2026-12-24 (ver DECISIONES.md); hay que volver a correr 01 a 04.
- Cómo se une `cobertura_redes` 2005 con `plan_redes` de las demás olas.
- `cobertura_redes` 2009 y 2013 ya no se incorporan a la base unificada.
- Fechas de ingreso a REDES: el Excel no trae fecha para Formosa etapa 3 ni Tierra del Fuego etapa 1. Para Tierra del Fuego el do-file de Ferrante/`main_dofile.do` usaba 2015 (Anuario REDES 2015), y el Excel da etapa 2 en 2017-04-20.
- Asignación a localidad: con provincia y etapa solo 22 de 209 localidades REDES (2013) y 17 de 260 (2018) tienen un único candidato. Acotar más requiere un diccionario de `agl_urb`/`etapa1` a nombre de localidad, que no está en el repo.
- Efectores: el consolidado tiene 3.622 filas y el Resumen informa 3.925 en total; no está reconciliado.

## Cronología del programa
Redes 1 desde 2010 (Tucumán, Chubut, Jujuy, Santiago del Estero, Formosa, Misiones, Neuquén, Río Negro; más provincias en 2011 y 2013). Redes 2 desde fines de 2014/2015. Redes 3 (préstamo 3772/OC-AR) desde mayo/junio de 2017.

## Muestreo de la ENFR (de los documentos de base usuario INDEC 2005, 2009, 2013 y 2018)
- Ningun documento lista las localidades muestreadas ni da nombres de las unidades primarias. Solo describen el diseno: polietapico, 4 etapas (UPS/aglomeracion, radios censales, viviendas, persona por tabla de Kish), poblacion de localidades de 5.000 o mas habitantes, dominios por provincia (25 jurisdicciones), seis regiones, tamano de localidad y los aglomerados grandes.
- **2005**: Marco de Muestreo Nacional Urbano; 114 aglomeraciones de 420 del universo (44 incorporadas de facto: ciudades de 100.000 o mas); minimo 12 radios censales por unidad primaria. **2009**: MMNV; 166 aglomeraciones (72 de facto); la primera etapa son departamentos o partidos; Buenos Aires subio de 4.998 a 9.134 viviendas. **2013**: UPS = aglomerados censales (los grandes con probabilidad 1, el resto proporcional a la poblacion), 46.555 viviendas. **2018**: el manual remite a la Nota tecnica N.2 de INDEC (no esta en el repo) y no describe el diseno.
- Identificadores en las bases (no hay diccionario codigo -> nombre): 2005 `nuevaarea` (826 areas; en 01 se renombra `etapa1`); 2009 `etapa1` (152 UPS) y `agl_urb` (8); 2013 `cod_etapa_1` (206 UPS), `cod_etapa_2` (411) y `cod_etapa_3`; 2018 solo `aglomerado`, `tamanio_aglomerado`, `localidades_150` y `submuestra` (sin `etapa1`).
- En la base analitica el codigo de UPS (provincia x `etapa1`) no se repite entre provincias. `plan_redes` es mixto dentro de la UPS en 39 de 152 UPS en 2009 (alrededor de la mitad de las observaciones) y en 17 de 206 en 2013 (alrededor de 38%); no hay codigos comunes entre 2009 y 2013 (el 01 reescala los codigos de forma distinta por ola), asi que las UPS no se pueden seguir entre olas sin una concordancia de INDEC.
- Pendiente: pedir a INDEC la concordancia codigo de UPS -> localidad o departamento por ola, y `plan_redes` de 2005; la UPS seria el cluster natural para el error estandar.
