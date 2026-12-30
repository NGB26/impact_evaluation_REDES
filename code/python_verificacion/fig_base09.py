import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
R=pd.read_csv('rep/res_flag_E.csv'); R.to_csv('/home/user/impact_evaluation_REDES/docs/figuras/res_flag_E.csv',index=False)
outs=[('presion','Medición de presión'),('hta_dx','Diagnóstico de HTA'),('trat_hiper_inc','Tratamiento HTA (incond.)'),('trat_diab','Tratamiento diabetes (condicionado)'),('colesterol','Colesterol (placebo)')]
yrs=[2005,2009,2013,2018]; tc=2.07; BL,RD='#1f4e9c','#c0392b'
plt.rcParams.update({'font.size':9,'axes.spines.top':False,'axes.spines.right':False})
fig,axs=plt.subplots(2,5,figsize=(18,7.2),sharex=True)
for i,(sp,ttl) in enumerate((('E1_solo marca','Exposición: solo marca INDEC'),('E2_solo R2/R3','Exposición: solo R2/R3 (sin marca)'))):
    for j,(y,t) in enumerate(outs):
        ax=axs[i,j]; ax.axhline(0,color='#333',lw=.8); ax.axvline(2009,color='#333',ls='--',lw=.8)
        d=R[(R.spec==sp)&(R.y==y)].set_index('coef'); b=[d.loc[2005,'b'],0,d.loc[2013,'b'],d.loc[2018,'b']]; se=[d.loc[2005,'se'],0,d.loc[2013,'se'],d.loc[2018,'se']]
        ax.plot(yrs,b,'-',color='#888',lw=1,zorder=1)
        for x,bb,s in zip(yrs,b,se):
            c=BL if x<=2009 else RD
            if x==2009: ax.plot(x,0,'o',mfc='white',mec=BL,ms=6,zorder=3)
            else: ax.errorbar(x,bb,yerr=tc*s,fmt='o',color=c,ms=5,capsize=4,lw=1.4,zorder=2)
        ax.set_xticks(yrs); ax.set_title(t if i==0 else '',fontsize=9.5)
        if j==0: ax.set_ylabel(ttl,fontsize=9)
        ax.set_ylim(-.9,.9) if y in('presion','colesterol') else ax.set_ylim(-.7,.7) if y=='trat_diab' else ax.set_ylim(-.45,.45)
from matplotlib.lines import Line2D
fig.legend(handles=[Line2D([],[],marker='o',color=BL,ls='',label='Pre (2005; 2009 = base, círculo hueco)'),Line2D([],[],marker='o',color=RD,ls='',label='2013 y 2018, cada una contra 2009')],loc='lower center',ncol=2,frameon=False,fontsize=9)
fig.suptitle('Doble diferencia contra 2009 (24 provincias): coeficiente de exposición provincial × ola, FE de provincia y ola, 18+, cobertura pública, con covariables\nBarras = IC 95% con EE por provincia (t24), no bootstrap. Coeficiente = cambio de la brecha para una exposición de 0 a 1. R2/R3 aún no operaban en 2013',fontsize=9)
fig.tight_layout(rect=(0,.04,1,.93)); fig.savefig('/home/user/impact_evaluation_REDES/docs/figuras/event_study_base2009.png',dpi=140)
st=lambda p:'***' if p<.01 else '**' if p<.05 else '*' if p<.1 else ''
R['v']=R.apply(lambda r:f"{r.b:+.3f}{st(r.p_wcb)} ({r.se:.3f})",axis=1)
print(R.pivot_table(index=['spec','y'],columns='coef',values='v',aggfunc='first').to_string())
