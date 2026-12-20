import struct,zlib,sys,glob,os
def parse(p):
    d=open(p,'rb').read(); ver=struct.unpack_from('<I',d,23)[0]; big=ver>=7500; S='<QQQ' if big else '<III'; H=24 if big else 12
    def props(o,n):
        r=[]
        for _ in range(n):
            t=chr(d[o]); o+=1
            if t in 'SR': l=struct.unpack_from('<I',d,o)[0]; v=d[o+4:o+4+l]; o+=4+l; v=v.decode('utf8','replace') if t=='S' else v
            elif t in 'fdlibB c'.replace(' ','') and t in 'fdlib':
                n2,enc,cl=struct.unpack_from('<III',d,o); v=(t,n2); raw=d[o+12:o+12+cl]; o+=12+cl; v=(t,n2,enc,raw)
            else: f={'Y':'h','C':'b','I':'i','F':'f','D':'d','L':'q'}[t]; v=struct.unpack_from('<'+f,d,o)[0]; o+=struct.calcsize(f)
            r.append(v)
        return r
    def node(o):
        end,n,pl=struct.unpack_from(S,d,o); nl=d[o+H]; 
        if end==0: return None,o+H+1
        name=d[o+H+1:o+H+1+nl].decode(); po=o+H+1+nl; pr=props(po,n); c=po+pl; kids=[]
        while c<end:
            k,c=node(c)
            if k is None: break
            kids.append(k)
        return (name,pr,kids),end
    o=27; out=[]
    while True:
        k,o=node(o)
        if k is None: break
        out.append(k)
    return ver,out
if __name__=='__main__':
    for p in sys.argv[1:]:
        v,t=parse(p); g={k[0]:k for k in t}; ob=g['Objects'][2]
        from collections import Counter
        c=Counter((o[0],o[1][2]) for o in ob); st=[o[1][1].split('\0')[0] for o in ob if o[0]=='AnimationStack']
        times=0
        for o in ob:
            if o[0]=='AnimationStack':
                for q in o[2]:
                    if q[0]=='Properties70':
                        for r in q[2]:
                            if r[1][0]=='LocalStop': times=max(times,r[1][4]/46186158000)
        print(os.path.basename(p),v,{a+'/'+b:n for (a,b),n in c.items() if a in('Geometry','Model','Deformer','AnimationCurve')}, 'stacks',len(st),st[:60],'%.1fs'%times)
