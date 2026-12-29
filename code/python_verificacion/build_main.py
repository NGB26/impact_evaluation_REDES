import pandas as pd, numpy as np, warnings; warnings.filterwarnings('ignore')
U='/root/.claude/uploads/9f19ef3b-d6dc-5f0d-adea-a3397406572a/'
rd=lambda f: pd.read_stata(U+f,convert_categoricals=False)
cl={2005:'421a69db-enfr_2005_clean.dta',2009:'1713e2cb-enfr_2009_clean.dta',2013:'a61f1955-enfr_2013_clean.dta',2018:'84ef7c1a-enfr_2018_clean.dta'}
ix={2005:'2796e6f1-enfr_2005_indec.dta',2009:'9c58ef31-enfr_2009_indec.dta',2013:'a0c83ee1-enfr_2013_indec.dta'}
parts=[]
for y,f in cl.items():
    d=rd(f); d['year']=y; d['id']=d.id.astype('int64')
    if y in ix:
        i=rd(ix[y]); i['id']=i.id.astype('int64'); i=i.drop_duplicates('id')
        d=d.merge(i,on='id',how='left')
    else: d['cobertura_redes']=np.nan
    d=d.rename(columns={'cobertura_redes':'cobertura_redes_t'})
    parts.append(d)
b=pd.concat(parts,ignore_index=True)
# plan_redes
p13=rd('f9b34ed6-enfr_2013_redes.dta'); p13['id']=p13.id.astype('int64'); p13=p13.drop_duplicates('id')[['id','plan_redes_13']]
p18=rd('bf8a735b-enfr_2018_redes.dta'); p18['id']=p18.id.astype('int64'); p18=p18.drop_duplicates('id')[['id','plan_redes_18']]
b=b.merge(p13.assign(year=2013),on=['id','year'],how='left').merge(p18.assign(year=2018),on=['id','year'],how='left')
b['plan_redes']=b[['plan_redes_13','plan_redes_18']].max(axis=1)
b.loc[b.plan_redes==4,'plan_redes']=0
ini={}
for p in (90,26,38,86): ini[p]=2010
for p in (34,54,58,62,6,22,18): ini[p]=2011
for p in (46,14,50,70,74): ini[p]=2012
for p in (10,30,66,78,2): ini[p]=2013
for p in (42,82): ini[p]=2014
ini[94]=2015
b['inicio_redes']=b.provincia.map(ini)
b['t_redes']=((b.cobertura_redes_t==1)|((b.plan_redes>=1)&(b.year==2018))).astype(int)
b['time']=b.year.map({2005:1,2009:2,2013:3,2018:4})
b['t_gvar']=0
b.loc[b.inicio_redes.isin([2010,2011,2012])&(b.t_redes==1),'t_gvar']=3
b.loc[b.inicio_redes.isin([2013,2014,2015])&(b.t_redes==1),'t_gvar']=4
r1=[6,22,26,18,34,38,54,58,62,86,90]
b['redes1']=b.provincia.isin(r1).astype(int)
b['redes_d']=0
b.loc[(b.cobertura_redes_t==1)&(b.redes1==1)&(b.year<2018),'redes_d']=1
b.loc[(b.plan_redes>0)&(b.year==2018),'redes_d']=1
b['edad_grupo']=(np.floor(b.edad/10)*10).clip(upper=60)
b['concentracion_redes']=b.groupby(['year','provincia']).t_redes.transform('mean')
b.to_pickle('rep/main_base.pkl')
print(b.shape); print(b.groupby('year')[['presion','trat_hiper','glucemia','trat_diab']].mean().round(3))
print(pd.crosstab(b.year,b.cobertura_redes_t.fillna(-1)))
print(pd.crosstab(b.year,b.t_gvar))
print(pd.crosstab(b.year,b.plan_redes.fillna(-1)))
print('N cobertura==0 & edad>40:',b[(b.cobertura==0)&(b.edad>40)].groupby('year').size().to_dict())
