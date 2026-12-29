import sys
src=open('rep/flag_rob.py').read(); head=src[:src.index("Ys=[")].replace("PART=sys.argv[1]; B=int(sys.argv[2])","PART='C'; B=int(sys.argv[1])")
exec(head)
Ys=['presion','hta_dx','trat_hiper_inc','trat_diab','colesterol']; R=[]
z=d[d.edad>=18].copy(); P=pd.get_dummies(z.prov,drop_first=True).values.astype(float); T=pd.get_dummies(z.year,drop_first=True).values.astype(float)
for sn,ex in (('E1_solo marca',['eflag']),('E2_solo R2/R3',['s23'])):
    I=np.hstack([(z[e]*(z.year==y)).values[:,None] for e in ex for y in (2005,2013,2018)]); names=[f'{y}' for e in ex for y in (2005,2013,2018)]
    for y in Ys:
        r=run(z,y,[P,T,I],names,1,B); r['spec']=sn; R.append(r)
    print(sn,flush=True)
pd.concat(R).to_csv('rep/res_flag_E.csv',index=False)
