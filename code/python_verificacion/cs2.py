import numpy as np, pandas as pd, statsmodels.api as sm
def _wavg(x,w): return np.sum(x*w)/np.sum(w)
def drdid_rc1(y,post,D,X,w):
    """DR-DiD tradicional para corte transversal repetido (Sant'Anna y Zhao 2020, estimador rc1). X incluye constante."""
    ps=np.clip(sm.GLM(D,X,family=sm.families.Binomial(),freq_weights=w).fit().predict(X),1e-6,1-1e-6)
    def reg(mask):
        return sm.WLS(y[mask],X[mask],weights=w[mask]).fit().predict(X)
    mu_pre=reg((D==0)&(post==0)); mu_post=reg((D==0)&(post==1))
    mu=post*mu_post+(1-post)*mu_pre
    wtp=w*D*(1-post); wtq=w*D*post
    wcp=w*ps*(1-D)*(1-post)/(1-ps); wcq=w*ps*(1-D)*post/(1-ps)
    wd=w*D; wdt1=w*D*post; wdt0=w*D*(1-post)
    m=lambda wt,v: np.sum(wt*v)/np.sum(wt)
    e_tp=m(wtp,y-mu); e_tq=m(wtq,y-mu); e_cp=m(wcp,y-mu); e_cq=m(wcq,y-mu)
    dm=mu_post-mu_pre
    e_d=m(wd,dm); e_dt1=m(wdt1,dm); e_dt0=m(wdt0,dm)
    return (e_tq-e_tp)-(e_cq-e_cp)   # rc1 sin el termino de correccion (e_d-e_dt1)-(e_d-e_dt0), que no pertenece a rc1 (corregido 2026-12-29)
def attgt(d,y,xcols,t="time",g="gvar",w="_w",never=0):
    d=d.dropna(subset=[y]+list(xcols))
    ts=sorted(d[t].unique()); gs=sorted(x for x in d[g].unique() if x!=never); rows=[]
    for gg in gs:
        for tt in ts:
            base=gg-1 if tt>=gg else tt-1
            if base<min(ts) or base not in ts: continue
            sub=d[d[t].isin([tt,base])&((d[g]==gg)|(d[g]==never)|(d[g]>max(tt,base)))]
            D=(sub[g]==gg).values.astype(float); post=(sub[t]==tt).values.astype(float)
            if D.sum()==0 or (1-D).sum()==0: continue
            X=sm.add_constant(sub[xcols].values.astype(float),has_constant='add') if xcols else np.ones((len(sub),1))
            ng=(d[g]==gg).sum()
            try: a=drdid_rc1(sub[y].values.astype(float),post,D,X,sub[w].values.astype(float))
            except Exception: continue
            rows.append(dict(g=gg,t=tt,e=tt-gg,att=a,n_g=ng))
    return pd.DataFrame(rows)
def dyn(tab):
    return pd.Series({e:np.average(gp.att,weights=gp.n_g) for e,gp in tab.groupby('e')})
def boot(d,y,xcols,B=200,seed=123,cl='provincia',**kw):
    rng=np.random.default_rng(seed); ids=d[cl].unique(); grp={k:v for k,v in d.groupby(cl)}; est=[]
    for b in range(B):
        s=rng.choice(ids,size=len(ids),replace=True)
        db=pd.concat([grp[k] for k in s],ignore_index=True)
        try: est.append(dyn(attgt(db,y,xcols,**kw)))
        except Exception: pass
    E=pd.concat(est,axis=1); return E.std(axis=1),E
