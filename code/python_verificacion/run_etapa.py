import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad'); sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
import numpy as np, pandas as pd, pyfixest as pf, warnings; warnings.filterwarnings('ignore')
from load import base
from wcbfast import wcb_fast
n=pd.read_pickle('rep/analitica_nueva.pkl')
new=['hta_dx','trat_hiper_inc','dm_dx','trat_diab_inc','glucemia_1a','trat_diab']
res=[]
for edad in (18,40):
    s=base(edad_min=edad); s['id']=s.id.astype('int64'); s['year']=s.year.astype(int)
    s=s.drop(columns=['trat_diab']).merge(n[['id','year']+new],on=['id','year'],how='left')
    s['prov']=s.provincia.astype(int); s['grupo']=s.grupo.astype(int)
    for k in (1,2,3):
        g=2 if k==1 else 3; ref=g-1
        d0=s[s.plan_redes.isin([0,k])].copy(); d0['tr']=(d0.plan_redes==k).astype(float)
        for o in ['presion','glucemia','trat_hiper','trat_diab']+new[:-1]:
            d=d0.dropna(subset=[o]).copy(); cols=[]
            for ol in (1,2,3):
                if ol==ref: continue
                c=f'tr_o{ol}'; d[c]=((d.ola==ol)&(d.tr==1)).astype(float); cols.append((ol,c))
            f=pf.feols(f'{o} ~ '+'+'.join(c for _,c in cols)+' | grupo + year',data=d,weights='ponderador',vcov={'CRV1':'prov'})
            t=f.tidy()
            for ol,c in cols:
                e=ol-g
                pw=np.nan
                if edad==18:
                    d['did']=d[c]; 
                    other=[x for _,x in cols if x!=c]
                    # p wild cluster bootstrap: ventana de dos olas (ref y ol)
                    dd=d[d.ola.isin([ref,ol])].copy(); dd['did']=dd[c]
                    try: pw=wcb_fast(dd,o,B=999)[2]
                    except Exception: pw=np.nan
                res.append(dict(edad=edad,etapa=k,y=o,e=e,ola=ol,N=int(f._N),att=t.loc[c,'Estimate'],se=t.loc[c,'Std. Error'],p=t.loc[c,'Pr(>|t|)'],p_wcb=pw))
R=pd.DataFrame(res); R['lo']=R.att-1.96*R.se; R['hi']=R.att+1.96*R.se
R.to_pickle('rep/res_etapa.pkl'); R.round(4).to_csv('rep/res_etapa.csv',index=False)
print(R[(R.edad==18)&R.y.isin(['presion','glucemia','trat_hiper','trat_diab'])].round(3).to_string(index=False))
