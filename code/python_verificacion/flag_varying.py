import sys
src=open('rep/flag_rob.py').read(); head=src[:src.index("Ys=[")].replace("PART=sys.argv[1]; B=int(sys.argv[2])","PART='V'; B=int(sys.argv[1])")
exec(head)
Ys=['presion','hta_dx','trat_hiper_inc','trat_diab','colesterol']
R=[]; E=18
z0=d[d.edad>=E].copy()
for a,b_ in ((2005,2009),(2009,2013),(2013,2018)):
    z=z0[z0.year.isin([a,b_])].copy(); z['post']=(z.year==b_)*1.0
    P=pd.get_dummies(z.prov,drop_first=True).values.astype(float)
    for sn,ex in (('V1_marca',['eflag']),('V2_marca + R2/R3',['eflag','s23'])):
        I=np.hstack([(z[e]*z.post).values[:,None] for e in ex]); names=[f'{e}' for e in ex]
        for x1 in (0,1):
            for y in Ys:
                r=run(z,y,[P,z[['post']].values,I],names,x1,B); r['spec']=sn; r['cov']='X1' if x1 else 'X0'; r['par']=f'{a}->{b_}'; R.append(r); 
    print(a,b_,flush=True)
pd.concat(R).to_csv('rep/res_flag_V.csv',index=False)
