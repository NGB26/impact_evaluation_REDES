import pandas as pd, numpy as np, warnings; warnings.filterwarnings('ignore')
U='/root/.claude/uploads/9f19ef3b-d6dc-5f0d-adea-a3397406572a/'
R={2009:('/mnt/user-data/uploads/05ba7f8f-9dfe-46b8-8321-3371d0498f5d/trabajoENFR2009.dta','identifi'),2013:('/mnt/user-data/uploads/ff2e3811-7183-45cf-a9c4-fa0ae6b2d69f/trabajoENFR2013.dta','id'),2018:(U+'f6303500-trabajoENFR2018.dta','id')}
def nm(s): return s.where(s.notna())
out=[]
for y,(f,c) in R.items():
    d=pd.read_stata(f,convert_categoricals=False); d['id']=d[c].astype('int64'); d['year']=y
    e=lambda cond, val: pd.Series(np.where(cond,val,np.nan),index=d.index)
    b=lambda col: d[col] if col in d else pd.Series(np.nan,index=d.index)
    biha01,biha02,biha03,biha04=d.biha01,d.biha02,d.biha03,d.biha04
    presion=e((biha01==2)|((biha01==1)&(biha02!=1)&biha02.notna()),0.0); presion[(biha01==1)&(biha02==1)]=1
    presion=pd.Series(np.nan,index=d.index); presion[(biha01==2)|((biha01==1)&biha02.isin([2,3]))]=0; presion[(biha01==1)&(biha02==1)]=1
    fa=d.biha05_02 if y==2018 else d.biha05_01
    th=pd.Series(np.nan,index=d.index); th[(biha03==2)&(biha04==2)|((biha03==2)&(fa==2))]=0; th[(biha03==2)&(biha04==1)&(fa==1)]=1
    gl_col='bidi07' if y==2018 else 'bidi05'
    glu=pd.Series(np.nan,index=d.index); glu[d[gl_col]==4]=0; glu[d[gl_col].isin([1,2,3])]=1
    td=pd.Series(np.nan,index=d.index)
    if y==2018:
        td[((d.bidi01==1)&(d.bidi03==2))|((d.bidi01==1)&(d.bidi03==1)&(d.bidi04_01==2)&(d.bidi04_03==2))]=0
        td[(d.bidi01==1)&(d.bidi03==1)&((d.bidi04_01==1)|(d.bidi04_03==1))]=1
    else:
        td[((d.bidi01==1)&(d.bidi03==2))|((d.bidi01==1)&(d.bidi03==1)&(d.bidi04_01==2))]=0
        td[(d.bidi01==1)&(d.bidi03==1)&(d.bidi04_01==1)]=1
    hta=pd.Series(np.nan,index=d.index); hta[biha03.isin([1,2,3])]=(biha03==2).astype(float)[biha03.isin([1,2,3])]; hta[biha01==2]=0
    thi=th.copy(); thi[biha03.isin([1,3])|(biha01==2)]=0
    dm=pd.Series(np.nan,index=d.index); dm[d.bidi01.isin([1,2])]=(d.bidi01==1).astype(float)[d.bidi01.isin([1,2])]
    tdi=td.copy(); tdi[d.bidi01==2]=0
    g1=pd.Series(np.nan,index=d.index); m=d[gl_col].between(1,4); g1[m]=(d[gl_col]==1).astype(float)[m]
    out.append(pd.DataFrame(dict(id=d.id,year=y,presion_n=presion,trat_hiper_n=th,glucemia_n=glu,trat_diab_n=td,hta_dx=hta,trat_hiper_inc=thi,dm_dx=dm,trat_diab_inc=tdi,glucemia_1a=g1)))
N=pd.concat(out,ignore_index=True)
a=pd.read_stata(U+'6d6c0a56-enfr_analitica.dta',convert_categoricals=False); a['id']=a.id.astype('int64'); a['year']=a.year.astype(int)
a=a.drop_duplicates(['id','year'])
m=a.merge(N,on=['id','year'],how='left')
for v in ['presion','trat_hiper','glucemia','trat_diab']:
    x=m[m.year.isin([2009,2013,2018])]; both=x[v].notna()&x[v+'_n'].notna()
    mism=(x[v].fillna(-9)!=x[v+'_n'].fillna(-9))
    print(v,'coinciden en',round(1-mism.mean(),4),'| discrepancias por año:',mism.groupby(x.year).sum().to_dict())
m=m.drop(columns=['trat_diab']).rename(columns={'trat_diab_n':'trat_diab'})
m=m.drop(columns=['presion_n','trat_hiper_n','glucemia_n'])
m.to_pickle('rep/analitica_nueva.pkl')
print(m[m.year>=2009].groupby('year')[['presion','trat_hiper','glucemia','trat_diab','hta_dx','trat_hiper_inc','dm_dx','trat_diab_inc','glucemia_1a']].mean().round(3))
