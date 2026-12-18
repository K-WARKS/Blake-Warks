"""Dump the RSZ blocks (component / action / user data fields) of a DMC5 prefab, FSM or collider file.
usage: python3 rsz.py <rszdmc5.json> <file.pfb|fsmv2|rcol...>   (layouts: rszdmc5.json from alphazolam/RE_RSZ)"""
import json, struct, sys
R = {}
FM={'Bool':'?','F32':'<f','S32':'<i','U32':'<I','Object':'<i','UserData':'<i','Enum':'<i','U64':'<Q','S64':'<q','U8':'B','F64':'<d','S8':'b','U16':'<H','S16':'<h'}
def parse(d,b,trace=False):
    magic,ver,nobj,ninst,nud,_=struct.unpack_from('<6I',d,b); io,do,uo=struct.unpack_from('<3Q',d,b+24)
    objs=struct.unpack_from('<%di'%nobj,d,b+48)
    inst=[struct.unpack_from('<II',d,b+io+8*i) for i in range(ninst)]
    ud={}
    for k in range(nud):
        iid,h,so=struct.unpack_from('<iIQ',d,b+uo+16*k); e=b+so
        while d[e:e+2]!=b'\0\0': e+=2
        ud[iid]=d[b+so:e].decode('utf-16le')
    pos=b+do; out=[]
    al=lambda p,a:(p+a-1)//a*a
    for i,(h,c) in enumerate(inst):
        if i==0: out.append(('null',{}));continue
        t=R['%x'%h]
        if i in ud: out.append((t['name'],{'userdata':ud[i]}));continue
        f={}
        for e in t['fields']:
            cnt=1
            if e['array']: pos=al(pos,4);cnt,=struct.unpack_from('<I',d,pos);pos+=4
            vals=[]
            for _ in range(cnt):
                pos=al(pos,e['align']); sz=e['size']; ty=e['type']
                if ty in('String','Resource'):
                    n,=struct.unpack_from('<I',d,pos);pos+=4;vals.append(d[pos:pos+2*n].decode('utf-16le').rstrip('\0'));pos+=2*n;continue
                raw=d[pos:pos+sz];pos+=sz;fm=FM.get(ty)
                if fm and struct.calcsize(fm)==sz: v=struct.unpack(fm,raw)[0]; v=round(v,4) if isinstance(v,float) else v
                elif ty in('Vec2','Vec3','Vec4','Quaternion','Float2','Float3','Float4','Range','Point','Size'): v=tuple(round(x,4) for x in struct.unpack('<%df'%(sz//4),raw))
                else: v=ty+':'+raw.hex()
                vals.append(v)
            f[e['name']]=vals if e['array'] else vals[0]
        out.append((t['name'],f))
        if trace: print(i,out[-1])
    return objs,out
def show(path):
    d=open(path,'rb').read();b=-1
    while (b:=d.find(b'RSZ\0',b+1))>=0:
        h=struct.unpack_from('<4I',d,b)[1:]
        if h[2]<=1: continue
        print('--- RSZ @',hex(b),h)
        try:
            o,x=parse(d,b)
            for i,(n,f) in enumerate(x): 
                if i and 'NodeWorkEnd' not in n and 'UnderLayerEnd' not in n and 'SelectorFSM' not in n: print('*' if i in o else ' ',i,n,f)
        except Exception as e: print('ERR',repr(e)[:200])
if __name__ == '__main__':
    R.update(json.load(open(sys.argv[1]))); show(sys.argv[2])
