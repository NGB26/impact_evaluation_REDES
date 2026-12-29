import pandas as pd, numpy as np, warnings; warnings.filterwarnings('ignore')
U='/root/.claude/uploads/9f19ef3b-d6dc-5f0d-adea-a3397406572a/'
R={2009:('/mnt/user-data/uploads/05ba7f8f-9dfe-46b8-8321-3371d0498f5d/trabajoENFR2009.dta','identifi'),2013:('/mnt/user-data/uploads/ff2e3811-7183-45cf-a9c4-fa0ae6b2d69f/trabajoENFR2013.dta','id'),2018:(U+'f6303500-trabajoENFR2018.dta','id')}
def wq(x,w,k=5):
    ok=x.notna(); o=pd.Series(0,index=x.index)  # 0 = sin dato
    xs=x[ok]; ws=w[ok]; df=pd.DataFrame({'x':xs,'w':ws}).groupby('x').w.sum().sort_index(); cum=(df.cumsum()-df/2)/df.sum()   # midrank ponderado
    q=np.minimum((cum*k).astype(int)+1,k); o[ok]=xs.map(q).astype(int); return o
out=[]
for y,(f,c) in R.items():
    d=pd.read_stata(f,convert_categoricals=False); w=d['ponderacion'] if 'ponderacion' in d else (d['ponderador'] if 'ponderador' in d else None)
    if w is None: print(y,[x for x in d.columns if 'ponder' in x.lower() or 'factor' in x.lower() or 'wgt' in x.lower()]); w=pd.Series(1.0,index=d.index)
    w=pd.to_numeric(w,errors='coerce').fillna(0)
    if y==2009: inc=d['rangoing'].where(d.rangoing.between(1,17))
    elif y==2013: inc=d['rango_ingreso'].where(d.rango_ingreso.between(1,17))
    else: inc=d['bhih01'].where(d.bhih01>0)
    r=pd.DataFrame(dict(id=d[c].astype('int64'),year=y,inc=inc.values))
    out.append(r)
C=pd.concat(out); a=pd.read_pickle('rep/analitica_nueva.pkl')
m=a.merge(C,on=['id','year'],how='left')
m=m.drop_duplicates(['id','year']).reset_index(drop=True)
q=pd.Series(0,index=m.index)
for y in (2009,2013,2018):
    k=m.year==y; q[k]=wq(m.loc[k,'inc'],pd.to_numeric(m.loc[k,'ponderador'],errors='coerce').fillna(0))
m['quintil']=q
m['cob_arm']=m.cobertura
print(m[m.year>=2009].groupby('year').agg(sin_dato=('quintil',lambda s:(s==0).mean()),pub_vieja=('cobertura',lambda s:(s==0).mean()),pub_arm=('cob_arm',lambda s:(s==0).mean())).round(3))
print(m[m.year>=2009].groupby(['year','quintil']).size().unstack())
m.to_pickle('rep/analitica_v3.pkl')
