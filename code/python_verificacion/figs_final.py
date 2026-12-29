import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D='/home/user/impact_evaluation_REDES/docs/'; PB,PP='#a9cdf2','#f2a6bf'; DB,DP='#2c7fd1','#d6336c'
def box(ax,x,att,lo,hi,pre):
    ax.add_patch(plt.Rectangle((x-.12,lo),.24,hi-lo,color=PB if pre else PP,lw=0)); ax.plot(x,att,'o',color=DB if pre else DP,ms=5)
# 1) event study estilo Stata con base varying: main replica (A)/(B)
R=pd.read_pickle('rep/res_main.pkl')
outs=[('presion','Medición de presión'),('trat_hiper','Tratamiento de hipertensión'),('glucemia','Medición de glucemia'),('trat_diab','Tratamiento de diabetes')]
fig,axs=plt.subplots(2,4,figsize=(13,6.4),sharey=True,sharex=True)
for j,(y,t) in enumerate(outs):
    for i,sp in enumerate('AB'):
        ax=axs[i,j]; d=R[(R.spec==sp)&(R.y==y)]; ax.axhline(0,color='#444',ls='--',lw=1)
        for _,r in d.iterrows(): box(ax,r.e,r.att,r.lo,r.hi,r.e<0)
        ax.set_ylim(-.5,.5); ax.set_xlim(-2.6,1.6); ax.set_xticks([-2,-1,0,1]); ax.set_title(f'{t}\n({sp})' if i==0 else f'({sp})',fontsize=9)
        if j==0: ax.set_ylabel('ATT')
        if i==1: ax.set_xlabel('Periods to Treatment')
fig.legend(handles=[plt.Rectangle((0,0),1,1,color=PB),plt.Rectangle((0,0),1,1,color=PP)],labels=['Pre-treatment','Post-treatment'],loc='lower center',ncol=2,frameon=False)
fig.suptitle("Réplica del main_dofile con base 'varying': cada coeficiente pre es el cambio respecto de la ola anterior (e=-1 es un efecto, no una referencia)",fontsize=9.5)
fig.tight_layout(rect=(0,.05,1,.95)); fig.savefig(D+'figuras/event_study_main_varying.png',dpi=150); plt.close()
# 2) tendencias por outcome: por plan_redes y agregado tratado / no tratado
a=pd.read_pickle('rep/analitica_v3.pkl'); a['year']=a.year.astype(int)
a=a[(a.year>=2009)&(a.d_valida==1)&(a.celda_cercana!=1)&(a.grupo_tipo!=4)&a.plan_redes.notna()&(a.cobertura==0)&(a.edad>=18)].copy()
a['trat']=(a.plan_redes>0).astype(int)
Y=[('presion','Medición de presión'),('hta_dx','Diagnóstico de HTA'),('trat_hiper_inc','Tratamiento HTA (incondicional)'),('glucemia_1a','Glucemia medida en el último año'),('trat_hiper','Tratamiento HTA (cond. a diagnóstico)'),('dm_dx','Diagnóstico de diabetes'),('trat_diab_inc','Tratamiento diabetes (incondicional)'),('trat_diab','Tratamiento diabetes (cond.)'),('glucemia','Glucemia (main_dofile)'),('colesterol','Colesterol medido (placebo)'),('mamografia','Mamografía (placebo)'),('papanicolaou','Papanicolaou (placebo)')]
def ser(d,y):
    out=[]
    for yr in (2009,2013,2018):
        g=d[(d.year==yr)].dropna(subset=[y]); 
        if len(g)<30: out.append((yr,np.nan,np.nan,len(g))); continue
        m=np.average(g[y],weights=g.ponderador); n=len(g); se=np.sqrt(m*(1-m)/n) if set(g[y].unique())<={0,1,0.0,1.0} else np.nan
        out.append((yr,m,1.96*se,n))
    return pd.DataFrame(out,columns=['year','m','ci','n'])
