import numpy as np, pandas as pd, scipy.sparse as sp, scipy.stats as st, warnings, sys; warnings.filterwarnings('ignore')
EDAD=int(sys.argv[1]) if len(sys.argv)>1 else 18; B=999
A=pd.read_pickle('rep/analitica_v3.pkl'); A['year']=A.year.astype(int)
M=pd.read_pickle('rep/main_base.pkl'); M['year']=M.year.astype(int)
# --- exposicion provincial fija: composicion de plan_redes por provincia (olas 2009-18, todas las coberturas, ponderada, olas con peso igual)
E=A[A.plan_redes.notna()].copy(); E['prov']=E.provincia.astype(int); E['w']=E.ponderador/E.groupby('year').ponderador.transform('mean')
for k in (0,1,2,3): E[f's{k}']=(E.plan_redes==k).astype(float)
S=E.groupby('prov').apply(lambda g:pd.Series({f's{k}':np.average(g[f's{k}'],weights=g.w) for k in (0,1,2,3)})); S['sany']=1-S.s0; S['s23']=S.s2+S.s3
S.to_csv('/home/user/impact_evaluation_REDES/docs/figuras/exposicion_provincial.csv')
print(S.round(2).T.to_string())
# --- base 2005-2018
m5=M[M.year==2005].copy(); m5['hta_dx']=m5.hipertenso; m5['trat_hiper_inc']=m5.hipertenso*m5.trat_hiper.fillna(0)
cols=['year','provincia','ponderador','edad','sexo','secundario','cobertura','presion','hta_dx','trat_hiper_inc','glucemia','trat_hiper','trat_diab','colesterol','mamografia','papanicolaou']
d=pd.concat([m5[cols],A[A.year>=2009][cols]]); d['prov']=d.provincia.astype(int); d=d[(d.cobertura==0)&(d.edad>=EDAD)].copy()
d['ponderador']=pd.to_numeric(d.ponderador); d['w']=d.ponderador/d.groupby('year').ponderador.transform('mean')
d=d.dropna(subset=['sexo','edad','secundario']); d['sexo2']=(d.sexo==2)*1.0; d['edad2']=(d.edad/10)**2; d['edadsex']=d.edad*d.sexo2
d=d.merge(S,left_on='prov',right_index=True)
print(d.groupby('year').size().to_dict())
YRS=[2005,2013,2018]  # base 2009
def design(d,exps,X1):
    cols=[];names=[]
    P=pd.get_dummies(d.prov,drop_first=True).values.astype(float); T=pd.get_dummies(d.year,drop_first=True).values.astype(float)
    cols+= [P,T]
    inter=[]
    for e in exps:
        for y in YRS: v=(d[e]*(d.year==y)).values[:,None]; inter.append(v); names.append(f'{e}_{y}')
    if X1: cols.append(d[['edad','edad2','sexo2','edadsex','secundario']].values)
    return np.hstack([np.ones((len(d),1))]+cols+inter), names
def est(d,y,exps,X1=False,B=B,seed=1):
    dd=d.dropna(subset=[y]); 
    X,names=design(dd,exps,X1); w=dd.w.values; yv=dd[y].values.astype(float); k=len(names); n=len(dd)
    cl,ci=np.unique(dd.prov.values,return_inverse=True); G=len(cl); C=sp.csr_matrix((np.ones(n),(np.arange(n),ci)))
    def fit(X,yv):
        XtWX=X.T@(w[:,None]*X); Ainv=np.linalg.pinv(XtWX); b=Ainv@(X.T@(w*yv)); return b,Ainv
    def crv(X,u,Ainv):
        sc=np.asarray(C.T@(X*(w*u)[:,None])); V=Ainv@(sc.T@sc)@Ainv*G/(G-1); return V
    b,Ainv=fit(X,yv); u=yv-X@b; V=crv(X,u,Ainv); se=np.sqrt(np.diag(V)); pos=X.shape[1]-k
    rng=np.random.default_rng(seed); out=[]
    for j in range(k):
        jj=pos+j; tobs=b[jj]/se[jj]
        Xr=np.delete(X,jj,axis=1); br,Ar=fit(Xr,yv); ur=yv-Xr@br; fr=yv-ur
        Pfull=Ainv@X.T*w  # k x n
        ts=[]; V_=rng.choice([-1.0,1.0],size=(G,B))
        for s in range(0,B,200):
            v=V_[:,s:s+200]; Y=fr[:,None]+ur[:,None]*v[ci,:]
            bb=Pfull@Y; res=Y-X@bb
            sc=np.stack([np.asarray(C.T@(X*(w*res[:,r])[:,None])) for r in range(res.shape[1])])  # R x G x p
            # varianza solo del coeficiente jj: a_j' (sum sc'sc) a_j
            aj=Ainv[jj]; z=sc@aj; vv=(z**2).sum(1)*G/(G-1); ts.append(bb[jj]/np.sqrt(vv))
        ts=np.concatenate(ts); p=np.mean(np.abs(ts)>=abs(tobs)); out.append((names[j],b[jj],se[jj],2*(1-st.t.cdf(abs(tobs),G-1)),p))
    return pd.DataFrame(out,columns=['coef','b','se','p_crv','p_wcb']).assign(y=y,N=n,G=G)
import time;t0=time.time()
specs={'S1_R1 solo':['s1'],'S2_agregado REDES':['sany'],'S3_R1 + R2/R3':['s1','s23']}
Ys=['presion'] if len(sys.argv)>2 else ['presion','hta_dx','trat_hiper_inc','glucemia','trat_hiper','trat_diab','colesterol','mamografia','papanicolaou']
R=[]
for sn,ex in specs.items():
    for x1 in (False,True):
        for y in Ys:
            r=est(d,y,ex,X1=x1,B=399 if sn!='S1_R1 solo' else B); r['spec']=sn; r['cov']='X1' if x1 else 'X0'; R.append(r); 
    print(sn,'listo',flush=True)
R=pd.concat(R); R['edad']=EDAD
R.to_csv(f'rep/res_prov_{EDAD}.csv',index=False)
