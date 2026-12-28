# Estrategia de evaluación: DiD binario por etapa de REDES

Fecha: 2026-12-24. Estado: **propuesta para confirmar** (no probada en Stata). Surge del dictado del investigador (`docs/notas_dictado_2026-12-24_csdid_por_etapa.md`), de un diseño del subagente `senior-microeconomist` y de una revisión del `revisor-econometrico`. Script: `code/08_csdid_por_etapa.do`. Outcomes nuevos: `code/01_enfr_unificada.do`.

Convención de evidencia: **[L]** lectura de código o documentos del repo; **[S]** salida de Stata corrida por el investigador el 2026-12-23 (muestra 40+); **[M]** manuales INDEC; **[NV]** no verificado (comportamiento de comandos o literatura, de memoria).

## 1. Idea central

REDES 1, 2 y 3 son intervenciones sobre localidades distintas. Se estima **una etapa por vez**: etapa k contra `plan_redes == 0`, con tratamiento binario, sin dosis y sin promediar efectos entre etapas. Una etapa nunca es control de otra. Los efectos de R2 y R3 no son "efectos dinámicos de R1": son intervenciones distintas, en provincias que ya tenían experiencia con R1.

## 2. Qué se identifica en cada etapa con las olas 2009, 2013 y 2018

| Etapa | Cohorte (`gvar` de 04) | Pre-períodos | Control efectivo | Post |
|---|---|---|---|---|
| R1 | 2013. La Pampa (ingreso 2013-11-21): 2018. Santa Fe (2013-11-11): 2013 | solo 2009 | `plan_redes == 0` | 2013 y 2018 |
| R2 | 2018 | 2009 y 2013 | `plan_redes == 0` | 2018 |
| R3 | 2018, salvo `grupo_tipo == 4` (Buenos Aires R3, ingreso 2019-03; verificado con `enfr_analitica.dta`, San Luis y Tierra del Fuego R3 no existen como celdas) | 2009 y 2013 | `plan_redes == 0` | 2018 (exposición 0-7 meses) |

[L] DECISIONES.md 2026-12-21 y 2026-12-22. Corrección respecto de una versión previa de esta tabla: **Santa Fe R1 es cohorte 2013**, no 2018 (la regla es `fecha_enc >= fecha_ingreso`, con campo al 2013-11-15). La Pampa y Santa Fe son `celda_cercana` y salen en la base principal.

- **El "todavía no tratado de la misma etapa" casi no existe.** Dentro de cada etapa casi todas las provincias entran entre las mismas dos olas, así que no hay escalonamiento. El único candidato genuino es `grupo_tipo == 4` en R3 (tres provincias, con riesgo de anticipación: el Convenio Marco antecede al ingreso). En la práctica, el "previo" de la misma etapa es su propio pre-período y el control efectivo es `plan_redes == 0`.
- **Con una cohorte por etapa y control nunca tratado, Goodman-Bacon colapsa** a "tratado contra nunca tratado": no hay comparaciones con ya tratados.
- **Comparaciones que hay que prohibir:** R1 como control de R2 o R3 en 2013-2018 (ya tratada); R2 o R3 como control de R1 en 2018 (tratadas); promediar ATT de etapas distintas (`estat simple` sobre una muestra pooled); `grupo_tipo == 4` como "nunca tratado" en R1 o R2. Esa comparación prohibida está en los 2x2 "1 vs 2" de 2013-2018 del do-file 05 (el propio do-file la advierte).
- **El binario pooled del 07 (columnas A y D) no tiene control contaminado** (con 2009 y 2018 sin `grupo_tipo == 4` todos los controles son `plan_redes == 0`), pero promedia efectos de etapas distintas: es un problema de interpretación, no de validez de la comparación.
- **Precisión sobre el pedido.** Un `csdid` con `gvar` por cohorte ya es específico por cohorte en cada ATT(g,t). El problema de composición viene de agregar entre etapas y del TWFE pooled. Se corre por etapa igual, porque la muestra (`plan_redes` en {k, 0}) deja claro el estimando.
- **Dinámica.** "No hay efectos dinámicos" vale *entre* etapas. Dentro de R1, ATT(2013,2013) y ATT(2013,2018) son la misma intervención con distinta exposición: ese event study es legítimo (cuidado: un paso de evento son cinco años calendario).
- **Comparar el ATT de R2 con el de R1** para medir "experiencia previa" no identifica nada causal (se confunde con localidades, exposición y calendario). Es solo un contraste descriptivo.

## 3. Estimadores

