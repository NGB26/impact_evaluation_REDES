import sys,time; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
import numpy as np, pandas as pd, scipy.sparse as sp, scipy.stats as st, warnings; warnings.filterwarnings('ignore')
import statsmodels.api as sm
PRIM=['presion','hta_dx','trat_hiper_inc','glucemia_1a']; SEC=['dm_dx','trat_diab_inc','glucemia','trat_hiper','trat_diab']; PLA=['colesterol','mamografia','papanicolaou']
ALLY=[('primario',PRIM),('secundario',SEC),('placebo',PLA)]
a=pd.read_pickle('rep/analitica_v3.pkl'); a['year']=a.year.astype(int)
a=a[(a.year>=2009)&(a.d_valida==1)&(a.celda_cercana!=1)&(a.grupo_tipo!=4)&a.plan_redes.notna()&a.cobertura.isin([0,1])].copy()
a['sexo2']=(a.sexo==2).astype(float).where(a.sexo.notna()); a['edad2']=(a.edad/10)**2; a['edadsex']=a.edad*a.sexo2
a=a.dropna(subset=['sexo2','edad','secundario']); a['prov']=a.provincia.astype(int); a['grupo']=a.grupo.astype(int); a['pub']=(a.cobertura==0).astype(float)
for k in range(2,6): a[f'q{k}']=(a.quintil==k).astype(float)
a['q0']=(a.quintil==0).astype(float)
X1=['edad','edad2','sexo2','edadsex','secundario']; X2=X1+['q0','q2','q3','q4','q5']
class FE:
    def __init__(s,cols,w,X=None):
        s.w=w; s.S=[]; s.den=[]; s.P=None
        for c in cols:
            codes=pd.factorize(c)[0]; S=sp.csr_matrix((np.ones(len(codes)),(np.arange(len(codes)),codes))); s.S.append(S); s.den.append(np.asarray(S.T@w).ravel())
        if X is not None and X.shape[1]>0:
            Xt=s._fe(X); s.Xt=Xt; s.A=np.linalg.pinv(Xt.T@(w[:,None]*Xt)); s.P=True
    def _fe(s,V):
        V=np.array(V,dtype=float); one=V.ndim==1
        if one: V=V[:,None]
        for it in range(300):
            V0=V.copy()
            for S,den in zip(s.S,s.den): V=V-S@((S.T@(s.w[:,None]*V))/np.maximum(den,1e-300)[:,None])
            if np.abs(V-V0).max()<1e-9: break
        return V[:,0] if one else V
    def M(s,V):
        V=s._fe(V)
        if s.P: 
            V=V-s.Xt@(s.A@(s.Xt.T@(s.w[:,None]*V if V.ndim==2 else (s.w*V)[:,None]))).reshape(s.Xt.shape[1],-1) if V.ndim==2 else V-s.Xt@(s.A@(s.Xt.T@(s.w*V)))
        return V
def fit(d,y,treat,fe_cols,xcols=(),B=999,ci=False,seed=123,grid=11,Bc=149,wcol='ponderador'):
    d=d.dropna(subset=[y]); 
    if len(d)<200: return None
    w=d[wcol].values.astype(float); X=d[list(xcols)].values.astype(float) if xcols else None
    F=FE([d[c].values for c in fe_cols],w,X); yt=F.M(d[y].values); dt=F.M(d[treat].values); sdd=np.sum(w*dt*dt)
    if sdd<1e-9 or not np.isfinite(sdd): return None
    cl,ci_=np.unique(d.prov.values,return_inverse=True); G=len(cl); C=sp.csr_matrix((np.ones(len(ci_)),(np.arange(len(ci_)),ci_)))
    def se_of(b,ytl):
        e=ytl-b*dt[:,None] if ytl.ndim==2 else ytl-b*dt
        sc=np.asarray(C.T@((w*dt)[:,None]*e if e.ndim==2 else (w*dt*e)[:,None])); return np.sqrt(G/(G-1)*(sc**2).sum(0))/sdd
    b=np.sum(w*dt*yt)/sdd; se=float(se_of(b,yt)[0]); p_crv=2*(1-st.t.cdf(abs(b/se),G-1))
    def p_at(b0,B,rng):
        u=yt-b0*dt; V=rng.choice([-1.0,1.0],size=(G,B)); out=[]
        for k in range(0,B,250):
            Vk=V[:,k:k+250]; Y=F.M(u[:,None]*Vk[ci_,:])+b0*dt[:,None]; bs=(w*dt)@Y/sdd; out.append((bs-b0)/se_of(bs[None,:],Y))
        t=np.concatenate(out); return np.mean(np.abs(t)>=abs((b-b0)/se))
    pw=p_at(0.0,B,np.random.default_rng(seed)); lo=hi=np.nan
    if ci:
        gr=np.linspace(b-4*se,b+4*se,grid); ps=np.array([p_at(g,Bc,np.random.default_rng(7)) for g in gr]); ok=gr[ps>0.05]
        if len(ok): lo,hi=ok.min(),ok.max()
    return dict(b=b,se=se,p_crv=p_crv,p_wcb=pw,lo=lo,hi=hi,N=len(d),G=G,mde=2.9*se)
