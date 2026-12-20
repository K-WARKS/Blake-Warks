import sys; from body import *
def speed(m):
    W=world(m.bones,m.pose); c=W['Chest']; r={}
    for j in ('R_Hand','L_Hand','Head','Hip','L_Foot','R_Foot'): p=W[j][0]-W['root'][0]; r[j]=np.r_[0,np.linalg.norm(np.diff(p,axis=0),axis=1)*100]
    return r
if __name__=='__main__':
    _,_,ids=motlist(sys.argv[1])
    for a,b,first,times in ((15,16,0,(27,35,43,51)),(16,17,0,(34,42,50,58)),(14,15,0,(25,33,41,49)),(14,10,0,(34,42,50,58)),(12,18,2,(17,18)),(37,18,0,(11,14,20)),(40,18,0,(14,)),(18,19,0,(72,248)),(19,13,0,(48,60,80)),(1,3,0,(101,110,125)),(3,13,0,(30,40,55)),(3,1,0,(40,55))):      # from, to, its first frame, at which frames
        for at in times:
            res=[]
            for bl in (2,4,6,8,10):
                m=Chain(ids,[(a,at-6,at,0),(b,first,first+14,bl)]); s=speed(m); res.append('%g: %s'%(bl,'/'.join('%.0f'%s[j][7:17].max() for j in ('R_Hand','L_Hand','Head','R_Foot'))))
            print(a,'@',at,'->',b,'biggest step cm per frame (cane hand/blade hand/head/foot) by blend',' | '.join(res))
