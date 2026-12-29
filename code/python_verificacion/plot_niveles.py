import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
from engine import *
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
OUT='/home/user/impact_evaluation_REDES/docs/figuras/'
INK='#191919'; INK2='#666666'
COL={'No REDES (0)':'#8a8a8a','REDES 1':'#257de0','REDES 2':'#e8590c','REDES 3':'#2f9e44'}
plt.rcParams.update({'font.size':9,'axes.edgecolor':'#cccccc','axes.labelcolor':INK2,'xtick.color':INK2,'ytick.color':INK2})
LAB={'presion':'Medición de presión (último año)','glucemia':'Medición de glucemia (alguna vez)','trat_hiper':'Tratamiento de hipertensión','trat_diab':'Tratamiento de diabetes'}
def wm(g,y): g=g.dropna(subset=[y]); return pd.Series({'m':np.average(g[y],weights=g.ponderador),'n':len(g)})
for EDAD in (18,40):
    s,b=load_all(EDAD)
    rows=[]
    for y in OUTS:
        for (yr,k),g in s[s.plan_redes.notna()].groupby(['year','plan_redes']):
            r=wm(g,y); rows.append(dict(y=y,year=yr,grupo={0:'No REDES (0)',1:'REDES 1',2:'REDES 2',3:'REDES 3'}[int(k)],m=r.m,n=r.n))
        z=b.assign(grupo=np.where(b.cobertura_redes_t==1,'REDES 1 (cob. INDEC 2005)','No REDES (cob. INDEC 2005)'))
        for gname,g in z.groupby('grupo'):
            r=wm(g,y); rows.append(dict(y=y,year=2005,grupo=gname,m=r.m,n=r.n))
    T=pd.DataFrame(rows); T.round(4).to_csv(OUT+f'niveles_por_grupo_{EDAD}.csv',index=False)
    fig,axs=plt.subplots(1,4,figsize=(15,4.2))
    for ax,y in zip(axs,OUTS):
        d=T[T.y==y]
        for gname,g in d.groupby('grupo'):
            g=g.sort_values('year')
            if '2005' in gname:
                c='#257de0' if gname.startswith('REDES') else '#8a8a8a'
                ax.plot(g.year,g.m*100,marker='D',ms=6,color=c,mfc='white',mew=1.4,lw=0)
                continue
            gg=g[g.year>=2009]; ax.plot(gg.year,gg.m*100,color=COL[gname],lw=2,marker='o',ms=6,mec='white',mew=1.2,label=gname)
            if gname=='REDES 1':
                p5=d[(d.year==2005)&d.grupo.str.startswith('REDES 1')]; ax.plot([2005,2009],[p5.m.iloc[0]*100,gg.m.iloc[0]*100],color=COL[gname],lw=1,ls=':')
            if gname=='No REDES (0)':
                p5=d[(d.year==2005)&d.grupo.str.startswith('No REDES')]; ax.plot([2005,2009],[p5.m.iloc[0]*100,gg.m.iloc[0]*100],color=COL[gname],lw=1,ls=':')
        ax.set_title(LAB[y],fontsize=9.5,color=INK,loc='left'); ax.set_xticks([2005,2009,2013,2018]); ax.grid(axis='y',color='#eeeeee'); ax.set_axisbelow(True)
        for sp in ('top','right'): ax.spines[sp].set_visible(False)
        ax.set_ylabel('% ponderado' if y=='presion' else '')
    h,l=axs[0].get_legend_handles_labels(); fig.legend(h,l,frameon=False,fontsize=8.5,loc='upper right',ncol=4,bbox_to_anchor=(0.99,0.995))
    fig.suptitle(f'Nivel de cada outcome por grupo de plan_redes · {EDAD}+ años, cobertura==0',x=0.01,ha='left',fontsize=11,color=INK)
    fig.text(0.01,0.005,'Rombos huecos = 2005 (sin plan_redes: REDES 1 = cobertura_redes==1 de INDEC; resto = no REDES), líneas punteadas = empalme no comparable. Muestra: celdas de 08 (sin celda_cercana ni grupo_tipo 4).',fontsize=7.5,color=INK2)
    plt.tight_layout(rect=(0,0.04,1,0.94)); plt.savefig(OUT+f'niveles_por_grupo_{EDAD}.png',dpi=170); plt.close()
    if EDAD==18:
        P=T.pivot_table(index=['y','grupo'],columns='year',values='m').mul(100).round(1); N=T.pivot_table(index=['y','grupo'],columns='year',values='n')
        print(P.to_string())
