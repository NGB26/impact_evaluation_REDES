import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad')
from grid import *
def wcb_fast(dd,y,fe_cols=('grupo','year'),treat='did',cl='prov',B=1999,seed=123,kind='rademacher'):
    d=dd.dropna(subset=[y]).copy()
    w=d.ponderador.astype(float).values; sw=np.sqrt(w)
    F=np.column_stack([pd.get_dummies(d[c].astype(str),drop_first=(i>0)).astype(float).values for i,c in enumerate(fe_cols)])
    Fs=F*sw[:,None]; Q,_=np.linalg.qr(Fs)
    M=lambda v: v-Q@(Q.T@v)
    ys=sw*d[y].astype(float).values; ds=sw*d[treat].astype(float).values
    dt=M(ds); yt=M(ys); sdd=dt@dt
    g=d[cl].astype(int).values; ug,gi=np.unique(g,return_inverse=True); G=len(ug)
    def tstat(yv):   # yv ya residualizado
        b=(dt@yv)/sdd; e=yv-b*dt
        sc=np.bincount(gi,weights=dt*e,minlength=G)
        se=np.sqrt((G/(G-1))*(sc**2).sum())/sdd
        return b,b/se
    b0,t0=tstat(yt)
    # nula restringida: y = F gamma + u  (sin tratamiento)
    ur=yt            # residuo de y en FE (ponderado, transformado)
    fe_part=ys-yt
    rng=np.random.default_rng(seed); ts=np.empty(B)
    for i in range(B):
        v=rng.choice([-1.0,1.0],size=G) if kind=='rademacher' else rng.choice([-np.sqrt(1.5),-1,-np.sqrt(.5),np.sqrt(.5),1,np.sqrt(1.5)],size=G)
        yb=M(fe_part+ur*v[gi])
        ts[i]=tstat(yb)[1]
    return b0,t0,(np.abs(ts)>=abs(t0)).mean(),G
if __name__=='__main__':
    rows=[]
    for edad in (18,40):
        s=base(edad_min=edad); s['prov']=s.provincia.astype(int); s['grupo']=s.grupo.astype(int)
        for k,wn,lab in [(1,'1-2','R1 ATT(2013,2013)'),(1,'1-3','R1 ATT(2013,2018)'),(2,'1-2','R2 pre-trend 09-13'),(2,'2-3','R2 ATT(2018,2018)'),(2,'1-3','R2 09-18'),(3,'1-2','R3 pre-trend 09-13'),(3,'2-3','R3 ATT(2018,2018)')]:
            y0,y1=wins[wn]
            d=s[s.plan_redes.isin([0,k])&s.year.isin([y0,y1])].copy()
            d['tr']=(d.plan_redes==k).astype(float); d['post']=(d.year==y1).astype(float); d['did']=d.tr*d.post
            for y in ['presion','glucemia','trat_hiper']:
                dd=d.dropna(subset=[y])
                b0,t0,pw,G=wcb_fast(dd,y)
                f=pf.feols(f'{y} ~ did | grupo + year', data=dd, weights='ponderador', vcov={'CRV1':'prov'}); t=f.tidy().loc['did']
                rows.append(dict(edad=edad,spec=lab,y=y,N=len(dd),G=G,b=t['Estimate'],b_chk=b0,se=t['Std. Error'],p_cluster=t['Pr(>|t|)'],p_wcb=pw))
    R=pd.DataFrame(rows); R.to_pickle('wcb.pkl')
    pd.set_option('display.width',200,'display.max_rows',200,'display.float_format',lambda v:f'{v:.3f}')
    print(R.drop(columns='b_chk').to_string(index=False)); print('max |b - b_chk| =',(R.b-R.b_chk).abs().max())