rows=[]; COL={0:'#666666',1:'#d6336c',2:'#2c7fd1',3:'#e8a317'}
fig,axs=plt.subplots(4,6,figsize=(18,12))
for k,(y,t) in enumerate(Y):
    r,c=divmod(k,3); a1=axs[r,2*c]; a2=axs[r,2*c+1]
    for p,lab in ((0,'plan 0'),(1,'R1'),(2,'R2'),(3,'R3')):
        s=ser(a[a.plan_redes==p],y); a1.errorbar(s.year+(p-1.5)*.25,s.m,yerr=s.ci,marker='o',ms=4,color=COL[p],label=lab,lw=1.3,capsize=2)
        for _,q in s.iterrows(): rows.append(dict(y=y,grupo=lab,year=q.year,media=q.m,n=q.n))
    for tr,lab,col in ((0,'No tratado (plan 0)','#666666'),(1,'Tratado (R1+R2+R3)','#d6336c')):
        s=ser(a[a.trat==tr],y); a2.errorbar(s.year+(tr-.5)*.25,s.m,yerr=s.ci,marker='o',ms=4,color=col,label=lab,lw=1.3,capsize=2)
        for _,q in s.iterrows(): rows.append(dict(y=y,grupo=lab,year=q.year,media=q.m,n=q.n))
    a1.set_title(t,fontsize=8.5,loc='left'); a1.set_xticks([2009,2013,2018]); a2.set_xticks([2009,2013,2018]); a2.set_title('Agregado',fontsize=8.5,loc='left')
    for ax in (a1,a2): ax.grid(color='#eee'); [ax.spines[s].set_visible(False) for s in ('top','right')]
axs[0,0].legend(fontsize=7,frameon=False); axs[0,1].legend(fontsize=7,frameon=False)
fig.suptitle('Tendencia de cada outcome por plan_redes y agregada tratado vs no tratado · 18+, cobertura pública, medias ponderadas (IC95 binomial simple, sin cluster; no mostrar como inferencia)',fontsize=10)
fig.tight_layout(rect=(0,0,1,.97)); fig.savefig(D+'figuras/tendencias_outcomes_18.png',dpi=120); plt.close()
pd.DataFrame(rows).round(4).to_csv(D+'figuras/tendencias_outcomes_18.csv',index=False)
# 3) tablas de estimadores (todos juntos)
V=pd.read_csv(D+'figuras/res_v3_todo.csv'); W=pd.read_csv(D+'figuras/res_v4_dr.csv')
st=lambda p:'***' if p<.01 else '**' if p<.05 else '*' if p<.1 else ''
V=V[(V.grupo=='primario')&V['pop'].isin(['pub','ddd'])]; V['v']=V.apply(lambda r:f"{r.b:+.3f}{st(r.p_wcb)} ({r.se:.3f})",axis=1)
W=W[W.y.isin(['presion','hta_dx','trat_hiper_inc','glucemia_1a'])].copy(); W['v']=W.apply(lambda r:f"{r.b:+.3f} ({r.se:.3f})",axis=1); W['est']=W.est.str.replace('-','_')
V2=V.rename(columns={'est':'est'})[['edad','cid','y','est','v']]; W2=W[['edad','cid','y','est','v']]
A=pd.concat([V2,W2]); T=A.pivot_table(index=['edad','cid','y'],columns='est',values='v',aggfunc='first')
cols=[c for c in ['X0','X1','X2','IPW','IPW+X1','DR_X0','DR_X1','DR_X2','DDD-X0','DDD-X1'] if c in T.columns]; T=T[cols]
L=['# Tabla de estimadores (primarios; Python, sin contrastar con Stata)\n','ATT (EE). Estrellas = p del wild cluster bootstrap (*<0,10; **<0,05; ***<0,01) en X0, X1, X2, IPW, IPW+X1 y DDD. Las columnas DR_* son `drdid` rc1 corregido con EE bootstrap por provincia (99 réplicas) y no llevan estrellas. Población con cobertura pública salvo DDD. C1 R1 vs plan 0 09-13; C2 R1 vs R2+R3 aún no tratadas; C3 pool; C4 R1 09-18; C5 R2 vs plan 0 13-18; C6 R2 09-13 (placebo); C7 R3 09-13 (placebo).\n']
for e in (18,35,40):
    L.append(f'\n## Edad >= {e}\n'); t=T.loc[e].reset_index(); t['y']=t.y.map(dict(presion='presion',hta_dx='hta_dx',trat_hiper_inc='trat_hiper_inc',glucemia_1a='glucemia_1a'))
    L.append(t.fillna('').to_markdown(index=False)+'\n')
open(D+'tabla_estimadores.md','w').write('\n'.join(L)); print('ok')
