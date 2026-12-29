import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D='/home/user/impact_evaluation_REDES/docs/'; PRIM=['presion','hta_dx','trat_hiper_inc','glucemia_1a']; PLA=['colesterol','mamografia','papanicolaou']
NM={'presion':'Medición de presión','hta_dx':'Diagnóstico de HTA','trat_hiper_inc':'Tratamiento HTA (incondicional)','glucemia_1a':'Glucemia medida en el último año','colesterol':'Colesterol medido','mamografia':'Mamografía','papanicolaou':'Papanicolaou'}
R=pd.concat([pd.read_csv(f'rep/res_v3_{e}.csv') for e in (18,35,40)],ignore_index=True)
# Holm dentro de (edad, cid, est) sobre los 4 primarios
def holm(g):
    p=g.p_wcb.values; o=np.argsort(p); m=len(p); adj=np.empty(m); run=0
    for i,k in enumerate(o): run=max(run,(m-i)*p[k]); adj[k]=min(run,1)
    g=g.copy(); g['p_holm']=adj; return g
parts=[]
for k,g in R[R.grupo=='primario'].groupby(['edad','cid','est','pop']):
    g=holm(g); parts.append(g[['edad','cid','est','pop','y','p_holm']])
P=pd.concat(parts)
R=R.merge(P[['edad','cid','est','pop','y','p_holm']],on=['edad','cid','est','pop','y'],how='left'); R.to_csv(D+'figuras/res_v3_todo.csv',index=False)
f=lambda r:f"{r.b:+.3f} ({r.se:.3f}){'*' if r.p_wcb<.1 else ''}{'*' if r.p_wcb<.05 else ''}{'*' if r.p_wcb<.01 else ''}"
out=['# Resultados v3: 2x2 con FE celda+ola, covariables, IPW y triple diferencia (Python, sin contrastar con Stata)\n',
 'ATT (EE por provincia). Estrellas: p del wild cluster bootstrap-t restringido (*<0,10; **<0,05; ***<0,01). Población con cobertura pública salvo DDD. X1 = edad, edad², sexo, edad×sexo, secundario; X2 = X1 + quintil de ingreso del hogar dentro de cada ola (monto en 2018; rango ordinal en 2009 y 2013). IPW: ps logit por ola, ATT, trimming ps>0,95, ps no re-estimado en el bootstrap. DDD = efecto fijo celda×ola, celda×cobertura y ola×cobertura.\n']
for e in (18,35,40):
    out.append(f'\n## Edad >= {e}: resultados primarios\n')
    for cid,lab in (('C1','C1 · R1 vs plan 0, 2009-13 (principal R1)'),('C2','C2 · R1 vs R2+R3 aún no tratadas, 2009-13'),('C3','C3 · R1 vs plan 0 + R2/R3, 2009-13'),('C4','C4 · R1 vs plan 0, 2009-18'),('C5','C5 · R2 vs plan 0, 2013-18 (principal R2)'),('C6','C6 · R2 vs plan 0, 2009-13 (placebo)'),('C7','C7 · R3 vs plan 0, 2009-13 (placebo)')):
        s=R[(R.edad==e)&(R.cid==cid)&(R.y.isin(PRIM))]
        rows=[]
        for y in PRIM:
            r={'outcome':NM[y]}
            for est in ('X0','X1','X2','IPW','IPW+X1','DDD-X0'):
                q=s[(s.y==y)&(s.est==est)&(s['pop'].isin(['pub','ddd']))]
                r[est]=f(q.iloc[0]) if len(q) else ''
            q=s[(s.y==y)&(s.est=='X0')&(s['pop']=='pub')]
            if len(q): q=q.iloc[0]; r['IC95 WCB (X0)']=f"[{q.lo:+.3f}; {q.hi:+.3f}]" if np.isfinite(q.lo) else ''; r['p Holm']=f"{q.p_holm:.2f}"; r['N']=int(q.N); r['MDE']=f"{q.mde:.3f}"
            rows.append(r)
        out.append(f'\n**{lab}**\n\n'+pd.DataFrame(rows).to_markdown(index=False)+'\n')
    out.append(f'\n### Edad >= {e}: placebos de outcome (colesterol, cáncer), X0\n')
    rows=[]
    for cid in ('C1','C2','C3','C5','C6'):
        for y in PLA:
            q=R[(R.edad==e)&(R.cid==cid)&(R.y==y)&(R.est=='X0')&(R['pop']=='pub')]
            if len(q): rows.append({'comparación':cid,'outcome':NM[y],'X0':f(q.iloc[0]),'N':int(q.iloc[0].N)})
    out.append(pd.DataFrame(rows).pivot(index='comparación',columns='outcome',values='X0').to_markdown()+'\n')
open(D+'tabla_v3.md','w').write('\n'.join(out))
# figura estilo Stata: pre (azul) / post (rosa), IC95 WCB, panel por outcome; fila A = R1 (base 2009), fila B = R2 (base varying: pre e=-1 = 2013 vs 2009; post e=0 = 2018 vs 2013)
for e in (18,40):
    fig,ax=plt.subplots(2,4,figsize=(13,6),sharey=True)
    for j,y in enumerate(PRIM):
        for i,(cids,lab,pts) in enumerate((((('C1',0),('C4',1)),'R1 (A)',None),((('C6',-1),('C5',0)),'R2 (B)',None))):
            a=ax[i,j]; a.axhline(0,color='k',ls='--',lw=1)
            for cid,x in cids:
                q=R[(R.edad==e)&(R.cid==cid)&(R.y==y)&(R.est=='X0')&(R['pop']=='pub')].iloc[0]; col='#e8498a' if x>=0 else '#5aa9e6'
                lo,hi=(q.lo,q.hi) if np.isfinite(q.lo) else (q.b-1.96*q.se,q.b+1.96*q.se)
                a.add_patch(plt.Rectangle((x-.12,lo),.24,hi-lo,color=col,alpha=.35,lw=0)); a.plot(x,q.b,'o',color=col)
            a.set_xlim(-1.6,1.6); a.set_ylim(-.4,.4); a.set_xticks([-1,0,1]); a.set_title((NM[y]+'\n' if i==0 else '')+lab,fontsize=9)
            if j==0: a.set_ylabel('ATT')
            if i==1: a.set_xlabel('Periodos relativos al tratamiento')
    fig.suptitle(f'Event study por etapa, cobertura pública, {e}+ (2x2 FE celda+ola; IC95 por inversión de WCB). R1: solo e=0 (2009→2013) y e=1 (2009→2018); R2: e=-1 es 2009→2013, e=0 es 2013→2018',fontsize=9)
    fig.tight_layout(); fig.savefig(D+f'figuras/event_study_v3_{e}.png',dpi=130); plt.close()
print(len(R),'filas')
