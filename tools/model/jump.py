import sys; from body import *
def speed(m):
    W=world(m.bones,m.pose); c=W['Chest']; r={}
    for j in ('R_Hand','L_Hand','Head','Hip','L_Foot','R_Foot'): p=W[j][0]-W['root'][0]; r[j]=np.r_[0,np.linalg.norm(np.diff(p,axis=0),axis=1)*100]
    return r
if __name__=='__main__':
    _,_,ids=motlist(sys.argv[1])
    for a,b,go in ((15,16,27),(16,17,34),(14,15,25),(14,10,34)):
        for at in (go,go+8,go+16,go+24):
            res=[]
            for bl in (2,4,6,8,10):
                m=Chain(ids,[(a,at-6,at,0),(b,0,14,bl)]); s=speed(m); res.append('%g: %s'%(bl,'/'.join('%.0f'%s[j][7:17].max() for j in ('R_Hand','L_Hand','Head','R_Foot'))))
            print(a,'@',at,'->',b,'biggest step cm per frame (cane hand/blade hand/head/foot) by blend',' | '.join(res))
