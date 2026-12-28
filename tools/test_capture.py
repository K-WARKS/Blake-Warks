"""Stand-in for the demon capture in src/ride.lua: V rides an Empusa Queen.   usage: python3 tools/test_capture.py src/ride.lua      (the engine's part is that of test_ride.py)"""
import sys, math, os, re
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read(); ev = L.eval
engine = re.search(r"L\.execute\('''(.*?)\n'''\)", open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'test_ride.py'), encoding='utf8').read(), re.S).group(1); L.execute(engine)
L.execute('''
LEN[4000]={ [1000]=355, [0]=355 }; LEN[192]={ [1]=120, [2]=98 }; LEN[0]={ [1]=600, [155]=389, [1200]=66 }; LEN[1]={ [10]=68, [11]=85, [60]=48, [61]=70, [62]=119, [203]=139 }; LEN[2]={ [0]=286, [700]=500 }; LEN[20]={ [0]=209, [1]=209, [2]=179, [3]=179, [102]=254, [5]=419, [50]=279, [51]=279, [60]=185, [61]=185, [5000]=60 }
WAY={ [1]={ [10]=2.0/68, [11]=4.0/85, [60]=2.8/48, [61]=5.6/70, [62]=1.8/119, [203]=-4.1/139 }, [20]={ [2]=2.9/179, [3]=2.9/179, [0]=4.1/209, [1]=4.1/209, [5]=6.3/419 } }
QM={ b=2, i=700, f=0, s=1 }; EM=QM; ST=0
local M=lay(QM); local go=obj("GO", { get_Transform=obj("T", { getJointByName=function(n) assert(n=="Swollen_Tail1", n); return TAIL end }) }); go.who="queen"
local l0=lay(QM); l0.call=(function(old) return function(s,k,...) if k=="set_Speed" then QM.s=...; return end; return old(s,k,...) end end)(l0.call)
-- her abdomen as in her idle, turned with her
TAIL=obj("Joint", { get_Position=function() local a=2*math.atan(EQ.y, EQ.w); return P(EP.x+math.sin(a)*-0.439,EP.y+2.098,EP.z+math.cos(a)*-0.439) end, get_Rotation=function() local q={ x=-0.249,y=-0.016,z=0.003,w=0.968 }; return { w=EQ.w*q.w-EQ.y*q.y, x=EQ.w*q.x+EQ.y*q.z, y=EQ.w*q.y+EQ.y*q.w, z=EQ.w*q.z-EQ.y*q.x } end })
QHC=hc("queen"); QHC.get_address=function() return 601 end; VHC.get_address=function() return 602 end; QUEEN=obj("app.Em0103", { get_cachedMotion=obj("Motion", { getLayer=l0 }), get_position=function() return EP end, set_position=function(p) EP=p end, get_rotation=function() return EQ end, set_rotation=function(q) EQ=q end, get_cachedHitController=QHC, get_GameObject=go, get_enemyID=6, set_speedY=0 },
  setmetatable({}, { __index=function(_,k) return k=="<tempStatus>k__BackingField" and { read_qword=function(_,o) return ST|TSV end, write_qword=function(_,o,x) TSV=x end } end }), 600)
E=QUEEN; shared.weakenedNear=function() return true, QUEEN end; DRAWN=true; READY=true; shared.ready=function() return READY and obj("Motion", { hasMotion=function(b,i) return b==192 and i==2 end }) or nil end; VGO=V:call("get_GameObject"); VGO.call=(function(old) return function(s,k,...) if k=="set_DrawSelf" then DRAWN=...; return end; return old(s,k,...) end end)(VGO.call)
local function keeps(l, M) local c=l.call; l.call=function(self,k,...) if k=="set_Speed" then M.s=...; return end; local was=M.s; local a,b=c(self,k,...); if k=="changeMotion" then M.s=was end; return a,b end; return l end
keeps(l0, QM); VLAY=keeps(lay(VM), VM); VM.s=1; TARGET=nil; shared.lockTarget=function() if TARGET then return 1, TARGET end end; SETS={}; for _,i in ipairs({ 22, 27, 47, 49, 62, 75 }) do SETS[i]={ DamageTypeBlown=4 }; OURSETS[i]={ DamageTypeBlown=4 } end; SHOTS={}; QHC.call=(function(old) return function(s,k,...) if k:find("^requestCollider") then SHOTS[#SHOTS+1]={ ..., math.floor(QM.f), QM.i }; return end; return old(s,k,...) end end)(QHC.call); QHC.get_field=function() return 0 end; QHC.set_field=function(_,_,x) ASSET=x end; local cr=sdk.create_resource; sdk.create_resource=function(k,p) if p:find("em0103_UBW_Ride.rcol",1,true) then p="em0400_UBW_Ride.rcol" end; return cr(k,p) end
QUEEN.call=(function(old) return function(s,k,...) if k:find("^get_cachedRequestSetCollider") then return { get_address=function() return 640 end, call=function(_,k,a,c) if k=="getRequestSetGroupsCount" then return GN or 1 elseif k:find("^setRequest") then GN=2; return end; local S=c and OURSETS[c] or not c and SETS[a]; if not S then return nil end; return { add_ref=function(u) return u end, get_field=function(_,k) return S[k] end, set_field=function(_,k,x) S[k]=x end } end } end; return old(s,k,...) end end)(QUEEN.call)
local vc=V.call; V.call=function(s,k,...) if k:find("^get_cachedMotion") then return obj("Motion", { getLayer=VLAY, hasMotion=true }) end; if k=="get_catchTarget" then return QUEEN end; return vc(s,k,...) end
sdk.create_managed_string=function(x) return x end; PADF["<padButtonDown>k__BackingField"]=0; local pc=PAD.get_address; PAD.get_address=function() return 55 end; imgui=nil
''')
L.execute('(function() ' + src + '\nend)()')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values())[-6:])
L.execute('''
ENTRY=obj("Info", {}, { EnemyID=12 }, 500); QE=obj("Info", {}, { EnemyID=6 }, 501); PARAM=obj("Param", {}, { Dedicateds=obj("List", { get_Count=2, get_Item=function(i) return i==0 and ENTRY or QE end }) })
CD="app.player.pl0200.Pl0200CheckmateParameter:checkDedicated"; CT="app.character.Character:setCaughtTargetMotion"; HER="Checkmate.FinishDedicated.Em0103."; K="<buttonOnFlags>k__BackingField"
function strike(on) PADF[K]=0; run("preUpdateBehavior"); PADF[K]=on; run("preUpdateBehavior"); STORE={}; HOOK[CD][1]{ 0, PARAM, V, QUEEN }; return HOOK[CD][2](7) end
OTHER0=obj("HC",{},{},98)
function said(id) return HOOK[CT][1]{ 0, V, 4000, id } end
function tick(n) for _=1,n or 1 do                       -- one frame of the engine with him: the state's motions, hers, and his place by them
  run("preUpdateBehavior")
  local w = WAY[QM.b] and WAY[QM.b][QM.i] or 0; local a = 2*math.atan(EQ.y, EQ.w); EP=P(EP.x+math.sin(a)*w*QM.s, EP.y, EP.z+math.cos(a)*w*QM.s)
  TSV=0; PSV=0; run("preUpdateMotion"); SAFE = PSV & 0x1000000000 ~= 0
  VM.f=VM.f+VM.s; QM.f=math.min(QM.f+QM.s, LEN[QM.b][QM.i])
  if VM.f>=LEN[VM.b][VM.i] then VM.f=LEN[VM.b][VM.i]; if NODE:sub(1,9)=="Checkmate" then NODE="BaseMove.Wait" end end      -- ReturnToWait: at the end of whatever motion he plays, he is out of it
  run("UpdateMotion"); run("preLateUpdateBehavior") end end
function on(dt, x, z, warp, turned) push(0,0); PADF[K]=0; NODE="BaseMove.Wait"; VM.b, VM.i, VM.f = 20, 5000, 0; tick(90); DT=dt; EP, EQ = P(0,0,0), { w=1,x=0,y=0,z=0 }; VP, VQ = P(x or 0,0,z or 5), { w=0,x=0,y=1,z=0 }; if turned then VQ={ w=1,x=0,y=0,z=0 } end
  QM.b, QM.i, QM.f, QM.s = 2, 700, 0, 1; VM.b, VM.i, VM.f, VM.s = 20, 5000, 0, 1; TARGET=nil; R=strike(0x3000); if warp then NODE=HER.."Air.Start"; S0=said(0); VP=P(0,0,0); tick(10); NODE=HER.."Air.WarpToFinish"; VM.b, VM.i, VM.f = 4000, 1000, 41 else NODE=HER.."Ground.Start"; VM.b, VM.i, VM.f = 4000, 1000, 0 end; S1=said(0); PADF[K]=0 end
function vy() return math.deg(2*math.atan(VQ.y, VQ.w)) end
function rise(n) BIG=0; SPIN=0; tick(1); for i=1,n do local a, y=VP, vy(); tick(); BIG=math.max(BIG, math.sqrt((VP.x-a.x)^2+(VP.y-a.y)^2+(VP.z-a.z)^2)); SPIN=math.max(SPIN, math.abs((vy()-y+180)%360-180)) end end
''')
L.execute('DT=5000'); expect('without the book: the game\'s', ev('strike(0x1000)'), 7); L.execute('READY=false'); expect('our motions not loaded yet: the game\'s, nothing paid', (ev('strike(0x3000)'), ev('DT')), (7, 5000)); L.execute('READY=true')
L.execute('on(3000)'); expect('with the book: her own finish, whatever the lot says, for a bar; she gets no order of the state', (ev('R'), ev('DT'), ev('S1')), (501, 2000, 'skip'))
L.execute('tick(1)'); expect('she bows, he leaps by our motion', (ev('QM.b'), ev('QM.i'), ev('VM.b'), ev('VM.i')), (0, 155, 192, 1))
for x, z, warp, turned in ((0, 5, 0, 0), (0, -7, 0, 1), (5, 0, 0, 0), (0, 12, 1, 0), (-9, -3, 1, 0), (0, -12, 1, 1)):
    L.execute(f'on(3000, {x}, {z}, {"true" if warp else "false"}, {"true" if turned else "false"}); rise(85)')
    expect(f'from {x}, {z}{", warped" if warp else ""}: up on her abdomen, looking her way, no jump in place or turn', (abs(ev('VP.y') - 1.65) < 0.25, abs(ev('VP.z') + 1.35) < 0.25, abs(ev('VP.x')) < 0.1, abs(ev('vy()')) < 12, ev('BIG') < 0.75, ev('SPIN') < 60, ev('SAFE'), ev('shared.riding')), (True,) * 8)
