import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
OUT='/home/user/impact_evaluation_REDES/docs/figuras/'
BLUE='#257de0'; GREY='#8a8a8a'; INK='#191919'; INK2='#666666'
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':9,'axes.edgecolor':'#cccccc','axes.labelcolor':INK2,'xtick.color':INK2,'ytick.color':INK2})
def panel(ax,df,title,ref=None,xlabs=None):
    ax.axhline(0,color='#bbbbbb',lw=1,zorder=1); ax.axvline(-0.5,color='#dddddd',lw=1,ls=(0,(3,3)),zorder=1)
    for _,r in df.iterrows():
        c=GREY if r.e<0 else BLUE
        ax.plot([r.e,r.e],[r.lo,r.hi],color=c,lw=1.6,zorder=2,solid_capstyle='round')
        ax.plot(r.e,r.att,'o',ms=6,color=c,mec='white',mew=1.2,zorder=3)
    if ref is not None: ax.plot(ref,0,'o',ms=6,mfc='white',mec=GREY,mew=1.4,zorder=3)
    ax.set_title(title,fontsize=9.5,color=INK,loc='left',pad=6)
    ax.grid(axis='y',color='#eeeeee',lw=0.8); ax.set_axisbelow(True)
    for s in ('top','right'): ax.spines[s].set_visible(False)
    ax.set_xticks(sorted(set(list(df.e)+([ref] if ref is not None else []))))
R=pd.read_pickle('rep/res_main.pkl')
outs=[('presion','Medición de presión'),('trat_hiper','Tratamiento de hipertensión'),('glucemia','Medición de glucemia'),('trat_diab','Tratamiento de diabetes')]
fig,axs=plt.subplots(2,4,figsize=(13,6.4),sharex=True)
for j,(y,t) in enumerate(outs):
    for i,sp in enumerate('AB'):
        d=R[(R.spec==sp)&(R.y==y)]; ax=axs[i,j]; panel(ax,d,t if i==0 else '')
        lim=max(abs(d.lo.min()),abs(d.hi.max())); ax.set_ylim(-min(lim,0.6)*1.08,min(lim,0.6)*1.08)
        if j==0: ax.set_ylabel(['(A) Sin covariables, sin pesos','(B) Con covariables y ponderador (DR)'][i],fontsize=9)
        if i==1: ax.set_xlabel('Olas relativas a la entrada',fontsize=8)
fig.suptitle('Réplica del main_dofile: Callaway y Sant\'Anna, notyet, 40+ años, cobertura==0 · ATT por tiempo relativo',x=0.01,ha='left',fontsize=11,color=INK,y=0.99)
fig.text(0.01,0.01,'Gris = pre-tratamiento; azul = post. Bandas: IC 95% con bootstrap por provincia (A: 300 réplicas; B: 150). Tratamiento de diabetes con la definición del main_dofile (2018 sin corregir). Spec. B pierde 2/3 de 2018 por `ingreso` missing.',fontsize=7.5,color=INK2)
plt.tight_layout(rect=(0,0.03,1,0.96)); plt.savefig(OUT+'event_study_replica_main.png',dpi=170); plt.close()
E=pd.read_pickle('rep/res_etapa.pkl'); E=E[E.edad==18]
outs2=[('presion','Medición de presión'),('glucemia','Medición de glucemia'),('trat_hiper','Tratamiento de hipertensión'),('trat_diab','Tratamiento de diabetes')]
fig,axs=plt.subplots(4,3,figsize=(11,10),sharex=False)
for i,(y,t) in enumerate(outs2):
    for k in (1,2,3):
        d=E[(E.y==y)&(E.etapa==k)]; ax=axs[i,k-1]; ref=-1
        panel(ax,d,(f'REDES {k}' if i==0 else ''),ref=ref)
        ax.set_xlim(-2.6,1.6); ax.set_ylim(-0.5,0.5)
        if k==1: ax.set_ylabel(t,fontsize=9)
        if i==3: ax.set_xlabel('Olas relativas a la entrada (-1 = última ola previa)',fontsize=8)
fig.suptitle('Diseño propuesto (08): ATT por etapa contra plan_redes==0 · 18+ años, cobertura==0 · base = última ola previa',x=0.01,ha='left',fontsize=11,color=INK,y=0.995)
fig.text(0.01,0.008,'Círculo hueco = ola de referencia (0 por construcción). Gris = pre; azul = post. FE de celda y ola; IC 95% con cluster por provincia (CRV1). REDES 1 solo tiene una ola previa (2009): sin pre-trend.',fontsize=7.5,color=INK2)
plt.tight_layout(rect=(0,0.02,1,0.97)); plt.savefig(OUT+'event_study_por_etapa.png',dpi=170); plt.close()
# tablas
def fmt(r): 
    s='***' if r.p<0.01 else '**' if r.p<0.05 else '*' if r.p<0.1 else ''
    return f"{r.att:+.3f}{s} ({r.se:.3f})"
R['p']=2*(1-__import__('scipy.stats',fromlist=['norm']).norm.cdf(abs(R.att/R.se)))
L=['## Réplica del main_dofile (CS notyet, 40+, cobertura==0)\n']
for sp,tt in (('A','(A) sin covariables ni pesos'),('B','(B) i.sexo##i.edad_grupo i.secundario i.ingreso##i.laboral, [w=ponderador], DR')):
    t=R[R.spec==sp].copy(); t['c']=t.apply(fmt,axis=1)
    p=t.pivot(index='label',columns='e',values='c').fillna('')
    p.columns=[f'e={int(c)}' for c in p.columns]
    L.append(f'\n### {tt}\n\n'+p.to_markdown()+'\n')
T=E[E.y.isin(['presion','glucemia','trat_hiper','trat_diab'])].copy()
T['c']=T.apply(lambda r:f"{r.att:+.3f} ({r.se:.3f}) [p_wcb={r.p_wcb:.2f}]",axis=1)
p=T.pivot_table(index=['y','etapa'],columns='e',values='c',aggfunc='first').fillna('')
p.columns=[f'e={int(c)}' for c in p.columns]
L.append('\n## Diseño por etapa (08), 18+, base = ola previa\n\n'+p.to_markdown()+'\n')
open('/home/user/impact_evaluation_REDES/docs/tabla_event_study.md','w').write('\n'.join(L))
print('\n'.join(L))
