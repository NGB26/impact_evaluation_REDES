import sys,time; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
import numpy as np, pandas as pd, statsmodels.api as sm, warnings; warnings.filterwarnings('ignore')
from v3 import pair, SPECS, PRIM, PLA, X1, X2
from cs2 import drdid_rc1
def est(d,y,xc,B,seed=5):
    d=d.dropna(subset=[y]); 
    def one(dd):
        D=dd.tr.values; post=dd.post.values; X=sm.add_constant(dd[xc].values.astype(float),has_constant='add') if xc else np.ones((len(dd),1))
        return drdid_rc1(dd[y].values.astype(float),post,D,X,dd.ponderador.values.astype(float))
    b=one(d); rng=np.random.default_rng(seed); grp={k:v for k,v in d.groupby('prov')}; ids=np.array(list(grp)); bs=[]
    for _ in range(B):
        s=rng.choice(ids,size=len(ids),replace=True); db=pd.concat([grp[k] for k in s],ignore_index=True)
        try: bs.append(one(db))
        except Exception: pass
    bs=np.array(bs); se=np.nanstd(bs,ddof=1); return b,se,np.nanpercentile(bs,2.5),np.nanpercentile(bs,97.5),len(bs)
rows=[]; t0=time.time()
for e in (int(sys.argv[1]),):
    for (cid,an,cl,tg,ct,y0,y1,rol) in SPECS:
        d=pair(tg,ct,y0,y1,e); dp=d[d.pub==1]
        for y in PRIM+PLA:
            for nm,xc in (('DR-X0',[]),('DR-X1',X1),('DR-X2',X2)):
                try:
                    b,se,lo,hi,nb=est(dp,y,xc,99); rows.append(dict(edad=e,cid=cid,analisis=an,control=cl,y0=y0,y1=y1,rol=rol,y=y,est=nm,b=b,se=se,lo_boot=lo,hi_boot=hi,nboot=nb,N=len(dp.dropna(subset=[y]))))
                except Exception as ex: print('fail',e,cid,y,nm,ex)
        print(e,cid,round(time.time()-t0),flush=True); pd.DataFrame(rows).round(5).to_csv('rep/res_v4_dr_%d.csv'%e,index=False)