L.execute('on(3000, 0, 12, true); tick(1)'); expect('warped, from before her: he comes up at her side, not at her head', (abs(ev('VP.x')) > 2.2, -2.5 < ev('VP.z') < 0.5), (True, True))
L.execute('on(3000); tick(100)'); expect('in the pose, slowly', (ev('VM.b'), ev('VM.i')), (192, 2)); L.execute('tick(60)'); expect('she stands as one who is weakened', (ev('QM.b'), ev('QM.i')), (2, 700)); L.execute('LOW=9; HIGH=0; for i=1,200 do tick(); LOW=math.min(LOW,VP.y); HIGH=math.max(HIGH,VP.y) end'); expect('and he stands still on her, his motion never ends', (ev('HIGH') - ev('LOW') < 0.02, ev('VM.i'), ev('shared.riding')), (True, 2, True))
L.execute('on(3000); tick(160); push(0,0.5); tick(120)'); expect('a little: she walks', (ev('QM.b'), ev('QM.i'), ev('EP.z') > 1), (1, 11, True)); L.execute('push(0,1); tick(60); A=EP.z; tick(60)'); expect('all the way: she runs', (ev('QM.i'), 4.5 < ev('EP.z') - ev('A') < 5.2), (61, True))
L.execute('push(1,0); tick(40)'); expect('she turns to where the stick points', 75 < abs(ev('deg()')) < 95, True); L.execute('push(0,0); tick(30)'); expect('and stops', ev('QM.i'), 62); L.execute('tick(110)'); expect('into her weakened pose', (ev('QM.b'), ev('QM.i')), (2, 700))
def hit(stick): L.execute(f'on(3000); tick(250); push({stick}); PADF[K]=0x1000; tick(1); push(0,0); PADF[K]=0; tick(3)'); return ev('QM.b'), ev('QM.i')
expect('V Attack: the right claw, the short one', (hit('0,0'), ev('QM.s')), ((20, 2), 1.7)); expect('to a side: the counter; back: K\'s pick', (sorted([hit('1,0'), hit('-1,0')]), hit('0,-1')), ([(20, 60), (20, 61)], (20, 50)))
def seq(n): L.execute('on(9000); tick(250); ' + n + '; SEQ={}; W=-1; for i=1,520 do PADF[K]=i%20==0 and 0x1000 or 0; tick(); if QM.b==20 and QM.i~=W then SEQ[#SEQ+1]=QM.i end; W=QM.b==20 and QM.i or -1 end; PADF[K]=0'); return [*ev('SEQ').values()][:4]
expect('pressed on: right, left, the slam, and anew', seq(''), [2, 3, 102, 2]); expect('a target far off: the long claws', seq('TARGET=P(0,0,60)'), [0, 1, 102, 0])
for a in (-60, 100, 170):
    L.execute(f'on(3000); tick(250); TARGET=P(EP.x+4*math.sin(math.rad({a})), 0, EP.z+4*math.cos(math.rad({a}))); PADF[K]=0x1000; tick(1); PADF[K]=0; tick(38)'); expect(f'locked on to one {a} degrees off: she turns to it before she strikes', abs((ev('deg()') - a + 180) % 360 - 180) < 25, True)
