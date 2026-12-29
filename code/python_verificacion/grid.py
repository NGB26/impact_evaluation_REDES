import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad')
from load import *
import pyfixest as pf, warnings; warnings.filterwarnings('ignore')
def spec(d,y,rhs,fe):
    f=pf.feols(f'{y} ~ {rhs}'+(f' | {fe}' if fe else ''), data=d, weights='ponderador', vcov={'CRV1':'prov'})
    t=f.tidy().loc['did']; return t['Estimate'],t['Std. Error'],t['Pr(>|t|)'],f._N
wins={'1-2':(2009,2013),'1-3':(2009,2018),'2-3':(2013,2018)}
def grid(edad, outcomes=('presion','glucemia','trat_hiper','trat_diab'), **kw):
    s=base(edad_min=edad, **kw); s['prov']=s.provincia.astype(int); s['grupo']=s.grupo.astype(int)
    s['provyear']=s.prov.astype(str)+'_'+s.year.astype(str)
    rows=[]
    for k in (1,2,3):
        d0=s[s.plan_redes.isin([0,k])].copy(); d0['tr']=(d0.plan_redes==k).astype(float)
        for wn,(y0,y1) in wins.items():
            d=d0[d0.year.isin([y0,y1])].copy(); d['post']=(d.year==y1).astype(float); d['did']=d.tr*d.post
            for y in outcomes:
                if y=='trat_diab' and y1==2018: continue
                dd=d.dropna(subset=[y]).copy()
                if dd.did.sum()==0: continue
                o=dict(edad=edad,etapa=k,vent=wn,y=y,N=len(dd))
                for nm,(rhs,fe) in {'sinFE':('tr + post + did',None),'celda':('did','grupo + year'),'prov':('did','grupo + provyear'),'cov':('did + sexo2 + edad + secundario','grupo + year')}.items():
                    try: b,se,p,n=spec(dd,y,rhs,fe)
                    except Exception as e: b=se=p=np.nan
                    o[nm+'_b']=b; o[nm+'_se']=se; o[nm+'_p']=p
                rows.append(o)
    return pd.DataFrame(rows)
if __name__=='__main__':
    R=pd.concat([grid(18),grid(40)]); R.to_pickle('grid.pkl')
    pd.set_option('display.width',250,'display.max_rows',300,'display.float_format',lambda v:f'{v:.3f}')
    print(R[['edad','etapa','vent','y','N','sinFE_b','sinFE_se','celda_b','celda_se','prov_b','prov_se','cov_b','cov_se']].to_string(index=False))
    for e in (18,40):
        g=R[(R.edad==e)&R.y.isin(['presion','glucemia'])]
        print(f'edad {e}: mediana SE sinFE {g.sinFE_se.median():.3f} | celda+ola {g.celda_se.median():.3f} | celda+prov#ola {g.prov_se.median():.3f} | celda+ola+cov {g.cov_se.median():.3f}')
