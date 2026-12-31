"""the book's script against a stand-in game: normal reading, leaving in the loop, a refused line, a pause, DT outside battle"""
import sys
from lupa.lua54 import LuaRuntime
L=LuaRuntime(unpack_returned_tuples=True); g=L.globals()
L.execute(r'''
T=0; os.clock=function() return T end
LOG={}; log={info=function(s) print(string.format("   %6.2f %s",T,s)) end}
json={load_file=function() return nil end,dump_file=function(f,s) SAVED=s end}
imgui=setmetatable({},{__index=function() return function(...) return false end end})
ValueType={new=function() return {} end}; Vector4f={new=function(...) return {...} end}; Vector3f={new=function(x,y,z) return {x=x,y=y,z=z} end}
local function O(name,m,f) local o={_m=m or {},_f=f or {},name=name}
  function o:call(n,...) local x=self._m[n]; if x==nil then error("no "..self.name.."."..n) end; if type(x)=="function" then return x(self,...) end; return x end
  function o:get_field(n) return self._f[n] end; function o:set_field(n,v) self._f[n]=v end
  function o:get_type_definition() return {get_full_name=function() return name end} end
  function o:get_address() return 77 end; function o:get_element(i) return 0x80 end; function o:add_ref() return self end
  return o end
HELD=false; NODE="None"; FRAME=0; LOCK=false; DT=5000; BATTLE=false; PAUSED=false; REFUSE=0; REQ=10; PLAY={}; ENDS={}; SECS={}; WORKS=true
press=O("press",nil,{["<maxTimer>k__BackingField"]=30,["<timer>k__BackingField"]=0})
pad=O("pad",{isFrontInput=false,isBackInput=false}); pad._f["<keyAssignArray>k__BackingField"]=O("arr")
setmetatable(pad._f,{__index=function(_,k) if k=="<padButton>k__BackingField" then return HELD and 0x80 or 0 end end})
local lay=O("layer",{get_SequenceUpdateMode=0,set_SequenceUpdateMode=function() end,get_MotionBankID=20,get_MotionID=902,get_Frame=function() return FRAME end,set_Frame=function(_,f) FRAME=f end,get_Speed=function() return SPEED end,set_Speed=function(_,s) SPEED=s end}); SPEED=1
motion=O("motion",{getLayer=function() return lay end})
wc=O("wc",{["trigger(System.UInt32)"]=function(_,r) REQ=REQ+1; if REFUSE>0 then REFUSE=REFUSE-1; print(string.format("   %6.2f REFUSED %d",T,r)) else PLAY[REQ]=r; ENDS[REQ]=T+SECS[r]; print(string.format("   %6.2f V SPEAKS %d",T,r)) end end,
  ["stopTriggered(System.UInt32, System.Single)"]=function(_,r) print(string.format("   %6.2f V STOPS %d",T,r)) end})
fsm=O("fsm",{getCurrentNodeName=function() return NODE end})
go=O("go",{["getComponent(System.Type)"]=function(_,t) return ({["via.wwise.WwiseContainer"]=wc,["via.motion.Motion"]=motion,["via.motion.MotionFsm2"]=fsm})[t] end})
v=O("app.PlayerV",{get_padInput=pad,get_GameObject=go,get_devilTriggerGauge=function() return DT end,get_isLockOn=function() return LOCK end,get_dtRecoveryPress=press,get_isBattle=function() return BATTLE end})
HOOK={}; CB={}
thread={get_hook_storage=function() ST=ST or {}; return ST end}
local statics={["via.wwise.WwiseDriver.get_RequestId"]=function() return REQ end,["via.wwise.WwiseDriver.getPlayingIdfromRequestId"]=function(_,i) return PLAY[i] and 500+i or 0 end,
 ["via.wwise.WwiseManager.getTriggerIdByRequestId"]=function(_,i) return PLAY[i] or 0 end}
sdk={PreHookResult={},typeof=function(t) return t end,to_managed_object=function(x) return x end,to_int64=function(x) return x end,to_ptr=function(x) return x end,
 get_managed_singleton=function(n) if n=="app.PlayerManager" then return O("pm",{get_manualPlayer=v}) elseif n=="app.GameManager" then return O("gm",{get_isPause=function() return PAUSED end}) end end,
 find_type_definition=function(t) return {get_field=function(_,f) return {get_data=function() return 2 end} end,get_method=function(_,m) return {key=t.."."..m,call=function(_,...) local s=statics[t.."."..m]; if not WORKS or not s then error("no "..t.."."..m) end; return s(...) end} end} end,
 hook=function(m,a,b) HOOK[m.key]={a,b} end}
re=setmetatable({on_frame=function(f) local was=CB.frame; CB.frame=was and function() was(); f() end or f end},{__index=function() return function() end end})
BOOK=O("book",{get_phase=function() return PHASE end,get_cachedBookMotion=motion}); PHASE=0
function B(n) local h=HOOK["app.fsm2.player.pl0200.VBookAction."..n]; h[1]({0,BOOK}); h[2](0) end
function GIVE() local h=HOOK["app.fsm2.player.PlayerDevilTriggerRecoveryAction.checkAddCondition"]; h[1]({}); return h[2](0) end
''')
code=open(sys.argv[1],encoding='utf8').read()
import re
for r,s in re.findall(r'\{ (\d+), ([\d.]+) \}',code): g.SECS[int(r)]=float(s)
i=code.index('local canesMenu = (function()'); j=code.index('\nend)()',i); code=code[:i]+'local canesMenu = function() end'+code[j+len('\nend)()'):]
L.execute(code)
def run(sec,**k):
    for a,b in k.items(): g[a]=b
    for _ in range(int(sec*60)):
        g.T+=1/60
        if not g.PAUSED:
            if g.NODE.startswith('DTR'): g.B('update')
            if g.NODE=='DTRecovery.Loop':
                g.FRAME+=g.SPEED
                if g.FRAME>=550 and g.PHASE==1: g.PHASE=2
                elif g.FRAME<550 and g.PHASE==2: g.PHASE=3
                if g.FRAME>=1280: g.NODE='DTRecovery.End'; g.ENDT=g.T+1
            if g.NODE=='DTRecovery.End' and g.T>g.ENDT: leave()
        for i in list(g.ENDS.keys()):
            if g.T>g.ENDS[i]: g.PLAY[i]=None; g.ENDS[i]=None
        g.CB.frame()