L.execute('on(3000); tick(250); TARGET=P(EP.x+5, 0, EP.z); PADF[K]=0x10; tick(120); PADF[K]=0'); expect('lock-on held, standing: she turns to it, too', abs(ev('deg()') - 90) < 8, True)
L.execute('on(3000); tick(250); SHOTS={}; PADF[K]=0x1000; tick(1); PADF[K]=0; tick(75); S1=SHOTS[1]; S2=SHOTS[#SHOTS]; A1=deg()'); expect('our thicker hit goes with the short claw, while it swings', (list(ev('S1').values())[0], 56 <= ev('S1[2]') <= 59, 66 <= ev('S2[2]') <= 69, ev('S1[3]')), (22, True, True, 2))
expect('while he rides her claws only stagger, ours, too', (ev('SETS[22].DamageTypeBlown'), ev('OURSETS[22].DamageTypeBlown'), ev('SETS[62].DamageTypeBlown')), (-1, -1, -1));
SL='"app.HitController:getReactionDamageType"'
L.execute(f'for i=1,400 do PADF[K]=i%20==1 and 0x1000 or 0; tick(); if QM.i==102 then break end end; PADF[K]=0; tick(3); function felt(by, dt, r) STORE={{}}; local d=obj("Info", {{ get_AttackHitController=by }}); local w=obj("app.Em0000", {{}}, {{ ["<systemStatus>k__BackingField"]={{ read_qword=function(_,o) assert(o==16); return dt and 0x408 or 8 end }} }}); HOOK[{SL}][1]{{ 0, obj("HC", {{}}, {{ ["<cachedCharacter>k__BackingField"]=w }}), d }}; return HOOK[{SL}][2](r) end')
expect('the last of three is the slam: it flattens, hers and ours', (ev('QM.i'), ev('SETS[75].DamageTypeBlown'), ev('OURSETS[75].DamageTypeBlown')), (102, 6, 6))
expect('whom the game lets it flatten, it flattens; the rest and those in DT stagger', [ev(x) for x in ('felt(QHC,false,6)', 'felt(QHC,false,0xFFFFFFFF)', 'felt(QHC,false,2)', 'felt(QHC,true,6)', 'felt(QHC,true,0xFFFFFFFF)')], [6, 2, 2, 2, 2])
expect("somebody else's hit in that moment: the game's", (ev('felt(OTHER0,false,0xFFFFFFFF)'), ev('felt(OTHER0,true,6)')), (0xFFFFFFFF, 6));   L.execute('NODE="Damage.x"; tick(5)'); expect('and afterwards they are the game\'s', (ev('SETS[22].DamageTypeBlown'), ev('SETS[75].DamageTypeBlown'), ev('felt(QHC,false,0xFFFFFFFF)')), (4, 4, 0xFFFFFFFF))
L.execute('on(3000); tick(250); CLIFF=6; push(0,1); tick(200)'); expect('a wall stops her', (ev('EP.z') < 4.5, ev('QM.i')), (True, 700)); L.execute('CLIFF=999; push(0,0)')
L.execute('on(5000); D0=DT; tick(100); D1=DT; tick(250); D2=DT; tick(200); D3=DT'); expect('the bar buys the first five seconds, then a bar every three', (ev('D0') - ev('D1'), 0 <= ev('D0') - ev('D2') < 400, 850 < ev("D2") - ev("D3") < 1000), (0, True, True))
L.execute('''function harm(who, by) STORE={}; DI=obj("Info", { get_AttackHitController=by }, { Damage=50.0, DamageReaction=9.0, DamageReactionSubBelowThreshold=9.0 }); return HOOK["app.HitController:damageProc"][1]{ 0, who, DI } end; OTHER=obj("HC",{ get_GameObject=obj("GO",{ get_Name="x" }) },{},99)''')
expect('others do her nothing; V is hurt, not thrown', (ev('harm(QHC, OTHER)'), ev('harm(VHC, OTHER)'), ev('DI:get_field("Damage")'), ev('DI:get_field("DamageReaction")')), ('skip', None, 50.0, 0.0))
def end():
    L.execute('Y=VP.y; Z=VP.z-EP.z; tick(12); A=VM.i; B=QM.i; C=VP.y; D=DRAWN; BIG=0; for i=1,17 do local a=VP; tick(); BIG=math.max(BIG, math.abs(VP.y-a.y), math.abs(VP.z-a.z)) end; E1=QM.b==4000 and QM.i==0; F=VP.z-EP.z; G=DRAWN; tick(3); H=DRAWN; I=VM.f; J=QM.f; VP=P(1,2,3); X1=harm(QHC,OTHER); X2=harm(QHC,VHC); tick(5); M=VP.x; VB=VM.b; VI=VM.i; tick(24); N=DRAWN; O=NODE; SA=VM.f; SB=QM.f; Q=shared.riding')
    expect('he leaps up and back, she still stands', (ev('A'), ev('B'), ev('C') > ev('Y') + 0.6, ev('D')), (1200, 700, True, True)); expect('she drops while he is in the air, over her tail', (ev('E1'), ev('F') < ev('Z') - 1.7, ev('BIG') < 0.25, ev('G')), (True, True, True, True))
    expect('he vanishes, both in the execution at the same frame', (ev('H'), abs(ev('I') - ev('J')) < 2.1, ev('VB'), ev('VI')), (False, True, 4000, 1000)); expect('his place is the game\'s from there on; only his own hits count', (ev('M'), ev('X1'), ev('X2')), (1, 'skip', None)); expect('he is back for the stab, both still at the same frame', (abs(ev('SA') - ev('SB')) < 1.5, ev('SA') > 40, ev('N'), ev('O'), ev('Q')), (True, True, True, 'Checkmate.FinishDedicated.Em0103.Ground.Start', False))
