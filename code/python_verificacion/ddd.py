import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad'); sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
import numpy as np, pandas as pd, scipy.sparse as sp, scipy.stats as st, warnings; warnings.filterwarnings('ignore')
EDAD=int(sys.argv[1]) if len(sys.argv)>1 else 18
PRIM=['presion','hta_dx','trat_hiper_inc','glucemia_1a']; SEC=['dm_dx','trat_diab_inc','glucemia','trat_hiper','trat_diab']
n=pd.read_pickle('rep/analitica_nueva.pkl'); n['id']=n.id.astype('int64'); n['year']=n.year.astype(int)
s=n[(n.year>=2009)&(n.edad>=EDAD)&(n.d_valida==1)&(n.celda_cercana!=1)&(n.grupo_tipo!=4)&n.plan_redes.notna()&n.cobertura.isin([0,1])].copy()
s['sexo2']=(s.sexo==2).astype(float).where(s.sexo.notna()); s=s.dropna(subset=['sexo2','edad','secundario'])
s['prov']=s.provincia.astype(int); s['grupo']=s.grupo.astype(int); s['pub']=(s.cobertura==0).astype(float)
class FE:
    def __init__(s_,cols,w):
        s_.w=w; s_.S=[]; s_.den=[]
        for c in cols:
            codes=pd.factorize(c)[0]; S=sp.csr_matrix((np.ones(len(codes)),(np.arange(len(codes)),codes))); s_.S.append(S); s_.den.append(np.asarray(S.T@w).ravel())
    def M(s_,V):
        V=np.array(V,dtype=float); one=V.ndim==1
        if one: V=V[:,None]
        for it in range(300):
            V0=V.copy()
            for S,den in zip(s_.S,s_.den):
                V=V-S@((S.T@(s_.w[:,None]*V))/np.maximum(den,1e-300)[:,None])
            if np.abs(V-V0).max()<1e-10: break
        return V[:,0] if one else V
def fit(d,y,treat,fe_cols,B=999,ci=False,seed=123,grid=15,Bc=199):
    d=d.dropna(subset=[y]); w=d.ponderador.values.astype(float); F=FE([d[c].values for c in fe_cols],w)
    yt=F.M(d[y].values); dt=F.M(d[treat].values); sdd=np.sum(w*dt*dt)
    if sdd<1e-12: return None
    cl,ci_=np.unique(d.prov.values,return_inverse=True); G=len(cl); C=sp.csr_matrix((np.ones(len(ci_)),(np.arange(len(ci_)),ci_)))
    def se_of(b,ytl):
        e=ytl-b*dt[:,None] if ytl.ndim==2 else ytl-b*dt
        sc=np.asarray(C.T@((w*dt)[:,None]*e if e.ndim==2 else (w*dt*e)[:,None]))
        return np.sqrt(G/(G-1)*(sc**2).sum(0))/sdd
    b=np.sum(w*dt*yt)/sdd; se=float(se_of(b,yt)[0]); p_crv=2*(1-st.t.cdf(abs(b/se),G-1))
    rng=np.random.default_rng(seed)
    def p_at(b0,B,rng):
        u=yt-b0*dt; V=rng.choice([-1.0,1.0],size=(G,B)); out=[]
        for k in range(0,B,250):
            Vk=V[:,k:k+250]; Y=F.M(u[:,None]*Vk[ci_,:])+b0*dt[:,None]
            bs=(w*dt)@Y/sdd; ses=se_of(bs[None,:],Y); out.append((bs-b0)/ses)
        t=np.concatenate(out); return np.mean(np.abs(t)>=abs((b-b0)/se))
    pw=p_at(0.0,B,rng); lo=hi=np.nan
    if ci:
        gr=np.linspace(b-4*se,b+4*se,grid); ps=np.array([p_at(g,Bc,np.random.default_rng(7)) for g in gr]); ok=gr[ps>0.05]
        if len(ok): lo,hi=ok.min(),ok.max()
    return dict(b=b,se=se,p_crv=p_crv,p_wcb=pw,lo=lo,hi=hi,N=len(d),G=G)
def pair(target,ctrl,y0,y1):
    d=s[s.year.isin([y0,y1])&s.plan_redes.isin([target]+ctrl)].copy()
    assert (d[d.plan_redes.isin(ctrl)].d_redes==0).all() and (d[(d.plan_redes==target)&(d.year==y0)].d_redes==0).all()
    d['tr']=(d.plan_redes==target).astype(float); d['post']=(d.year==y1).astype(float); d['did']=d.tr*d.post; d['did3']=d.did*d.pub
    d['gy']=d.grupo.astype(str)+'_'+d.year.astype(str); d['gp']=d.grupo.astype(str)+'_'+d.pub.astype(str); d['yp']=d.year.astype(str)+'_'+d.pub.astype(str)
    return d
SPECS=[('R1','plan 0',1,[0],2009,2013,'efecto 2013'),('R1','plan 0',1,[0],2009,2018,'efecto 2018'),('R1','R2+R3 aún no tratadas',1,[2,3],2009,2013,'efecto 2013'),
 ('R1','plan 0 + R2/R3',1,[0,2,3],2009,2013,'efecto 2013'),('R2','plan 0',2,[0],2009,2013,'placebo 2009-13'),('R2','plan 0 + R3',2,[0,3],2009,2013,'placebo 2009-13'),('R2','plan 0',2,[0],2013,2018,'efecto 2018')]
if __name__=='__main__':
    res=[]
    for (an,cl,tg,ct,y0,y1,rol) in SPECS:
        d=pair(tg,ct,y0,y1)
        for grp,ys in (('primario',PRIM),('secundario',SEC)):
            for y in ys:
                dp=d[d.pub==1]; dc=d[d.pub==0]
                rp=fit(dp,y,'did',['grupo','year']); rc=fit(dc,y,'did',['grupo','year']); r3=fit(d,y,'did3',['gy','gp','yp'],ci=(grp=='primario'),grid=11,Bc=99)
                if rp and rc and r3:
                    res.append(dict(analisis=an,control=cl,y0=y0,y1=y1,rol=rol,y=y,grupo=grp,did_pub=rp['b'],se_pub=rp['se'],p_pub=rp['p_wcb'],did_cob=rc['b'],se_cob=rc['se'],p_cob=rc['p_wcb'],
                        ddd=r3['b'],se=r3['se'],p_crv=r3['p_crv'],p_wcb=r3['p_wcb'],lo=r3['lo'],hi=r3['hi'],N=r3['N'],G=r3['G'],n_pub=len(dp),n_cob=len(dc)))
        print(an,cl,y0,y1,flush=True)
    R=pd.DataFrame(res); R.to_pickle(f'rep/res_ddd_{EDAD}.pkl'); R.round(4).to_csv(f'rep/res_ddd_{EDAD}.csv',index=False)
