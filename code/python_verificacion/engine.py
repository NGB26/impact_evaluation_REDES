import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad'); sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
import numpy as np, pandas as pd, warnings; warnings.filterwarnings('ignore')
from load import base
from wcbfast import wcb_fast
INF=99
OUTS=['presion','glucemia','trat_hiper','trat_diab']
def load_all(edad_min=18):
    n=pd.read_pickle('rep/analitica_nueva.pkl'); n['id']=n.id.astype('int64')
    s=base(edad_min=edad_min); s['id']=s.id.astype('int64'); s['year']=s.year.astype(int)
    s=s.drop(columns=['trat_diab']).merge(n[['id','year','trat_diab']],on=['id','year'],how='left')
    b=pd.read_pickle('rep/main_base.pkl'); b=b[(b.year==2005)&(b.cobertura==0)&(b.edad>=edad_min)].dropna(subset=['sexo','edad','secundario']).copy()
    return s,b
def make_r1(s,b,notyet):
    """R1 tratado (g=3 en indice 1..4 = 2005..2018). Controles: plan_redes==0 (y no-R1 en 2005); R2/R3 como not-yet (g=4) solo si notyet."""
    tmap={2005:1,2009:2,2013:3,2018:4}
    r1p=set(s[(s.plan_redes==1)].provincia.astype(int))          # provincias con celda R1 en la muestra
    rows=[]
    x=s[s.plan_redes.notna()].copy(); x['t']=x.year.map(tmap); x['prov']=x.provincia.astype(int)
    x['cls']=np.select([x.plan_redes==1,x.plan_redes==0],[0,INF],default=4)
    # regla: R2/R3 ya activas (d_redes==1) no pueden ser control; en 2018 ya estan tratadas, la regla g>max(t,ref) las saca sola
    assert (x[x.plan_redes.isin([2,3])&(x.year<2018)].d_redes==0).all()
    z=b.copy(); z['t']=1; z['prov']=z.provincia.astype(int)
    z['cls']=np.where((z.cobertura_redes_t==1)&z.prov.isin(r1p),0,np.where(z.cobertura_redes_t==2,INF,-1))
    z=z[z.cls>=0]
    d=pd.concat([x[['prov','t','cls','ponderador']+OUTS],z[['prov','t','cls','ponderador']+OUTS]],ignore_index=True)
    if not notyet: d=d[d.cls.isin([0,INF])]
    return d
def make_r2(s,r1_incl,notyet):
    """R2 tratado (g=3 en indice 1..3 = 2009,2013,2018). Controles: plan 0, R3 (g=3, not-yet), R1 como control siempre (g=INF) o excluida."""
    tmap={2009:1,2013:2,2018:3}
    x=s[s.plan_redes.notna()].copy(); x['t']=x.year.map(tmap); x['prov']=x.provincia.astype(int)
    x['cls']=np.select([x.plan_redes==2,x.plan_redes==0,x.plan_redes==3,x.plan_redes==1],[0,INF,3,INF if r1_incl else -1],default=-1)
    x=x[x.cls>=0]
    if not notyet: x=x[x.cls.isin([0,INF])]
    return x[['prov','t','cls','ponderador']+OUTS]
def stats(d,y,P,T,K):
    dd=d.dropna(subset=[y]); Sy=np.zeros((len(P),len(T),len(K))); Sw=np.zeros_like(Sy)
    pi={p:i for i,p in enumerate(P)}; ti={t:i for i,t in enumerate(T)}; ki={k:i for i,k in enumerate(K)}
    g=dd.assign(wy=dd.ponderador*dd[y]).groupby(['prov','t','cls'])[['wy','ponderador']].sum().reset_index()
    for r in g.itertuples(): Sy[pi[r.prov],ti[r.t],ki[r.cls]]=r.wy; Sw[pi[r.prov],ti[r.t],ki[r.cls]]=r.ponderador
    return Sy,Sw
def att(Sy,Sw,T,K,m,t0,t1,notyet,gT):
    i0,i1=T.index(t0),T.index(t1); mx=max(t0,t1)
    valid=[j for j,k in enumerate(K) if k!=0 and ((k==INF) or (notyet and (k>mx if k!=INF else True)))]
    # k es el g de la clase de control (3 o 4 segun analisis); INF = nunca tratada
    mt=lambda i,js: (m@Sy[:,i,js].sum(1))/(m@Sw[:,i,js].sum(1)) if (m@Sw[:,i,js].sum(1))>0 else np.nan
    if not valid: return np.nan
    return (mt(i1,[0])-mt(i0,[0]))-(mt(i1,valid)-mt(i0,valid))
def run(d,y,pairs,notyet,gT,B=999,seed=123):
    P=sorted(d.prov.unique()); T=sorted(d.t.unique()); K=sorted(d.cls.unique(),key=lambda k:(k!=0,k))
    Sy,Sw=stats(d,y,P,T,K); m1=np.ones(len(P)); rng=np.random.default_rng(seed)
    draws=rng.multinomial(len(P),np.ones(len(P))/len(P),size=B).astype(float)
    out=[]
    for (t0,t1) in pairs:
        a=att(Sy,Sw,T,K,m1,t0,t1,notyet,gT)
        bs=np.array([att(Sy,Sw,T,K,m,t0,t1,notyet,gT) for m in draws]); se=np.nanstd(bs,ddof=1)
        out.append(dict(t0=t0,t1=t1,att=a,se=se,okboot=int(np.isfinite(bs).sum())))
    return out
def wcb_pair(d,y,t0,t1,notyet):
    mx=max(t0,t1); dd=d.dropna(subset=[y])
    valid=(dd.cls==INF)|((dd.cls!=0)&(dd.cls>mx)&notyet)
    sub=dd[dd.t.isin([t0,t1])&((dd.cls==0)|valid)].copy()
    sub['tr']=(sub.cls==0).astype(float); sub['post']=(sub.t==t1).astype(float); sub['did']=sub.tr*sub.post
    sub['trs']=sub.tr.astype(int).astype(str); sub['pos']=sub.post.astype(int).astype(str)
    try: return wcb_fast(sub,y,fe_cols=('trs','pos'),treat='did',cl='prov',B=999)[2]
    except Exception: return np.nan
def counts(d,t,cls_sel): return int(((d.t==t)&cls_sel).sum())