def opened(): g.NODE='DTRecovery.Start'; g.PHASE=0; g.FRAME=0; g.B('start'); run(0.3); g.PHASE=1; run(0.3); g.NODE='DTRecovery.Loop'
def leave(): g.B('end'); g.NODE='None'; g.PHASE=0
def say(s): print('==',s)
g.ENDT=0
say('tap: one stanza'); run(0.05,HELD=True); opened(); run(0.1,HELD=False); run(26)
say('DT empty: Angel, V jumps out of the book in the loop'); g.DT=0; run(0.05,HELD=True); opened(); run(3,HELD=False); leave(); run(2)
say('opens it again at once'); run(0.05,HELD=True); opened(); run(2,HELD=False); leave(); run(12)
say('a refused line'); g.DT=5000; g.REFUSE=2; run(0.05,HELD=True); opened(); run(0.1,HELD=False); run(26)
say('a pause in the line, held on'); run(0.05,HELD=True); opened(); run(4); run(30,PAUSED=True); run(20,PAUSED=False); run(30,HELD=False)
say('Auguries left in the line, then read: the same stanza twice'); run(0.05,HELD=True); opened(); run(3,HELD=False); leave(); run(1)
run(0.05,HELD=True); opened(); run(0.1,HELD=False); run(26); leave(); run(15)
say('a hit cuts the line off: it comes again next time'); run(0.05,HELD=True); opened(); run(4,HELD=False); leave(); g.PLAY[g.REQ]=None; run(15)
print('  bookmark',g.SAVED.bookmarks.auguries); run(0.05,HELD=True); opened(); run(2,HELD=False); leave(); run(15)
say('DT: option off / on, in battle but far from everybody, above three bars'); run(0.05,HELD=True); opened()
print('  off',g.GIVE())
L.execute("imgui.tree_node=function() return true end")
g.SAVED.downtime=True; g.DT=1000; print('  on',g.GIVE()); g.BATTLE=True; print('  battle',g.GIVE()); g.BATTLE=False; g.DT=3001; print('  full',g.GIVE()); leave(); g.DT=0; print('  no book',g.GIVE())
say('the poems switched off: the game\'s two passages in turn, no bookmark, no pacing')
run(20,HELD=False,DT=5000); g.SAVED.features.poems=False; b=dict(g.SAVED.bookmarks); press0=g.press._f['<timer>k__BackingField']; said=[]
def heard(): said.extend(int(x) for x in g.PLAY.values() if not said or said[-1]!=int(x))
g.press._f['<timer>k__BackingField']=0; run(0.05,HELD=True); assert g.press._f['<timer>k__BackingField']==0; opened(); g.DT=1000; assert g.GIVE()==0; g.DT=5000
for _ in range(40): run(0.5); heard(); assert g.SPEED in (None,1,1.0)
print('  ',said,'node',g.NODE); own=[int(re.search(r'key = "%s".*?\{ \{ (\d+)' % k,code).group(1)) for k in ('angel','auguries')]; assert said==own and dict(g.SAVED.bookmarks)==b
run(20,HELD=False); run(0.05,HELD=True); opened(); run(1,HELD=False); leave(); run(1/60); assert int(list(g.PLAY.values())[-1])==own[0]; run(20); g.SAVED.features.poems=True
say('Angel with the button held on: Auguries after it, and no farther than its own end'); run(20,HELD=False,DT=0); n=g.SAVED.bookmarks.auguries
run(0.05,HELD=True); opened(); run(34); print('  node',g.NODE,'bookmark',n,'>',g.SAVED.bookmarks.auguries); assert g.SAVED.bookmarks.auguries!=n and g.NODE=='DTRecovery.Loop'
say('lock-on + back, held on'); run(40,HELD=False); g.DT=5000; g.LOCK=True; n=g.SAVED.bookmarks.auguries
L.execute("pad._m.isBackInput=true"); run(0.05,HELD=True); opened(); run(30); print('  bookmark',n,'>',g.SAVED.bookmarks.auguries); assert g.SAVED.bookmarks.auguries!=n
say('Angel, let go: only Angel'); run(40,HELD=False); g.LOCK=False; g.DT=0; n=g.SAVED.bookmarks.auguries; run(0.05,HELD=True); opened(); run(0.1,HELD=False); run(40); assert g.SAVED.bookmarks.auguries==n
say('the book closes while a line waits for its page: the line is for next time'); run(40,HELD=False); g.DT=5000; n=g.SAVED.bookmarks.auguries; r=g.REQ
run(0.05,HELD=True); opened(); run(0.2,HELD=False); run(20)
g.NODE='None'; leave(); run(5); m=g.SAVED.bookmarks.auguries; run(0.05,HELD=True); opened()
while g.FRAME<551 or g.PHASE==1: run(1/60)
run(0.1); r=g.REQ; g.NODE='DTRecovery.End'; g.ENDT=g.T+3; run(0.2,HELD=False); run(8); print('  lines after it',g.REQ-r); assert g.REQ==r
say('the easter egg: lock-on, a full circle and read, with the cane powered up')
L.execute("""pad._m.isBackInput=false; STICK={x=0,y=0}; MAG=0; POWER=true
local old=getmetatable(pad._f).__index
getmetatable(pad._f).__index=function(t,k) if k=="<axisRaw_L>k__BackingField" then return STICK elseif k=="<axisMagnitudeL>k__BackingField" then return MAG end; return old(t,k) end
v._f.PhotonSword={call=function() return POWER end}""")
import math
def circle(deg, lock=True, power=True, secs=0.8):
    run(40,HELD=False); g.NODE='None'; g.PHASE=0; g.DT=0; g.LOCK=lock; g.POWER=power; n=int(secs*60); r=g.REQ; g.MAG=1.0
    for i in range(n+1): a=math.radians(deg*i/n); g.STICK.x=math.sin(a); g.STICK.y=math.cos(a); run(1/60)
    run(0.05,HELD=True); g.MAG=0.0; opened(); run(0.1,HELD=False); run(3); line=[int(x) for x in g.PLAY.values()]; leave(); return line
eggs={int(x) for x in re.findall(r'\{ (\d+), [\d.]+ \}',next(l for l in code.split('\n') if 'key = "trish_pasta"' in l))}
for what,a,want in (('full circle',(360,),True),('the other way',(-360,),True),('half a circle',(180,),False),('too slow',(360,True,True,4.0),False),('no lock-on',(360,False),False),('cane not powered up',(360,True,False),False)):
    got=circle(*a); print('  ',what,got); assert bool(eggs&set(got))==want,what

