import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
OUT='/home/user/impact_evaluation_REDES/docs/figuras/'
INK='#191919'; INK2='#666666'; BLUE='#257de0'; ORG='#e8590c'; GREY='#8a8a8a'
plt.rcParams.update({'font.size':9,'axes.edgecolor':'#cccccc','axes.labelcolor':INK2,'xtick.color':INK2,'ytick.color':INK2})
LAB={'presion':'Medición de presión','glucemia':'Medición de glucemia','trat_hiper':'Trat. de hipertensión','trat_diab':'Trat. de diabetes'}
R=pd.read_pickle('rep/res_r1r2_18.pkl'); R['par']=R.y0.astype(str)+'–'+R.y1.astype(str)
def style(ax,t):
    ax.axhline(0,color='#bbbbbb',lw=1); ax.set_title(t,fontsize=9.5,color=INK,loc='left'); ax.grid(axis='y',color='#eeeeee'); ax.set_axisbelow(True)
    for s in ('top','right'): ax.spines[s].set_visible(False)
def ev(df,e_spec):
    rows=[]
    for e,(y0,y1,sign) in e_spec.items():
        r=df[(df.y0==y0)&(df.y1==y1)]
        if len(r): r=r.iloc[0]; rows.append(dict(e=e,att=sign*r.att,lo=sign*r.att-1.96*r.se,hi=sign*r.att+1.96*r.se) if sign>0 else dict(e=e,att=sign*r.att,lo=-r.att-1.96*r.se,hi=-r.att+1.96*r.se))
    return pd.DataFrame(rows)
def draw(ax,d,col,off,label=None,marker='o'):
    for _,r in d.iterrows():
        ax.plot([r.e+off]*2,[r.lo,r.hi],color=col,lw=1.6,solid_capstyle='round'); ax.plot(r.e+off,r.att,marker,ms=6,color=col,mec='white',mew=1.1,label=label); label=None
# R1 evento
fig,axs=plt.subplots(1,4,figsize=(14,3.8))
spec={-2:(2005,2009,-1),0:(2009,2013,1),1:(2009,2018,1)}
for ax,y in zip(axs,LAB):
    for ctl,col,off,mk in (('notyet',BLUE,-0.07,'o'),('never',ORG,0.07,'s')):
        d=ev(R[(R.analysis=='R1')&(R.y==y)&(R.control==ctl)],spec); draw(ax,d,col,off,{'notyet':'notyet (plan 0 + R2/R3 hasta 2013)','never':'nevertreated (solo no REDES)'}[ctl],mk)
    ax.plot(-1,0,'o',ms=6,mfc='white',mec=GREY,mew=1.4); ax.axvline(-0.5,color='#dddddd',ls=(0,(3,3))); style(ax,LAB[y]); ax.set_xticks([-2,-1,0,1]); ax.set_xticklabels(['2005','2009\n(ref.)','2013','2018'])
h,l=axs[0].get_legend_handles_labels(); fig.legend(h,l,frameon=False,ncol=2,loc='upper right',bbox_to_anchor=(0.99,0.99),fontsize=8.5)
fig.suptitle('REDES 1 · csdid por olas (2005–2018) · ATT contra la ola 2009',x=0.01,ha='left',fontsize=11,color=INK)
fig.text(0.01,0.005,'18+, cobertura==0, con ponderador. IC 95% con bootstrap por provincia (999 réplicas). 2005: tratados = cobertura_redes==1 (INDEC) en provincias con celda R1; controles = cobertura_redes==2. Circulo hueco = referencia.',fontsize=7.5,color=INK2)
plt.tight_layout(rect=(0,0.04,1,0.92)); plt.savefig(OUT+'r1_event_study.png',dpi=170); plt.close()
# R1 pares
PAR=['2005–2009','2009–2013','2005–2013','2009–2018','2013–2018','2005–2018']
fig,axs=plt.subplots(1,4,figsize=(14,3.8))
for ax,y in zip(axs,LAB):
    for ctl,col,off,mk in (('notyet',BLUE,-0.1,'o'),('never',ORG,0.1,'s')):
        d=R[(R.analysis=='R1')&(R.y==y)&(R.control==ctl)].set_index('par').loc[PAR]
        for i,(p,r) in enumerate(d.iterrows()):
            ax.plot([i+off]*2,[r.lo,r.hi],color=col,lw=1.6); ax.plot(i+off,r.att,mk,ms=6,color=col,mec='white',mew=1.1,label=ctl if i==0 else None)
    style(ax,LAB[y]); ax.set_xticks(range(6)); ax.set_xticklabels([p.replace('–','–\n') for p in PAR],fontsize=7.5)
    ax.axvspan(-0.5,0.5,color='#f1f1f1',zorder=0)
