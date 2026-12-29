import numpy as np, pandas as pd
def wmean(y,w): return np.sum(y*w)/np.sum(w)
def attgt_table(d, y, t='time', g='gvar', w=None, never=0):
    """ATT(g,t) repeated cross-sections, sin covariables, base 'varying', control = never + not-yet (g' > max(t,base))."""
    d=d.dropna(subset=[y]).copy(); d['_w']=1.0 if w is None else d[w].astype(float)
    ts=sorted(d[t].unique()); gs=sorted(x for x in d[g].unique() if x!=never)
    rows=[]
    for gg in gs:
        for tt in ts:
            base = gg-1 if tt>=gg else tt-1
            if base<min(ts) or base not in ts: continue
            ctrl=((d[g]==never)|(d[g]>max(tt,base)))&(d[g]!=gg)
            a=d[(d[g]==gg)]; c=d[ctrl]
            try:
                att=(wmean(a[a[t]==tt][y],a[a[t]==tt]._w)-wmean(a[a[t]==base][y],a[a[t]==base]._w))-(wmean(c[c[t]==tt][y],c[c[t]==tt]._w)-wmean(c[c[t]==base][y],c[c[t]==base]._w))
            except ZeroDivisionError: continue
            rows.append(dict(g=gg,t=tt,e=tt-gg,att=att,n_g=len(a)))
    return pd.DataFrame(rows)
def dynamic(tab):
    out=[]
    for e,gp in tab.groupby('e'):
        out.append(dict(e=e,att=np.average(gp.att,weights=gp.n_g)))
    return pd.DataFrame(out)
def cluster_boot(d,y,cl='provincia',B=500,seed=123,**kw):
    rng=np.random.default_rng(seed); ids=d[cl].unique(); grp={k:v for k,v in d.groupby(cl)}
    est=[]
    for b in range(B):
        s=rng.choice(ids,size=len(ids),replace=True)
        db=pd.concat([grp[k] for k in s],ignore_index=True)
        try: est.append(dynamic(attgt_table(db,y,**kw)).set_index('e').att)
        except Exception: pass
    E=pd.concat(est,axis=1)
    return E.std(axis=1), E
