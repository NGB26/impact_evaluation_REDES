import sys; sys.path.insert(0,'/tmp/claude-0/s/922188441020/scratchpad/rep')
from engine import *
EDAD=int(sys.argv[1]) if len(sys.argv)>1 else 18
s,b=load_all(EDAD); res=[]
R1P=[(1,2),(2,3),(1,3),(2,4),(3,4),(1,4)]; YRS1={1:2005,2:2009,3:2013,4:2018}
R2P=[(1,2),(1,3),(2,3)]; YRS2={1:2009,2:2013,3:2018}
for notyet in (True,False):
    d=make_r1(s,b,notyet)
    for y in OUTS:
        for r,(t0,t1) in zip(run(d,y,R1P,notyet,3),R1P):
            r.update(analysis='R1',r1ctrl='-',control='notyet' if notyet else 'never',y=y,y0=YRS1[t0],y1=YRS1[t1],
                     p_wcb=wcb_pair(d,y,t0,t1,notyet),nT0=counts(d.dropna(subset=[y]),t0,d.cls==0),nT1=counts(d.dropna(subset=[y]),t1,d.cls==0)); res.append(r)
        print('R1',notyet,y,flush=True)
for incl in (False,True):
    for notyet in (True,False):
        d=make_r2(s,incl,notyet)
        for y in OUTS:
            for r,(t0,t1) in zip(run(d,y,R2P,notyet,3),R2P):
                r.update(analysis='R2',r1ctrl='R1 como control' if incl else 'R1 excluida',control='notyet' if notyet else 'never',y=y,y0=YRS2[t0],y1=YRS2[t1],
                         p_wcb=wcb_pair(d,y,t0,t1,notyet),nT0=counts(d.dropna(subset=[y]),t0,d.cls==0),nT1=counts(d.dropna(subset=[y]),t1,d.cls==0)); res.append(r)
        print('R2',incl,notyet,flush=True)
R=pd.DataFrame(res); R['lo']=R.att-1.96*R.se; R['hi']=R.att+1.96*R.se
R.to_pickle(f'rep/res_r1r2_{EDAD}.pkl'); R.round(4).to_csv(f'rep/res_r1r2_{EDAD}.csv',index=False)