L.execute('on(3000); tick(250); PADF[K]=4; tick(1); PADF[K]=0'); end(); expect('the state may order her again', ev('said(0)'), None); L.execute('tick(400)'); expect('it runs to its end', (ev('NODE'), ev('shared.riding')), ('BaseMove.Wait', False))
L.execute('on(1000); tick(300); W1=shared.riding; for i=1,120 do if shared.riding then tick() end end'); expect('no DT left: the same end by itself', (ev('W1'), ev('shared.riding')), (True, False)); end()
L.execute('on(3000); tick(20); NODE="Damage.x"; tick(2); on(3000); tick(100)'); expect('thrown off on the way up: it starts clean the next time', ev('shared.riding'), True); L.execute('NODE="Damage.x"; tick(20)'); expect('thrown out of the ride: over', (ev('shared.riding'), ev('DRAWN')), (False, True))
CB = '"app.PadInput:checkButton"'
L.execute(f'NODE="BaseMove.Wait"; tick(90); REFUSED=0; function sees(dt, on) DT=dt; PADF[K]=on; PADF["<padButtonDown>k__BackingField"]=4; STORE={{}}; local a={{ 0, PAD, 4, 0x1000 }}; HOOK[{CB}][1](a); return a[3], PADF["<padButtonDown>k__BackingField"] end')
expect('under a bar with the book: no strike, the bars flash once', (ev('sees(900, 0x3000)'), ev('sees(900, 0x3000)'), ev('REFUSED')), ((0, 4), (0, 4), 1)); expect('without the book, or with a bar: as ever', (ev('sees(900, 0x1000)'), ev('sees(1000, 0x3000)')), ((4, 4), (4, 4)))
L.execute('state.ride.queen=false'); expect('switched off', ev('strike(0x3000)'), 7)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
