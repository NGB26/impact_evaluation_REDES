import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
import numpy as np, pandas as pd, warnings; warnings.filterwarnings('ignore')
import cs2
from cs2 import attgt, dyn, boot
b=pd.read_pickle('rep/main_base.pkl')
n=pd.read_pickle('rep/analitica_nueva.pkl')[['id','year','trat_diab']].rename(columns={'trat_diab':'trat_diab_corr'})
b=b.merge(n,on=['id','year'],how='left')
b.loc[b.year==2005,'trat_diab_corr']=b.loc[b.year==2005,'trat_diab']
b['gvar']=b.t_gvar
s=b[(b.cobertura==0)&(b.edad>40)].copy()
outs={'presion':'Medición de presión','trat_hiper':'Tratamiento de hipertensión','glucemia':'Medición de glucemia','trat_diab':'Tratamiento de diabetes (main_dofile)','trat_diab_corr':'Tratamiento de diabetes (2018 corregido)'}
# spec A: sin covariables, sin pesos
sa=s.copy(); sa['_w']=1.0
# spec B: i.sexo##i.edad_grupo i.secundario i.ingreso##i.laboral, [w=ponderador], dr
sb=s.dropna(subset=['sexo','edad_grupo','secundario','ingreso','laboral']).copy()
X=pd.DataFrame(index=sb.index)
def inter(a,c): 
    A=pd.get_dummies(sb[a],prefix=a,drop_first=True).astype(float); C=pd.get_dummies(sb[c],prefix=c,drop_first=True).astype(float)
    return pd.concat([A,C]+[ (A[i]*C[j]).rename(f'{i}x{j}') for i in A for j in C],axis=1)
X=pd.concat([inter('sexo','edad_grupo'),inter('ingreso','laboral'),sb[['secundario']].astype(float)],axis=1)
X=X.loc[:,X.std()>0]; xcols=list(X.columns); sb=pd.concat([sb,X],axis=1); sb['_w']=sb.ponderador.astype(float)
res=[]
for spec,(d,xc,B) in {'A':(sa,[],300),'B':(sb,xcols,150)}.items():
    for y,lab in outs.items():
        pt=dyn(attgt(d,y,xc)); se,E=boot(d,y,xc,B=B)
        for e in pt.index: res.append(dict(spec=spec,y=y,label=lab,e=int(e),att=pt[e],se=se.get(e,np.nan)))
        print(spec,y,'ok',flush=True)
R=pd.DataFrame(res); R['lo']=R.att-1.96*R.se; R['hi']=R.att+1.96*R.se
R.to_pickle('rep/res_main.pkl'); R.round(4).to_csv('rep/res_main.csv',index=False)
Ns=pd.DataFrame({'A':s.groupby('year').size(),'B':sb.groupby('year').size()}); print(Ns)
