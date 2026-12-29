import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
R=pd.read_csv('rep/res_flag_V.csv'); R.to_csv('/home/user/impact_evaluation_REDES/docs/figuras/res_flag_V.csv',index=False)
outs=[('presion','Medición de presión'),('hta_dx','Diagnóstico de HTA'),('trat_hiper_inc','Tratamiento HTA (incond.)'),('trat_diab','Tratamiento diabetes (condicionado)'),('colesterol','Colesterol (placebo)')]
pares=['2005->2009','2009->2013','2013->2018']; e=np.array([-1,0,1]); tc=2.07; BL,RD,GR='#1f4e9c','#c0392b','#2e8b57'
plt.rcParams.update({'font.size':9,'axes.spines.top':False,'axes.spines.right':False})
fig,axs=plt.subplots(2,5,figsize=(18,7.2),sharex=True)
def draw(ax,dd,off,series_col=None):
    x=e+off
    ax.plot(x,dd.b,'-',color=series_col or '#888',lw=1,zorder=1)
    for xi,b,se,ei in zip(x,dd.b,dd.se,e):
        c=series_col or (BL if ei<0 else RD)
        ax.errorbar(xi,b,yerr=tc*se,fmt='o',color=c,ms=5,capsize=4,lw=1.4,zorder=2)
for i,(sp,vs,ttl) in enumerate((('V1_marca',[('eflag',None,'Marca INDEC (≈R1)')],'Solo marca INDEC'),('V2_solo R2/R3',[('s23',GR,'R2+R3')],'Solo R2/R3 (sin marca)'))):
    for j,(y,t) in enumerate(outs):
        ax=axs[i,j]; ax.axhline(0,color='#333',lw=.8); ax.axvline(-.5,color='#333',ls='--',lw=.8)
        for k,(v,col,lab) in enumerate(vs):
            dd=R[(R.spec==sp)&(R['cov']=='X1')&(R.y==y)&(R.coef==v)].set_index('par').loc[pares]; draw(ax,dd,(k-.5*(len(vs)-1))*0.12,col)
        ax.set_xticks(e); ax.set_xticklabels(['-1\n(2005→09)','0\n(2009→13)','1\n(2013→18)'],fontsize=8)
        ax.set_xlim(-1.5,1.5); ax.set_title(t if i==0 else '',fontsize=9.5)
        if j==0: ax.set_ylabel(ttl,fontsize=9)
        ax.set_ylim(-.8,.8) if y in('presion','colesterol') else ax.set_ylim(-.5,.5) if y=='trat_diab' else ax.set_ylim(-.4,.4)
        ax.set_xlabel('Períodos relativos a la entrada de REDES 1 (2013)',fontsize=8)
from matplotlib.lines import Line2D
fig.legend(handles=[Line2D([],[],marker='o',color=BL,ls='',label='Pre-tratamiento'),Line2D([],[],marker='o',color=RD,ls='',label='Post-tratamiento (fila superior: marca; ver nota)'),Line2D([],[],marker='o',color=GR,ls='',label='R2+R3 solas (fila inferior; inactivas en 2013)')],loc='lower center',ncol=3,frameon=False,fontsize=9)
fig.suptitle('Event study "varying" con 2005, estilo csdid_plot: cada coeficiente compara una ola con la inmediata anterior (exposición provincial × post, FE de provincia, 18+, cobertura pública, con covariables)\nBarras = IC 95% con EE por provincia (t24), no bootstrap. Coeficiente = cambio de la brecha para una exposición de 0 a 1',fontsize=9)
fig.tight_layout(rect=(0,.04,1,.93)); fig.savefig('/home/user/impact_evaluation_REDES/docs/figuras/event_study_varying_2005.png',dpi=140)
st=lambda p:'***' if p<.01 else '**' if p<.05 else '*' if p<.1 else ''
R['v']=R.apply(lambda r:f"{r.b:+.3f}{st(r.p_wcb)} ({r.se:.3f})",axis=1)
print(R[(R['cov']=='X1')].pivot_table(index=['spec','coef'],columns='par',values='v',aggfunc='first')[pares].to_string())