def ipw(d,xcols=X1,trim=0.95):
    """pesos ATT por ola: tratados 1, controles ps/(1-ps); normalizados por grupo x ola; ps por logit (no ponderado en la estimacion de ps)"""
    d=d.copy(); wt=np.zeros(len(d)); keep=np.ones(len(d),bool); info={}
    for yr in d.year.unique():
        k=(d.year==yr).values; Xk=d.loc[k,xcols].values; Xk=(Xk-Xk.mean(0))/(Xk.std(0)+1e-9)
        ps=sm.GLM(d.loc[k,'tr'].values,sm.add_constant(Xk),family=sm.families.Binomial()).fit().predict(sm.add_constant(Xk))
        trm=d.loc[k,'tr'].values==1; base=d.loc[k,'ponderador'].values; ww=np.where(trm,base,base*ps/(1-ps))
        drop=(~trm)&(ps>trim); ww[drop]=0; keep_k=~drop
        for g in (1,0):
            m=(trm==bool(g)); ww[m]*=base[m].sum()/max(ww[m].sum(),1e-12)
        wt[k]=ww; info[yr]=dict(n_trim=int(drop.sum()),kish_ctrl=float(ww[~trm].sum()**2/np.sum(ww[~trm]**2)))
    d['w_ipw']=wt; return d[d.w_ipw>0],info
def pair(target,ctrl,y0,y1,edad):
    d=a[a.year.isin([y0,y1])&a.plan_redes.isin([target]+ctrl)&(a.edad>=edad)].copy()
    assert 1 not in ctrl or target==1 or False, 'R1 no puede ser control'
    assert (d[d.plan_redes.isin(ctrl)].d_redes==0).all() and (d[(d.plan_redes==target)&(d.year==y0)].d_redes==0).all()
    d['tr']=(d.plan_redes==target).astype(float); d['post']=(d.year==y1).astype(float); d['did']=d.tr*d.post; d['did3']=d.did*d.pub
    d['gy']=d.grupo.astype(str)+'_'+d.year.astype(str); d['gp']=d.grupo.astype(str)+'_'+d.pub.astype(str); d['yp']=d.year.astype(str)+'_'+d.pub.astype(str)
    return d
SPECS=[('C1','R1','plan 0',1,[0],2009,2013,'principal R1'),('C2','R1','R2+R3 aún no tratadas',1,[2,3],2009,2013,'robustez R1'),('C3','R1','plan 0 + R2/R3',1,[0,2,3],2009,2013,'robustez R1'),
 ('C4','R1','plan 0',1,[0],2009,2018,'persistencia R1'),('C5','R2','plan 0',2,[0],2013,2018,'principal R2'),('C6','R2','plan 0',2,[0],2009,2013,'placebo R2'),('C7','R3','plan 0',3,[0],2009,2013,'placebo R3')]
def run(edad,out):
    res=[]; t0=time.time()
    for (cid,an,cl,tg,ct,y0,y1,rol) in SPECS:
        d=pair(tg,ct,y0,y1,edad)
        dpub=d[d.pub==1]
        for grp,ys in ALLY:
            for y in ys:
                base=dict(edad=edad,cid=cid,analisis=an,control=cl,y0=y0,y1=y1,rol=rol,y=y,grupo=grp)
                prim=(grp=='primario')
                specs=[('X0',dpub,[],'did',['grupo','year']),('X1',dpub,X1,'did',['grupo','year']),('X2',dpub,X2,'did',['grupo','year'])]
                for nm,dd,xc,tv,fe in specs:
                    # misma muestra para X0/X1/X2: sin faltantes en covariables ya garantizado
                    r=fit(dd,y,tv,fe,xc,ci=(prim and nm=='X0'),B=999 if prim else 499)
                    if r: res.append({**base,'est':nm,'pop':'pub',**r})
                # IPW y IPW+regresion (X1); ps no re-estimado en bootstrap
                try:
                    di,info=ipw(dpub.dropna(subset=[y]))
                    for nm,xc in (('IPW',[]),('IPW+X1',X1)):
                        r=fit(di,y,'did',['grupo','year'],xc,wcol='w_ipw',B=499)
                        if r: res.append({**base,'est':nm,'pop':'pub',**r,'n_trim':sum(v['n_trim'] for v in info.values()),'kish':min(v['kish_ctrl'] for v in info.values())})
                except Exception as e: print('ipw fail',cid,y,e)
                # triple diferencia (efectos fijos gxt,gxp,txp); X0 y X1
                for nm,xc in (('DDD-X0',[]),('DDD-X1',X1)):
                    if nm=='DDD-X1' and not prim: continue
                    r=fit(d,y,'did3',['gy','gp','yp'],xc,ci=(prim and nm=='DDD-X0'),B=999 if prim else 299)
                    if r: res.append({**base,'est':nm,'pop':'ddd',**r})
                r=fit(d[d.pub==0],y,'did',['grupo','year'],[],B=299)
                if r: res.append({**base,'est':'X0','pop':'cob',**r})
        print(edad,cid,round(time.time()-t0),'s',flush=True)
        pd.DataFrame(res).round(5).to_csv(out,index=False)
if __name__=='__main__':
    e=int(sys.argv[1]); run(e,f'rep/res_v3_{e}.csv')