1. **Principal: `csdid` por etapa**, corte transversal repetido (sin `ivar()`), `dripw` con `sexo2`, `edad`, `secundario` (covariables pre-tratamiento; `laboral`, `mala_salud`, `ingreso` y `cobertura` quedan afuera por ser posibles resultados de REDES), pesos `[iw=ponderador]`, `cluster(provincia)`. `time = ola` (1, 2, 3) y `g` = 2 o 3. `dripw` con covariables en corte repetido supone composición estable entre olas (Sant'Anna y Zhao 2020 [NV]), que acá es dudosa (ver riesgos).
2. **Variante sin covariables** (`method(reg)`): es una media de diferencias y se replica con `regress`. Se lee como "el otro CS" del dictado; **hay que confirmar con el investigador qué variante quiso decir.**
3. **Espejo 2x2 manual** con tres ventanas (2009-2013, 2009-2018, 2013-2018), `regress` con cluster, `boottest` (wild cluster restringido) y la versión con FE de celda (`reghdfe`, `absorb(grupo year)`).
4. **No agregados por ahora:** `did_multiplegt_dyn`, Sun-Abraham e imputación de Borusyak-Jaravel-Spiess. Con una cohorte por etapa y tratamiento absorbente coinciden esencialmente con el 2x2, así que serían sobre-ingeniería. `did_multiplegt_dyn` por etapa sirve solo como espejo y `placebo(1)` no se puede calcular en R1.
5. **Jerarquía.** CLAUDE.md dice "principal: `did_multiplegt_dyn`; robustez: CS". El argumento registrado era "tratamiento no absorbente y de intensidad variable", que ya no rige (absorbente desde 2026-12-21, binario ahora). Se propone **CS principal y `did_multiplegt_dyn` espejo**; **la decisión es del investigador**, y de aceptarse hay que actualizar CLAUDE.md y PLAN.md (F4/F5).
6. `notyet` solo cambia algo si se conserva La Pampa (R1) o `grupo_tipo == 4` (R3); con una cohorte da lo mismo que `nevertreated`, así que no se corre por defecto.
7. **Período base de `csdid`** [NV]: depende de la versión (según [psantanna.com/csdid/news.html](https://psantanna.com/csdid/news.html), en la 2.x el período base por defecto es el universal y en la 1.82 era varying). Con tres olas solo importa para el pre de la cohorte 2018: con base universal es 2009→2013 y con base varying 2013→2009. **Cambia el signo, no la magnitud**, y explica por qué el placebo de `did_multiplegt_dyn` (-0,19) y x13_2 (+0,24) de `trat_hiper` apuntan en la misma dirección. El do-file registra la versión (`which csdid`).

## 4. Pre-trends

- **R1:** un solo pre-período (2009): no hay prueba de tendencias previas ni Rambachan-Roth. Hay que declararlo. Alternativas: (i) placebo de outcome (débil); (ii) el contraste 2009→2013 de R2 y R3 contra `plan_redes == 0`, que usa el mismo control y la misma ventana (ventana 1-2 del espejo); (iii) 2005→2009 provincial con `cobertura_redes` (otra unidad; sigue pendiente).
- **R2 y R3:** hay un coeficiente pre (2009 vs 2013). Rambachan-Roth con un solo coeficiente pre se puede calcular; la restricción de magnitud relativa es la más natural y la de suavidad exige reescalar por 4 y 5 años de separación entre olas [NV]. Un pre no significativo no prueba tendencias paralelas (poca potencia).
- **Hallazgo de las salidas del 2026-12-23 que condiciona todo [S].** En `trat_hiper`, el control (`plan_redes == 0`) cae 0,116 entre 2009 y 2013 (p = 0,043), y R2, que todavía no estaba tratada, "sube" contra él +0,196 (p = 0,002). R1 contra el mismo control da +0,155 (p = 0,053). El "efecto" de R1 sobre `trat_hiper` en 2013 no se distingue de un quiebre del control. El `csdid` por etapa contra `plan_redes == 0` hereda este problema, no lo resuelve. No presentar `trat_hiper` 2013 como efecto de R1 sin este contraste al lado.
- **No hay respaldo para atribuir ese placebo a selección post-tratamiento**: compara 2009 y 2013, antes de que R2 y R3 ingresen. Candidatos: derrames de R1 sobre el control, composición cambiante del control o ruido.

## 5. Outcomes

- **Tamizaje, no control:** `presion` ("se tomó la presión en el último año", media ~0,8) y `glucemia` ("alguna vez medida", media ~0,76 en 40+; stock acumulado, con techo). Replican a Ferrante, pero no miden control.
- **Condicionados al diagnóstico:** `trat_hiper` y `trat_diab` (N de 400 a 1.300 en las salidas previas; en `plan_redes == 0` hay 75 observaciones de `trat_diab` en 2013 [S], así que no sostiene un análisis por etapa).
- **Nuevos, en `01_enfr_unificada.do` (2009, 2013, 2018):**
  - `hta_dx`: diagnóstico de hipertensión (`biha03 == 2`, "más de una vez"); quien nunca se tomó la presión cuenta como 0. **Signo ambiguo** (más detección o más enfermedad).
  - `trat_hiper_inc`: `trat_hiper`, con 0 para quien no tiene diagnóstico o nunca se midió. Sin selección por diagnóstico, pero mezcla detección y tratamiento.
  - `dm_dx` (`bidi01 == 1`, incluye diabetes gestacional; sensibilidad: excluir `bidi02 == 1`) y `trat_diab_inc`.
  - `glucemia_1a`: glucemia medida en el último año (código 1 de `bidi05`; `bidi07` en 2018), con menos techo que `glucemia`.
- `diabetes = (trat_diab != .)` de 01 **no es diagnóstico** (es "tiene dato de tratamiento", solo 2013): no usarla.
- El tratamiento se pregunta "en estos momentos" en 2009 y 2013 y "en las últimas dos semanas" en 2018 [M]. Se cancela solo si afecta igual a tratados y controles.

## 6. Inferencia y potencia

- Clusters: provincias con celda de la etapa k y con control (el do-file las cuenta por outcome). De las categorías absorbidas en las salidas del 2026-12-23 se deduce unas 18-20 provincias con R1 o R2 y control [S, deducción a confirmar con `tab`]; R3 no se puede deducir. El riesgo es la heterogeneidad de tamaño (Buenos Aires) y las celdas chicas, más que el número de clusters.
- `wboot` de `csdid` es un bootstrap multiplicador sobre funciones de influencia, no el wild cluster restringido de Cameron-Gelbach-Miller. **Inferencia principal: `boottest` sobre el espejo 2x2**; `wboot` como complemento [NV].
- Las tres etapas comparten el control, así que sus errores están correlacionados: no son tres evidencias independientes. Fijar de antemano outcomes principales o ajustar por comparaciones múltiples.
- **Potencia:** MDE ≈ 2,8 × SE observado. Con los SE de `trat_hiper` de las salidas previas (0,069-0,076 en 2x2 contra control, con 40+), el MDE ronda 0,19-0,21 [S]. Con 18+ hay que recalcular.

## 7. Logit (robustez posterior, como se pidió)

- `csdid` no tiene modelo no lineal del outcome (`dripw` usa logit solo para el propensity).
- Alternativa coherente: DiD no lineal de Wooldridge (2023), con efectos de grupo (tratado/control) y ola, no de celda (N chico por celda y predicción perfecta):
  ```stata
  gen byte did = tr*post
  logit y i.tr i.post i.did [pw=ponderador], vce(cluster provincia)
  margins, dydx(did) subpop(if tr==1 & post==1) vce(unconditional)
  ```
  Con covariables, interactuarlas con `tr` y `post`. No usar `margins r.tr#r.post`: es la diferencia cruzada de probabilidades, no el ATT bajo tendencias paralelas en el índice [NV].
- **No es un chequeo de forma funcional, es otra identificación:** supone tendencias paralelas en el índice (log-odds), que en general no se cumplen a la vez que las lineales (Roth y Sant'Anna 2023 [NV]). El coeficiente de la interacción no es el efecto marginal (Ai y Norton 2003 [NV]). Mirar los niveles base: `glucemia` ronda 0,8.
- Ferrante usa `logistic` con `redes2013*year` y cluster `etapa1` (`analysis2005-09-13.do`, líneas 891 y 901): sirve de puente.

## 8. Riesgos que condicionan la lectura

1. **El control cambia de composición entre olas** [S, 40+]: `plan_redes == 0` tiene 1.002 observaciones en 2009, 592 en 2013 y unas 801 en 2018 (por resta); R3 crece de 528 a 682. El N idéntico de 2013 y 2018 (3.491) no parece una base duplicada, porque la distribución por etapa difiere. El do-file imprime el balance por ola y etapa.
2. **`cobertura == 0` no es la misma población entre olas** [M, L]: en 2018 el código 1 incluye "servicio de emergencia médica", mientras que en 2009 "sólo servicio de emergencia" es código 5 y va a `cobertura = 0` (`01`, línea ~167); en 2013 y 2018 Ns/Nc y missing también van a 0. Además, filtrar por cobertura selecciona por un posible resultado de REDES. Pendiente: armonizar o, como mínimo, medir el cambio y declararlo.
3. **Derrames:** controles y tratados conviven en las mismas provincias; si REDES mejora la provincia entera, el efecto se sesga hacia cero.
4. **Efecto acumulado:** R2 y R3 ingresan en provincias con R1 activa; su ATT es el efecto adicional dado R1, y el control pudo recibir derrames de R1.
5. **Edad 18+ diluye** el efecto en `presion` y `glucemia`; `secundario` puede no estar completo a los 18-24. Reportar 18+ y 40+.

## 9. Decisiones que le tocan al investigador

1. ¿CS como estimador principal y `did_multiplegt_dyn` como espejo? (actualizar CLAUDE.md y PLAN.md si sí).
2. Edad mínima: 18 (la nueva) o 40 (CLAUDE.md, Ferrante). El script usa el global `edad_min`.
3. Outcomes principales (`presion`, `glucemia`, `trat_hiper`, `trat_diab` o los nuevos sin selección).
4. `grupo_tipo == 4` en R3: afuera en la base; sensibilidad con `incl_tipo4 = 1`.
5. Qué es "el otro estimador de Callaway & Sant'Anna" del final del dictado.

## 10. Referencias

Verificadas con búsqueda por el subagente (con enlace):
- Wooldridge, J. M. (2023), "Simple approaches to nonlinear difference-in-differences with panel data", *The Econometrics Journal* 26(3): C31-C66, doi 10.1093/ectj/utad016. [IDEAS](https://ideas.repec.org/a/oup/emjrnl/v26y2023i3pc31-c66..html)
- Sant'Anna, P. H. C. y Zhao, J. (2020), "Doubly robust difference-in-differences estimators", *Journal of Econometrics* 219(1): 101-122, doi 10.1016/j.jeconom.2020.06.003. [EconPapers](https://econpapers.repec.org/RePEc:eee:econom:v:219:y:2020:i:1:p:101-122)
- Rambachan, A. y Roth, J. (2023), "A more credible approach to parallel trends", *Review of Economic Studies* 90(5): 2555-2591 (DOI sin confirmar). [EconPapers](https://econpapers.repec.org/RePEc:oup:restud:v:90:y:2023:i:5:p:2555-2591.)
- Borusyak, K., Jaravel, X. y Spiess, J. (2024), "Revisiting event-study designs: robust and efficient estimation", *Review of Economic Studies* 91(6): 3253-3285, doi 10.1093/restud/rdae007. [EconPapers](https://econpapers.repec.org/RePEc:oup:restud:v:91:y:2024:i:6:p:3253-3285.)
- Roth, J., Sant'Anna, P. H. C., Bilinski, A. y Poe, J., "What's trending in difference-in-differences? A synthesis of the recent econometrics literature" ([arXiv 2201.01194](https://arxiv.org/pdf/2201.01194); versión publicada en *Journal of Econometrics* 2023, de memoria).
- Noticias de versiones de `csdid`: [psantanna.com/csdid/news.html](https://psantanna.com/csdid/news.html).

Citadas de memoria, sin verificar en esta sesión:
- Goodman-Bacon, A. (2021), *Journal of Econometrics* 225(2): 254-277, doi 10.1016/j.jeconom.2021.03.014.
- Callaway, B. y Sant'Anna, P. H. C. (2021), *Journal of Econometrics* 225(2): 200-230, doi 10.1016/j.jeconom.2020.12.001.
- Sun, L. y Abraham, S. (2021), *Journal of Econometrics* 225(2): 175-199.
- Roth, J. y Sant'Anna, P. H. C. (2023), "When is parallel trends sensitive to functional form?", *Econometrica*.
- Ai, C. y Norton, E. (2003), *Economics Letters*; Cameron, Gelbach y Miller (2008), *Review of Economics and Statistics*; MacKinnon y Webb (2018), *The Econometrics Journal*; Roodman, MacKinnon, Nielsen y Webb (2019), *Stata Journal* (`boottest`).
- Callaway, Goodman-Bacon y Sant'Anna (2024), NBER WP 32117 (documento de trabajo, no revisado).
- de Chaisemartin y D'Haultfœuille, `did_multiplegt_dyn` (*Review of Economics and Statistics*; volumen y DOI sin confirmar).

## 11. Límites de esta propuesta

No se corrió nada en Stata. Sin verificar: sintaxis y valores por defecto de `csdid`, `boottest` y `margins`; los conteos por celda con edad 18+; los números de clusters por etapa (deducidos de salidas con 40+).
