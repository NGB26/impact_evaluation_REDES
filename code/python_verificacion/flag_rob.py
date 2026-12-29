import numpy as np, pandas as pd, scipy.sparse as sp, scipy.stats as st, warnings, sys; warnings.filterwarnings('ignore')
PART=sys.argv[1]; B=int(sys.argv[2])
A=pd.read_pickle('rep/analitica_v3.pkl'); A['year']=A.year.astype(int); M=pd.read_pickle('rep/main_base.pkl'); M['year']=M.year.astype(int)
S=pd.read_csv('/home/user/impact_evaluation_REDES/docs/figuras/exposicion_provincial.csv',index_col=0)
m5=M[M.year==2005].copy(); m5['hta_dx']=m5.hipertenso; m5['trat_hiper_inc']=m5.hipertenso*m5.trat_hiper.fillna(0)
cols=['year','provincia','ponderador','edad','sexo','secundario','cobertura','presion','hta_dx','trat_hiper_inc','glucemia','trat_hiper','trat_diab','colesterol','mamografia','papanicolaou']
A['flag']=(A.cobertura_redes==1)*1.0; M['flag']=(M.cobertura_redes_t==1)*1.0
fl=M[['id','year','flag']] if 'id' in M.columns else None
m5['flag']=(m5.cobertura_redes_t==1)*1.0
a13=A[A.year==2013].copy()   # marca INDEC 2013 en analitica (cobertura_redes) == misma que main_base
d=pd.concat([m5[cols+['flag']],A[A.year>=2009][cols+['flag']]]); d['prov']=d.provincia.astype(int)
d['w0']=pd.to_numeric(d.ponderador).astype(float); d['w']=d.w0/d.groupby('year').w0.transform('mean')
# exposicion provincial por marca: promedio de 2005 y 2013 (misma clasificacion), todas las coberturas
e=d[d.year.isin([2005,2013])&(d.flag.notna())]; ef=e.groupby('prov').apply(lambda g:np.average(g.flag,weights=g.w)); ef.name='eflag'
d=d[(d.cobertura==0)].copy(); d=d.merge(ef,left_on='prov',right_index=True).merge(S[['s23']],left_on='prov',right_index=True)
d=d.dropna(subset=['sexo','edad','secundario']); d['sexo2']=(d.sexo==2)*1.0; d['edad2']=(d.edad/10)**2; d['edadsex']=d.edad*d.sexo2
XC=['edad','edad2','sexo2','edadsex','secundario']
def run(dd,y,Xlist,names,X1,B,seed=1):
    mk=dd[y].notna().values; Xlist=[x[mk] for x in Xlist]; dd=dd[mk]; w=dd.w.values; yv=dd[y].values.astype(float); n=len(dd)
    k=len(names)
    # reordenar: coeficientes de interes al final
    X=np.hstack([np.ones((n,1))]+Xlist[:-1]+([dd[XC].values] if X1 else [])+[Xlist[-1]]); pos=X.shape[1]-k
    cl,ci=np.unique(dd.prov.values,return_inverse=True); G=len(cl); C=sp.csr_matrix((np.ones(n),(np.arange(n),ci)))
    def fit(X,yv): Ai=np.linalg.pinv(X.T@(w[:,None]*X)); return Ai@(X.T@(w*yv)),Ai
    b,Ai=fit(X,yv); u=yv-X@b; sc=np.asarray(C.T@(X*(w*u)[:,None])); V=Ai@(sc.T@sc)@Ai*G/(G-1); se=np.sqrt(np.diag(V))
    rng=np.random.default_rng(seed); out=[]
    for j in range(k):
        jj=pos+j; tobs=b[jj]/se[jj]; Xr=np.delete(X,jj,axis=1); br,_=fit(Xr,yv); ur=yv-Xr@br; fr=yv-ur; P=Ai@X.T*w; ts=[]
        V_=rng.choice([-1.0,1.0],size=(G,B))
        for s in range(0,B,200):
            v=V_[:,s:s+200]; Y=fr[:,None]+ur[:,None]*v[ci,:]; bb=P@Y; res=Y-X@bb
            scs=np.stack([np.asarray(C.T@(X*(w*res[:,r])[:,None])) for r in range(res.shape[1])]); z=scs@Ai[jj]; ts.append(bb[jj]/np.sqrt((z**2).sum(1)*G/(G-1)))
        ts=np.concatenate(ts); out.append((names[j],b[jj],se[jj],2*(1-st.t.cdf(abs(tobs),G-1)),np.mean(np.abs(ts)>=abs(tobs))))
    return pd.DataFrame(out,columns=['coef','b','se','p_crv','p_wcb']).assign(y=y,N=n,G=G)
Ys=['presion','hta_dx','trat_hiper_inc','glucemia','trat_hiper','trat_diab','colesterol','mamografia','papanicolaou']
R=[]
if PART=='A':   # DiD persona 2005-2013, celdas provincia x marca
    for E in (18,35,40):
        z=d[d.year.isin([2005,2013])&(d.edad>=E)&d.flag.notna()].copy(); z['post']=(z.year==2013)*1.0; z['did']=z.flag*z.post
        cell=pd.get_dummies(z.prov.astype(str)+'_'+z.flag.astype(int).astype(str),drop_first=True).values.astype(float)
        for x1 in (0,1):
            for y in Ys:
                r=run(z,y,[z[['post']].values,cell,z[['did']].values],['did'],x1,B); r['edad']=E; r['cov']='X1' if x1 else 'X0'; r['spec']='A_DiD 2005-13 marca'; R.append(r)
else:           # exposicion provincial por marca, event study con 2005 (base 2009)
    for E in (18,):
        z=d[(d.edad>=E)].copy(); P=pd.get_dummies(z.prov,drop_first=True).values.astype(float); T=pd.get_dummies(z.year,drop_first=True).values.astype(float)
        for sn,ex in (('B1_exposicion marca',['eflag']),('B2_marca + R2/R3',['eflag','s23'])):
            I=np.hstack([(z[e]*(z.year==y)).values[:,None] for e in ex for y in (2005,2013,2018)]); names=[f'{e}_{y}' for e in ex for y in (2005,2013,2018)]
            for x1 in (0,1):
                for y in Ys:
                    r=run(z,y,[P,T,I],names,x1,B); r['edad']=E; r['cov']='X1' if x1 else 'X0'; r['spec']=sn; R.append(r)
        print('ok',flush=True)
pd.concat(R).to_csv(f'rep/res_flag_{PART}.csv',index=False)
