import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D='/home/user/impact_evaluation_REDES/docs/'; R=pd.read_csv('rep/res_prov_18.csv'); R['year']=R.coef.str[-4:].astype(int); R['var']=R.coef.str[:-5]
outs=[('presion','Medición de presión'),('hta_dx','Diagnóstico de HTA'),('trat_hiper_inc','Tratamiento HTA (incond.)'),('glucemia','Medición de glucemia'),('colesterol','Colesterol (placebo)')]
fig,axs=plt.subplots(2,5,figsize=(15,6.2),sharex=True)
tc=2.07
for i,(sp,vs,ttl) in enumerate((('S1_R1 solo',[('s1','R1','#d6336c')],'Exposición: share R1'),('S3_R1 + R2/R3',[('s1','R1','#d6336c'),('s23','R2+R3 (aún inactivas en 2013)','#2c7fd1')],'R1 y R2+R3 juntas'))):
    for j,(y,t) in enumerate(outs):
        ax=axs[i,j]; ax.axhline(0,color='#444',ls='--',lw=1); 
        for k,(v,lab,c) in enumerate(vs):
            d=R[(R.spec==sp)&(R['cov']=='X1')&(R.y==y)&(R['var']==v)].sort_values('year'); x=d.year.values+(k-.5*(len(vs)-1))*0.7
            ax.errorbar(x,d.b,yerr=tc*d.se,fmt='o',color=c,ms=4,capsize=2,lw=1.3,label=lab)
            ax.plot(2009+(k-.5*(len(vs)-1))*0.7,0,'o',mfc='white',mec=c,ms=5)
        ax.axvspan(2005.5,2009.5,color='#eef3fb',zorder=0); ax.set_xticks([2005,2009,2013,2018]); ax.set_title(t if i==0 else '',fontsize=9)
        if j==0: ax.set_ylabel(ttl,fontsize=9)
        ax.set_ylim(-.8,.8) if y in('presion','colesterol') else ax.set_ylim(-.4,.4)
        if i==1 and j==0: ax.legend(fontsize=7,frameon=False,loc='lower left')
fig.suptitle('Diseño agregado por provincia (24 provincias, 2005-2018, base 2009): coeficiente de exposición × ola, 18+, cobertura pública, con covariables\nCírculo hueco = 2009 (base). Fondo celeste = pre-período 2005-09. Barras = IC 95% con EE por provincia (t24), no bootstrap; coeficiente = cambio para un share de 0 a 1',fontsize=9)
fig.tight_layout(rect=(0,0,1,.92)); fig.savefig(D+'figuras/event_study_agregado_provincia.png',dpi=140)
st=lambda p:'***' if p<.01 else '**' if p<.05 else '*' if p<.1 else ''
R['v']=R.apply(lambda r:f"{r.b:+.3f}{st(r.p_wcb)} ({r.se:.3f})",axis=1); L=['# Diseño agregado por provincia con 2005 (Python; sin contrastar con Stata)\n','Coeficientes de exposición provincial (share de R1, de cualquier REDES, o R1 y R2+R3 juntas; `docs/figuras/exposicion_provincial.csv`) × ola, con 2009 como base; EE por provincia; estrellas = p del wild cluster bootstrap (999 réplicas en S1 y 399 en S2/S3). 18+, cobertura pública, FE de provincia y ola. 2005 = pre-tendencia; 2013 = efecto de corto plazo de R1 (R2 y R3 aún sin operar); 2018 = efecto acumulado.\n']
for sp in R.spec.unique():
    for c in ('X0','X1'):
        t=R[(R.spec==sp)&(R['cov']==c)].pivot(index='y',columns='coef',values='v'); L.append(f'\n## {sp}, {c}\n\n'+t.to_markdown()+'\n')
open(D+'tabla_agregado_provincia.md','w').write('\n'.join(L))
