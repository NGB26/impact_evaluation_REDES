"""Diagnostico del coeficiente previo 2005->2009 en IMPACT_EVALUATION.do.
Uso: python diag_2005.py <enfr_analitica.dta>
Replica gvar_r1, calcula los pre-coeficientes (CS sin covariables, medias ponderadas,
cobertura==0) y emula en 2009 la composicion de la marca INDEC de 2005 usando
P(marca=1 | plan_redes, provincia) de 2013 (supuesto no verificable para 2005)."""
import sys
import numpy as np
import pandas as pd

a = pd.read_stata(sys.argv[1], convert_categoricals=False)
a["ponderador"] = a.ponderador.astype(float)
a["year"] = a.year.astype(int)

e = pd.Series(np.nan, index=a.index)
e[(a.cobertura_redes == 1) & (a.year == 2005)] = 1
e[a.plan_redes == 1] = 1
e[(a.plan_redes == 0) | ((a.cobertura_redes == 2) & (a.year == 2005))] = 0
g = a.gvar.where(a.plan_redes == 1).groupby(a.provincia).transform("max")
a["gv"] = np.where(e == 0, 0, np.where(e == 1, g, np.nan))
a["gv"] = a.gv.replace({2013: 3, 2018: 4})


def media(d, y):
    d = d.dropna(subset=[y])
    return np.average(d[y], weights=d.ponderador) if len(d) else np.nan


def pre(t, c, y):
    f = lambda d, yr: media(d[d.year == yr], y)
    return (f(t, 2009) - f(t, 2005)) - (f(c, 2009) - f(c, 2005))


etapa = lambda s: np.select([s == 1, s == 0], ["R1", "P0"], "R23")
r = a[(a.year == 2013) & a.plan_redes.notna()]
r = r.assign(p=etapa(r.plan_redes), mk=(r.cobertura_redes == 1) * r.ponderador)
x = r.groupby("p")[["mk", "ponderador"]].sum()
pm = x.mk / x.ponderador
x = r.groupby(["provincia", "p"])[["mk", "ponderador"]].sum()
pp = x.mk / x.ponderador
print("P(marca=1 | plan) 2013:", pm.round(3).to_dict())

pub = a[a.cobertura == 0]
d9 = pub[(pub.year == 2009) & pub.plan_redes.notna()]
d9 = d9.assign(p=etapa(d9.plan_redes))
pi = np.array([pp.get((v, k), pm[k]) for v, k in zip(d9.provincia, d9.p)])
t05 = pub[(pub.year == 2005) & (pub.gv == 3)]
c05 = pub[(pub.year == 2005) & (pub.gv == 0)]
base_t = pd.concat([t05, d9[d9.p == "R1"]])
base_c = pd.concat([c05, d9[d9.p == "P0"]])
mix_c = pd.concat([c05, d9[d9.p != "R1"]])
emu_t = pd.concat([t05, d9.assign(ponderador=d9.ponderador * pi)])
emu_c = pd.concat([c05, d9.assign(ponderador=d9.ponderador * (1 - pi))])

print("Medias 2009 por etapa")
ys = ["hta_dx", "presion", "trat_hiper", "trat_hiper_inc", "colesterol"]
print(pd.DataFrame({k: {y: media(z, y) for y in ys} for k, z in d9.groupby("p")}).round(3))
print(pd.DataFrame({y: {"base": pre(base_t, base_c, y),
                        "control 2009 = P0+R23": pre(base_t, mix_c, y),
                        "emula marca en 2009": pre(emu_t, emu_c, y)} for y in ys}).T.round(4))
print("Cohorte 4 (observaciones por provincia y ola):")
print(a[a.gv == 4].groupby(["provincia", "year"]).size())
