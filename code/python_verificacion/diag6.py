import pandas as pd, numpy as np, warnings; warnings.filterwarnings('ignore')
a=pd.read_pickle('rep/analitica_v3.pkl'); a['year']=a.year.astype(int)
a=a[(a.year>=2009)&(a.d_valida==1)&(a.celda_cercana!=1)&(a.grupo_tipo!=4)&a.plan_redes.notna()&(a.cobertura==0)&(a.edad>=18)].copy(); a['prov']=a.provincia.astype(int)
def wm(g,y): g=g.dropna(subset=[y]); return np.average(g[y],weights=g.ponderador) if len(g) else np.nan
rows=[]
for y in ['trat_hiper','trat_hiper_inc','hta_dx','presion','trat_diab','colesterol']:
    for pr,lab in ((a.plan_redes==0,'plan 0'),(a.plan_redes==1,'R1'),(a.plan_redes==2,'R2'),(a.plan_redes==3,'R3')):
        d=a[pr]
        # composicion fija 2009: pesos provinciales de 2009 aplicados a las medias provinciales de cada ola
        w09=d[d.year==2009].groupby('prov').ponderador.sum(); w09=w09/w09.sum()
        r={'y':y,'grupo':lab}
        for yr in (2009,2013,2018):
            dy=d[d.year==yr].dropna(subset=[y]); pm=dy.groupby('prov').apply(lambda g:np.average(g[y],weights=g.ponderador))
            common=w09.index.intersection(pm.index); r[f'crudo{yr}']=wm(dy,y); r[f'fijo{yr}']=np.average(pm[common],weights=w09[common]/w09[common].sum()); r[f'n{yr}']=len(dy); r[f'nprov{yr}']=dy.prov.nunique()
        rows.append(r)
R=pd.DataFrame(rows); R['d_crudo_09_13']=R.crudo2013-R.crudo2009; R['d_fijo_09_13']=R.fijo2013-R.fijo2009; R['d_crudo_09_18']=R.crudo2018-R.crudo2009; R['d_fijo_09_18']=R.fijo2018-R.fijo2009
R.round(3).to_csv('rep/diag_series_18.csv',index=False)
print(R[R.y.isin(['trat_hiper','trat_hiper_inc'])][['y','grupo','crudo2009','crudo2013','crudo2018','d_crudo_09_13','d_fijo_09_13','d_crudo_09_18','d_fijo_09_18','n2009','n2013','n2018','nprov2009','nprov2013']].round(3).to_string())
# provincias en plan 0 por ola (peso)
p0=a[a.plan_redes==0].groupby(['year','prov']).ponderador.sum().unstack(0); p0=p0/p0.sum(); print('\nprov plan0: top peso por ola'); print(p0.fillna(0).round(3).sort_values(2009,ascending=False).head(8).to_string())
# efecto dejar una provincia afuera sobre cambio de plan 0 trat_hiper_inc / trat_hiper
for y in ['trat_hiper','trat_hiper_inc']:
    d=a[a.plan_redes==0]; ch={}
    for p in sorted(d.prov.unique()):
        e=d[d.prov!=p]; ch[p]=wm(e[e.year==2013],y)-wm(e[e.year==2009],y)
    s=pd.Series(ch); print(y,'plan0 cambio 09-13 sacando 1 provincia: min',s.min().round(3),'max',s.max().round(3),'| completo',round(wm(d[d.year==2013],y)-wm(d[d.year==2009],y),3))
