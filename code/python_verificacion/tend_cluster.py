import numpy as np, pandas as pd, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D='/home/user/impact_evaluation_REDES/docs/'
a=pd.read_pickle('rep/analitica_v3.pkl'); a['year']=a.year.astype(int); a['w']=pd.to_numeric(a.ponderador).astype(float); a['prov']=a.provincia.astype(int)
a=a[(a.year>=2009)&a.plan_redes.notna()&(a.cobertura==0)&(a.edad>=18)].copy(); a['w']=a.w/a.groupby('year').w.transform('mean')
Y=[('presion','Medición de presión'),('hta_dx','Diagnóstico HTA'),('trat_hiper_inc','Trat. HTA (incond.)'),('glucemia_1a','Glucemia último año'),('trat_hiper','Trat. HTA (cond.)'),('dm_dx','Diagnóstico diabetes'),('trat_diab_inc','Trat. diabetes (incond.)'),('colesterol','Colesterol (placebo)')]
GR={'plan 0':a.plan_redes==0,'R1':a.plan_redes==1,'R2':a.plan_redes==2,'R3':a.plan_redes==3}
COL={'plan 0':'#666666','R1':'#d6336c','R2':'#2c7fd1','R3':'#e8a317'}
rng=np.random.default_rng(3); B=500
def series(sel,y,fixed=None):
    out={}
    for yr in (2009,2013,2018):
        d=a[sel&(a.year==yr)].dropna(subset=[y]); d=d.assign(wy=d.w*d[y]); t=d.groupby('prov').agg(num=('wy','sum'),den=('w','sum'),n=('w','size'))
        out[yr]=t
    provs=sorted(set().union(*[set(t.index) for t in out.values()]))
    def est(idx,wts):
        r=[]
        for yr in (2009,2013,2018):
            t=out[yr].reindex(provs).fillna(0)
            if fixed is None: r.append(np.sum(wts*t.num.values)/max(np.sum(wts*t.den.values),1e-12))
            else:
                pw=fixed.reindex(provs).fillna(0).values*(t.den.values>0)*wts; m=np.where(t.den.values>0,t.num.values/np.maximum(t.den.values,1e-12),0); r.append(np.sum(pw*m)/max(pw.sum(),1e-12))
        return np.array(r)
    one=np.ones(len(provs)); m=est(None,one)
    bs=[]; 
    for _ in range(B):
        w=np.bincount(rng.integers(0,len(provs),len(provs)),minlength=len(provs)).astype(float); bs.append(est(None,w))
    bs=np.array(bs); lo,hi=np.nanpercentile(bs,[2.5,97.5],axis=0); n=[out[yr].n.sum() for yr in (2009,2013,2018)]
    return m,lo,hi,n,provs
rows=[]
fig,axs=plt.subplots(2,8,figsize=(24,7)); 
for k,(y,t) in enumerate(Y):
    for r,fx in enumerate((False,True)):
        ax=axs[r,k]
        for g,sel in GR.items():
            if fx and g not in('plan 0','R1'): continue
            fixed=None
            if fx:
                d9=a[sel&(a.year==2009)]; fixed_s=d9.groupby('prov').w.sum(); 
                fixed=fixed_s/fixed_s.sum()
            m,lo,hi,n,provs=series(sel,y,fixed)
            x=np.array([2009,2013,2018])+(list(GR).index(g)-1.5)*.3
            ax.errorbar(x,m,yerr=[m-lo,hi-m],marker='o',ms=3.5,color=COL[g],lw=1.2,capsize=2,label=g)
            for yr,mm,l,h,nn in zip((2009,2013,2018),m,lo,hi,n): rows.append(dict(y=y,grupo=g,pesos='provinciales fijos 2009' if fx else 'observados',year=yr,media=mm,lo=l,hi=h,n=nn))
        ax.set_title(t if r==0 else '(pesos provinciales fijos de 2009)',fontsize=8,loc='left'); ax.set_xticks([2009,2013,2018]); ax.grid(color='#eee'); [ax.spines[s].set_visible(False) for s in('top','right')]
axs[0,0].legend(fontsize=7,frameon=False)
fig.suptitle('Tendencias por plan_redes · 18+, cobertura pública · IC95% bootstrap por provincia (500 réplicas). Fila 1: composición provincial observada. Fila 2: mismos grupos (plan 0 y R1) con composición provincial fijada en la de 2009 de cada grupo',fontsize=10)
fig.tight_layout(rect=(0,0,1,.95)); fig.savefig(D+'figuras/tendencias_cluster_18.png',dpi=110)
pd.DataFrame(rows).round(4).to_csv(D+'figuras/tendencias_cluster_18.csv',index=False)
R=pd.DataFrame(rows); print(R[(R.y=='trat_hiper_inc')&R.grupo.isin(['plan 0','R1'])].round(3).to_string())
