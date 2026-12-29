import pandas as pd, numpy as np, warnings
warnings.filterwarnings('ignore')
D='/root/.claude/uploads/9f19ef3b-d6dc-5f0d-adea-a3397406572a/'
def base(edad_min=18, excl_cercana=True, incl_tipo4=False, df=None):
    a=pd.read_stata(D+'6d6c0a56-enfr_analitica.dta', convert_categoricals=False) if df is None else df
    a['year']=a['year'].astype(int)
    a=a[(a.cobertura==0)&(a.edad>=edad_min)&(a.d_valida==1)].copy()
    if excl_cercana: a=a[a.celda_cercana!=1]
    if not incl_tipo4: a=a[a.grupo_tipo!=4]
    a['sexo2']=(a.sexo==2).astype(float).where(a.sexo.notna())
    a=a.dropna(subset=['sexo2','edad','secundario'])
    return a