h,l=axs[0].get_legend_handles_labels(); fig.legend(h,l,frameon=False,ncol=2,loc='upper right',bbox_to_anchor=(0.99,0.99),fontsize=8.5)
fig.suptitle('REDES 1 · comparaciones de a pares de olas (DiD 2x2)',x=0.01,ha='left',fontsize=11,color=INK)
fig.text(0.01,0.005,'Sombreado = 2005–2009 (placebo: ninguna celda tratada). 2013–2018 compara dos olas con R1 ya tratada (cambio de exposición, no entrada). Pares con 2005: composición del control distinta (2005 = todos los no-R1).',fontsize=7.5,color=INK2)
plt.tight_layout(rect=(0,0.04,1,0.92)); plt.savefig(OUT+'r1_pares.png',dpi=170); plt.close()
# R2 evento (filas: notyet / never; series: R1 excluida / incluida)
fig,axs=plt.subplots(2,4,figsize=(14,6.6))
spec2={-2:(2009,2013,-1),0:(2013,2018,1)}
for i,ctl in enumerate(('notyet','never')):
    for ax,y in zip(axs[i],LAB):
        for r1,col,off,mk in (('R1 excluida',BLUE,-0.07,'o'),('R1 como control',ORG,0.07,'s')):
            d=ev(R[(R.analysis=='R2')&(R.y==y)&(R.control==ctl)&(R.r1ctrl==r1)],spec2); draw(ax,d,col,off,r1,mk)
        ax.plot(-1,0,'o',ms=6,mfc='white',mec=GREY,mew=1.4); ax.axvline(-0.5,color='#dddddd',ls=(0,(3,3))); style(ax,LAB[y] if i==0 else ''); ax.set_xticks([-2,-1,0]); ax.set_xticklabels(['2009','2013\n(ref.)','2018'])
        if y=='presion': ax.set_ylabel({'notyet':'Control: notyet','never':'Control: nevertreated'}[ctl])
h,l=axs[0,0].get_legend_handles_labels(); fig.legend(h,l,frameon=False,ncol=2,loc='upper right',bbox_to_anchor=(0.99,0.995),fontsize=8.5)
fig.suptitle('REDES 2 · csdid (2009–2018) · ATT contra la ola 2013',x=0.01,ha='left',fontsize=11,color=INK)
fig.text(0.01,0.005,'18+, cobertura==0, con ponderador; IC 95% con bootstrap por provincia. 2005 no se puede usar: no hay forma de identificar celdas R2 en 2005. Ninguna celda R2 estaba activa en 2013 (primer ingreso: 2014-08-11).',fontsize=7.5,color=INK2)
plt.tight_layout(rect=(0,0.03,1,0.94)); plt.savefig(OUT+'r2_event_study.png',dpi=170); plt.close()
# R2 pares (notyet)
PAR2=['2009–2013','2009–2018','2013–2018']
fig,axs=plt.subplots(1,4,figsize=(14,3.8))
for ax,y in zip(axs,LAB):
    for r1,col,off,mk in (('R1 excluida',BLUE,-0.1,'o'),('R1 como control',ORG,0.1,'s')):
        d=R[(R.analysis=='R2')&(R.y==y)&(R.control=='notyet')&(R.r1ctrl==r1)].set_index('par').loc[PAR2]
        for i,(p,r) in enumerate(d.iterrows()):
            ax.plot([i+off]*2,[r.lo,r.hi],color=col,lw=1.6); ax.plot(i+off,r.att,mk,ms=6,color=col,mec='white',mew=1.1,label=r1 if i==0 else None)
    style(ax,LAB[y]); ax.set_xticks(range(3)); ax.set_xticklabels(PAR2)
h,l=axs[0].get_legend_handles_labels(); fig.legend(h,l,frameon=False,ncol=2,loc='upper right',bbox_to_anchor=(0.99,0.99),fontsize=8.5)
fig.suptitle('REDES 2 · comparaciones de a pares de olas (control notyet)',x=0.01,ha='left',fontsize=11,color=INK)
fig.text(0.01,0.005,'2009–2013 es el placebo (R2 todavía sin tratar). 2009–2018 y 2013–2018 son los efectos de interés. Con nevertreated los pares con 2018 son idénticos (R3 ya está tratada en 2018).',fontsize=7.5,color=INK2)
plt.tight_layout(rect=(0,0.04,1,0.92)); plt.savefig(OUT+'r2_pares.png',dpi=170); plt.close()
# tablas markdown
def fm(r):
    s='***' if r.p_wcb<0.01 else '**' if r.p_wcb<0.05 else '*' if r.p_wcb<0.1 else ''
    return f"{r.att:+.3f}{s} ({r.se:.3f})"
R['c']=R.apply(fm,axis=1)
L=['# R1 y R2: event study y pares de olas (18+, cobertura==0)\n','Entre paréntesis: EE bootstrap por provincia. Estrellas según el p del wild cluster bootstrap-t restringido (* <0,10; ** <0,05; *** <0,01). ATT = (Δ tratadas) − (Δ controles).\n']
t=R[R.analysis=='R1'].pivot_table(index=['y','control'],columns='par',values='c',aggfunc='first')[PAR]
L.append('\n## REDES 1\n\n'+t.to_markdown()+'\n')
t=R[R.analysis=='R2'].pivot_table(index=['y','r1ctrl','control'],columns='par',values='c',aggfunc='first')[PAR2]
L.append('\n## REDES 2\n\n'+t.to_markdown()+'\n')
open('/home/user/impact_evaluation_REDES/docs/tabla_r1_r2.md','w').write('\n'.join(L))
