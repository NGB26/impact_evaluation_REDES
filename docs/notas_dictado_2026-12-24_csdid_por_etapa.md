# Notas dictadas el 2026-12-24: DiD por etapa de REDES (para trabajar mañana)

Origen: dictado por voz de N. García Balus (transcripción automática, sin revisar; el último párrafo quedó cortado). **No se implementó nada.** Este archivo es solo el insumo de la próxima sesión. Lo dictado está en la sección 1; las secciones 2 y 3 son observaciones y preguntas de Claude, marcadas como tales.

## 1. Lo dictado

### 1.1 Punto de partida
- Se parte de la evaluación del `main_dofile.do`, que daba resultados buenos o relativamente buenos.
- Hay que sumar dos consideraciones a lo que se hizo en los do-files 05 a 07.

### 1.2 Las tres etapas son intervenciones sobre localidades distintas
- REDES 1, REDES 2 y REDES 3 se implementan sobre **localidades distintas**.
- Por lo tanto, en un Callaway & Sant'Anna (CS) hay que comparar **siempre dentro de la misma etapa**. Si se van agregando etapas nuevas a la misma estimación, se compara contra poblaciones nuevas que antes no estaban incluidas.
- Consecuencia: el tratamiento es distinto, la adopción puede ser distinta y los efectos pueden salir negativos solo por composición.
- Además, REDES 2 y REDES 3 se implementan en provincias que **ya tienen experiencia previa** con REDES 1. Pueden funcionar mejor y mostrar efectos más altos. Son efectos de intervenciones distintas, no dinámicos de una misma.

### 1.3 Qué implementar
1. **CS usando solo REDES 1, con tratamiento binario.**
2. Tratamiento **binario** (REDES / no REDES) **según la etapa** a la que pertenece la localidad, no continuo:
   - REDES 1 se compara con REDES 1 todavía no tratado (previo) y con no REDES.
   - REDES 2 se compara con REDES 2 todavía no tratado y con no REDES.
   - Lo mismo para REDES 3.
   - Nunca se compara una etapa con otra. "Lo podemos comparar", pero no como medida de intensidad ni de efecto dinámico.
3. **No usar tratamiento continuo** (dosis, meses de exposición): se duda de que aporte algo, porque la intensidad queda identificada perfectamente dentro de cada ola y cada provincia tiene una intensidad distinta. No se están midiendo intensidades ni efectos dinámicos, porque son intervenciones distintas.
4. **Modelos logit** como test de robustez posterior: muchos outcomes son dicotómicos. Es un detalle para después.
5. Un **estimador de Callaway & Sant'Anna** (el dictado se corta acá y no queda claro si es el mismo del punto 1 o una variante; ver preguntas).
6. Tener presentes **Goodman-Bacon (2021)**, **Callaway & Sant'Anna (2021)** y cualquier extensión reciente de la literatura de DiD, para no hacer comparaciones inválidas.

## 2. Observaciones de Claude (a discutir)

1. **Esto cambia lo que se eliminó antes.** El 2026-12-23 se sacó el `csdid` por etapa de los do-files 05 y 06. Ahora se pide volver a un `csdid` separado por etapa, pero con otro diseño: binario, una etapa por vez y con control `nevertreated` más `notyet` de la misma etapa. Conviene dejarlo en un do-file nuevo y no tocar el 05 ni el 06.
2. **El `notyet` de la misma etapa puede no existir con estas olas.** Según las fechas del Excel (DECISIONES.md, 2026-12-21, lectura sin ejecutar), casi toda la etapa 1 entra antes del campo 2013 y casi toda la etapa 2 y 3 entra antes del campo 2018. Con olas 2009, 2013 y 2018, dentro de una etapa casi todas las provincias entran entre las mismas dos olas. El único "todavía no tratado" de la misma etapa serían sus propias observaciones de 2009, que es el pre-período. En la práctica el control efectivo sería `plan_redes == 0`. Hay que verificar con `tab` de `gvar` por etapa.
3. **Pre-períodos.** Etapa 1: un solo pre-período (2009), sin prueba de pre-trends (DECISIONES.md, 2026-12-21 (d)). Etapa 2 y 3: dos pre-períodos (2009 y 2013).
4. **Muestra por etapa.** Para la etapa k hay que quedarse con `plan_redes == k` y `plan_redes == 0`, y dejar afuera las otras etapas. Es lo mismo que pide la nota y evita que el control tenga localidades que están en otra etapa de REDES. En 2013-2018 la etapa 1 ya está tratada, así que no sirve como control de la etapa 2.
5. **Los controles `plan_redes == 0` son pocos** (2.395 observaciones en la base completa 2009-2018 con 40+, 592 en 2013) y cambian de composición entre olas. Hay que verlo por etapa.
6. **Logit.** Con `csdid` no es trivial: `method(dripw)` usa un logit para el propensity, pero el outcome se modela lineal. Un logit del outcome sería otra especificación (por ejemplo `margins`). Es robustez, como se dijo.
7. **Extensiones a considerar de la literatura** (citadas de memoria, sin verificar; se buscan mañana con enlace al paper):
   - Goodman-Bacon (2021), *Journal of Econometrics* 225(2): 254-277, doi 10.1016/j.jeconom.2021.03.014: el TWFE usa como control a los ya tratados.
   - Callaway & Sant'Anna (2021), *Journal of Econometrics* 225(2): 200-230, doi 10.1016/j.jeconom.2020.12.001.
   - De Chaisemartin & D'Haultfœuille (`did_multiplegt_dyn`), Sun & Abraham (2021) y Roth, Sant'Anna, Bilinski & Poe (2023, revisión de la literatura). Ya están en `docs/` en parte.
   - Rambachan & Roth (2023) para sensibilidad a tendencias previas.

## 3. Preguntas abiertas para mañana
- ¿El "otro estimador de Callaway & Sant'Anna" del final es el mismo del punto 1.3.1, o es una variante (por ejemplo `notyet` contra `nevertreated`, o con covariables)?
- ¿Se mantiene `did_multiplegt_dyn` como estimador principal (CLAUDE.md) o pasa a ser robustez? ¿Se corre también por etapa?
- ¿Se mantiene el do-file 07 como está o se reorienta a este diseño?
- ¿Edad mínima 18 también en esta versión?
- ¿Qué hacemos con el binario pooled de las tres etapas del 07 (columnas A y D)? ¿Queda solo como referencia con la advertencia de composición?
- ¿Se agrega la fecha de ingreso por localidad (REDES 1 en Buenos Aires: dos fechas) para definir mejor el `gvar` de la etapa 1?
