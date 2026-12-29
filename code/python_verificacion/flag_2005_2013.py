# Exploratorio: DiD 2005-2013 con la marca de cobertura_redes de INDEC (misma clasificacion en 2005 y 2013; en 2013 es un buen proxy de R1).
# Requiere main_base.pkl y analitica_v3.pkl (scratchpad). EE por provincia (t23), sin bootstrap. Sin contrastar con Stata.
import pandas as pd, numpy as np, statsmodels.api as sm
m=pd.read_pickle('rep/main_base.pkl'); m['year']=m.year.astype(int); m['prov']=m.provincia.astype(int); m['w']=pd.to_numeric(m.ponderador).astype(float)
a=pd.read_pickle('rep/analitica_v3.pkl'); a['year']=a.year.astype(int)
x=a[(a.year==2013)&a.plan_redes.notna()]; wt=pd.to_numeric(x.ponderador)
for lab,s in (('R1',x.plan_redes==1),('plan0',x.plan_redes==0),('R2/R3',x.plan_redes>=2)): print('2013 P(marca=1|',lab,')=',round(np.average(x[s].cobertura_redes==1,weights=wt[s]),2))
d=m[m.year.isin([2005,2013])&(m.cobertura==0)&(m.edad>=18)].copy(); d['flag']=(d.cobertura_redes_t==1)*1.0
d['hta_dx']=d.hipertenso; d['trat_hiper_inc']=d.hipertenso*d.trat_hiper.fillna(0)
d['w']=d.w/d.groupby('year').w.transform('mean'); d['post']=(d.year==2013)*1.0; d['did']=d.flag*d.post; d['sexo2']=(d.sexo==2)*1.0; d['edad2']=(d.edad/10)**2; d['edadsex']=d.edad*d.sexo2
d['cell']=d.prov.astype(str)+'_'+d.flag.astype(int).astype(str); rows=[]
for y in ['presion','hta_dx','trat_hiper_inc','glucemia','trat_hiper','trat_diab','colesterol','mamografia','papanicolaou']:
    for cov in (0,1):
        z=d.dropna(subset=[y,'secundario','edad'])
        X=pd.concat([z[['did','post']],pd.get_dummies(z.cell,drop_first=True).astype(float)]+([z[['edad','edad2','sexo2','edadsex','secundario']]] if cov else []),axis=1); X=sm.add_constant(X)
        r=sm.WLS(z[y],X,weights=z.w).fit(cov_type='cluster',cov_kwds={'groups':pd.factorize(z.prov)[0]},use_t=True)
        rows.append((y,'X1' if cov else 'X0',r.params['did'],r.bse['did'],r.pvalues['did'],len(z)))
print(pd.DataFrame(rows,columns=['y','cov','b','se','p','N']).round(3).to_string())
