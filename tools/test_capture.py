"""Stand-in for the demon capture in src/ride.lua: V rides an Empusa Queen.   usage: python3 tools/test_capture.py src/ride.lua      (the engine's part is that of test_ride.py)"""
import sys, math, os, re
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read(); ev = L.eval
engine = re.search(r"L\.execute\('''(.*?)\n'''\)", open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'test_ride.py'), encoding='utf8').read(), re.S).group(1); L.execute(engine)
L.execute('''
LEN[4000]={ [1000]=120, [1010]=98, [1020]=139, [1040]=121, [1050]=168 }; LEN[0]={ [1]=600, [155]=389 }; LEN[1]={ [10]=68, [11]=85, [60]=48, [61]=70, [62]=119, [203]=139 }; LEN[2]={ [0]=286, [700]=500 }; LEN[20]={ [0]=209, [1]=209, [5]=419, [50]=279, [51]=279, [60]=185, [61]=185, [5000]=60 }
WAY={ [1]={ [10]=2.0/68, [11]=4.0/85, [60]=2.8/48, [61]=5.6/70, [62]=1.8/119, [203]=-4.1/139 }, [20]={ [0]=4.1/209, [1]=4.1/209, [5]=6.3/419 } }
QM={ b=2, i=700, f=0, s=1 }; EM=QM; ST=0
local M=lay(QM); local go=obj("GO", { get_Transform=obj("T", { getJointByName=function(n) assert(n=="Chest", n); return CHEST end }) }); go.who="queen"
local l0=lay(QM); l0.call=(function(old) return function(s,k,...) if k=="set_Speed" then QM.s=...; return end; return old(s,k,...) end end)(l0.call)
-- her chest as in her idle, turned with her
CHEST=obj("Joint", { get_Position=function() local a=2*math.atan(EQ.y, EQ.w); return P(EP.x+math.sin(a)*0.7,EP.y+2.959,EP.z+math.cos(a)*0.7) end, get_Rotation=function() local q={ x=0.694,y=-0.007,z=-0.006,w=0.72 }; return { w=EQ.w*q.w-EQ.y*q.y, x=EQ.w*q.x+EQ.y*q.z, y=EQ.w*q.y+EQ.y*q.w, z=EQ.w*q.z-EQ.y*q.x } end })
QHC=hc("queen"); QHC.get_address=function() return 601 end; VHC.get_address=function() return 602 end; QUEEN=obj("app.Em0103", { get_cachedMotion=obj("Motion", { getLayer=l0 }), get_position=function() return EP end, set_position=function(p) EP=p end, get_rotation=function() return EQ end, set_rotation=function(q) EQ=q end, get_cachedHitController=QHC, get_GameObject=go, get_enemyID=6, set_speedY=0 },
  setmetatable({}, { __index=function(_,k) return k=="<tempStatus>k__BackingField" and { read_qword=function(_,o) return ST|TSV end, write_qword=function(_,o,x) TSV=x end } end }), 600)
E=QUEEN; shared.weakenedNear=function() return true, QUEEN end; FULLS={}
local vc=V.call; V.call=function(s,k,...) if k:find("^setActionFullName") then FULLS[#FULLS+1]=(...); return end; if k:find("^get_cachedMotion") then return obj("Motion", { getLayer=lay(VM), hasMotion=true }) end; if k=="get_catchTarget" then return QUEEN end; return vc(s,k,...) end
sdk.create_managed_string=function(x) return x end; PADF["<padButtonDown>k__BackingField"]=0; local pc=PAD.get_address; PAD.get_address=function() return 55 end; imgui=nil
''')
L.execute('(function() ' + src + '\nend)()')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values())[-6:])
L.execute('''
ENTRY=obj("Info", {}, { EnemyID=12 }, 500); QE=obj("Info", {}, { EnemyID=6 }, 501); PARAM=obj("Param", {}, { Dedicateds=obj("List", { get_Count=2, get_Item=function(i) return i==0 and QE or ENTRY end }) })
CD="app.player.pl0200.Pl0200CheckmateParameter:checkDedicated"; ID="app.fsm2.character.CharacterCaughtTargetIDCheckCondition:evaluate"; BK="app.character.Character:setDynamicMotionBank"; CT="app.character.Character:setCaughtTargetMotion"
ENTRY.call=nil
function strike(on) PADF["<buttonOnFlags>k__BackingField"]=0; run("preUpdateBehavior"); PADF["<buttonOnFlags>k__BackingField"]=on; run("preUpdateBehavior"); STORE={}; HOOK[CD][1]{ 0, PARAM, V, QUEEN }; return HOOK[CD][2](7) end
function asks(id) STORE={}; HOOK[ID][1]{ 0, obj("Cond", {}, { EmID=id }) }; return HOOK[ID][2](9) end
function bank() local a={ 0, V, 333 }; HOOK[BK][1](a); return a[3] end
function said(id) return HOOK[CT][1]{ 0, V, 4000, id } end
CHILD="Checkmate.FinishDedicated.Em0400.Normal."
-- one frame of the engine with him: the state's motions, hers, and his place by them. No order of hers may come from the state
function tick(n) for _=1,n or 1 do
  run("preUpdateBehavior")
  if NODE:sub(1,#LOOPN)==LOOPN then HOOK["app.fsm2.SetBool:update"][1]{ 0, SB }; CLOCK=CLOCK+1; if CLOCK>=300 then VAR=false end
    HOOK["app.fsm2.player.ButtonCheckCondition:evaluate"][1]{ 0, obj("Cond", {}, { GameAction=2, Type=3 }) }; local st=HOOK["app.fsm2.player.ButtonCheckCondition:evaluate"][2](JUMP and 1 or 0)
    if st==1 or not VAR then NODE=CHILD.."Finish.Normal"; VM.b, VM.i, VM.f = 4000, 1040, 0; assert(said(40)=="skip") end end
  local w = WAY[QM.b] and WAY[QM.b][QM.i] or 0; local a = 2*math.atan(EQ.y, EQ.w); EP=P(EP.x+math.sin(a)*w*QM.s, EP.y, EP.z+math.cos(a)*w*QM.s)
  TSV=0; PSV=0; run("preUpdateMotion"); SAFE = PSV & 0x1000000000 ~= 0
  VM.f=VM.f+1; QM.f=QM.f+QM.s; if QM.f>LEN[QM.b][QM.i] then QM.f=LEN[QM.b][QM.i] end
  if VM.f>=LEN[VM.b][VM.i] then
    if VM.i==1000 then NODE=LOOPN..".Normal"; VM.i, VM.f = 1010, 0; assert(said(10)=="skip") elseif VM.i==1010 then VM.f=0 elseif VM.i==1040 then NODE="BaseMove.Fall"; VM.b, VM.i, VM.f = 20, 5000, 0 else VM.f=LEN[VM.b][VM.i] end end
  run("UpdateMotion"); run("preLateUpdateBehavior") end end
function on(dt, x, z, turned) push(0,0); JUMP=nil; NODE="BaseMove.Wait"; VM.b, VM.i, VM.f = 20, 5000, 0; tick(90); DT, CLOCK, VAR = dt, 0, true; EP, EQ = P(0,0,0), { w=1,x=0,y=0,z=0 }; VP, VQ = P(x or 0,0,z or 5), { w=0,x=0,y=1,z=0 }; if turned then VQ={ w=1,x=0,y=0,z=0 } end
  QM.b, QM.i, QM.f, QM.s = 2, 700, 0, 1; VM.b, VM.i, VM.f = 20, 5000, 0; R=strike(0x3000); NODE=CHILD.."DefaultStart"; tick(3); NODE=CHILD.."Start"; VM.b, VM.i, VM.f = 4000, 1000, 30; S0=said(0); PADF["<buttonOnFlags>k__BackingField"]=0 end
function vy() return math.deg(2*math.atan(VQ.y, VQ.w)) end
''')
L.execute('DT=5000')
expect('without the book: as the game has it, and nothing of ours', (ev('strike(0x1000)'), ev('asks(12)'), ev('bank()')), (7, 9, 333))
L.execute('ST=0x2000000'); expect('in the air: the game\'s', ev('strike(0x3000)'), 7); L.execute('ST=0')
L.execute('on(3000)'); expect('with the book: the Behemoth\'s entry, for a bar', (ev('R'), ev('DT')), (500, 2000)); expect('the Behemoth\'s scene, not hers, the others asked as ever', (ev('asks(12)'), ev('asks(6)'), ev('asks(3)')), (1, 0, 9)); expect('and its motions for V', ev('bank()'), 777); expect('she gets no order of the state', ev('S0'), 'skip')
L.execute('tick(2)'); expect('she bows', (ev('QM.b'), ev('QM.i'), ev('QM.s')), (0, 155, 1.3))
L.execute('MAX=0; Y=VP.y; BIG=0; for i=1,60 do local a=VP; tick(); BIG=math.max(BIG, math.sqrt((VP.x-a.x)^2+(VP.y-a.y)^2+(VP.z-a.z)^2)) end'); expect('he is up, where she looks, in no jump', (2.6 < ev('VP.y') < 3.4, abs(ev('VP.z') - ev('EP.z') - 1.07) < 0.4, abs(ev('vy()')) < 25, ev('BIG') < 0.55, ev('SAFE')), (True,) * 5)
for x, z, turned in ((0, -6, True), (5, 0, False), (-3, -3, True)):
    L.execute(f'on(3000, {x}, {z}, {str(turned).lower()}); tick(2); BIG=0; SPIN=0; for i=1,70 do local a, y=VP, vy(); tick(); BIG=math.max(BIG, math.sqrt((VP.x-a.x)^2+(VP.y-a.y)^2+(VP.z-a.z)^2)); SPIN=math.max(SPIN, math.abs((vy()-y+180)%360-180)) end')
    expect(f'from {x}, {z}: he ends the same', (2.6 < ev('VP.y') < 3.4, abs(ev('vy()')) < 25, ev('BIG') < 0.6, ev('SPIN') < 60), (True,) * 4)
L.execute('on(3000); tick(100)'); expect('in the ride', (ev('shared.riding'), ev('shared.ridden.k.name'), ev('QM.i')), (True, 'app.Em0103', 155)); L.execute('push(0,0.5); tick(60); A=QM.i; tick(60)'); expect('a little: she walks', (ev('A') in (155, 10), ev('QM.b'), ev('QM.i'), ev('EP.z') > 1), (True, 1, 11, True))
L.execute('push(0,1); tick(60); A=EP.z; tick(60)'); expect('all the way: she runs', (ev('QM.i'), 4.5 < ev('EP.z') - ev('A') < 5.2), (61, True)); L.execute('push(1,0); tick(40)'); expect('she turns to where the stick points', -95 < ev('deg()') < -75 or 75 < ev('deg()') < 95, True); L.execute('push(0,0); tick(30)'); expect('and stops', ev('QM.i'), 62)
def hit(name, stick, side=None):
    L.execute((f'state.ride.side="{side}"; ' if side else '') + f'on(3000); tick(250); push({stick}); PADF["<buttonOnFlags>k__BackingField"]=0x1000; tick(1); push(0,0); PADF["<buttonOnFlags>k__BackingField"]=0; tick(3)'); return ev('QM.b'), ev('QM.i')
expect('V Attack: the right claw', hit('', '0,0'), (20, 0)); expect('   sped up as in the game', ev('QM.s'), 1.8); L.execute('N=0; while QM.f<70 do tick(); N=N+1 end'); expect('   it strikes after three quarters of a second', 38 < ev('N') < 46, True)
expect('to the right: the counter', hit('', '1,0', 'counter')[1] in (60, 61), True); a = ev('QM.i'); expect('to the left: the other', hit('', '-1,0')[1], 121 - a); expect('or the turning attack, for K to compare', hit('', '1,0', 'turn')[1], a - 10); expect('back: a step away', hit('', '0,-1', 'counter'), (1, 203))
L.execute('on(9000); tick(250); SEQ={}; W=-1; for i=1,700 do PADF["<buttonOnFlags>k__BackingField"]=i%20==0 and 0x1000 or 0; tick(); if QM.b==20 and QM.i~=W then SEQ[#SEQ+1]=QM.i end; W=QM.b==20 and QM.i or -1 end'); expect('pressed on: right, left, both, and anew', [*ev('SEQ').values()][:4], [0, 1, 5, 0])
L.execute('on(3000); tick(250); CLIFF=6; push(0,1); tick(200)'); expect('a wall stops her', (ev('EP.z') < 4.5, ev('QM.b'), ev('QM.i')), (True, 0, 1)); L.execute('CLIFF=999; push(0,0)')
L.execute('on(5000); D0=DT; tick(100); D1=DT; tick(250); D2=DT; tick(300); D3=DT'); expect('the bar buys the first five seconds, then a bar every three', (ev('D0') - ev('D1'), 0 <= ev('D0') - ev('D2') < 400, 1350 < ev('D2') - ev('D3') < 1550), (0, True, True))
L.execute('''function harm(who, by) STORE={}; DI=obj("Info", { get_AttackHitController=by }, { Damage=50.0, DamageReaction=9.0, DamageReactionSubBelowThreshold=9.0 }); return HOOK["app.HitController:damageProc"][1]{ 0, who, DI } end; OTHER=obj("HC",{ get_GameObject=obj("GO",{ get_Name="x" }) },{},99)''')
expect('others do her nothing; V is hurt, not thrown', (ev('harm(QHC, OTHER)'), ev('harm(VHC, OTHER)'), ev('DI:get_field("Damage")'), ev('DI:get_field("DamageReaction")')), ('skip', None, 50.0, 0.0))
L.execute('on(3000); tick(200); Y=VP.y; JUMP=true; tick(2); JUMP=nil; A=QM.b; B=NODE; tick(60); C=VP.y; SA=SAFE; H1=harm(QHC, OTHER); H2=harm(QHC, VHC); tick(30); Q=shared.riding'); expect('off: the finish, on her back until he pushes off, only his own hit counts', (ev('A'), ev('B').endswith('Finish.Normal'), abs(ev('C') - ev('Y')) < 0.8, ev('SA'), ev('H1'), ev('H2'), ev('Q')), (2, True, True, True, 'skip', None, False))
L.execute('X=VP; VP=P(1,2,3); tick(1)'); expect('after that he is the game\'s', (ev('VP.x'), ev('VP.y')), (1, 2)); L.execute('NODE="BaseMove.Wait"; tick(70)'); expect('and so are the finishes', (ev('asks(12)'), ev('bank()')), (9, 333))
L.execute('on(1000); D=DT; tick(100+320)'); expect('no DT left: it ends by itself', ev('NODE').find('Loop'), -1)
L.execute('NODE="BaseMove.Wait"; tick(90); on(3000); VM.b, VM.i, VM.f = 20, 5000, 0; FULLS={}; for i=1,45 do VM.f=0; tick() end'); expect('his motions not there: out of it, not stuck', ev('FULLS[1]'), 'BaseMove.Wait')
CB = '"app.PadInput:checkButton"'
L.execute(f'NODE="BaseMove.Wait"; tick(90); REFUSED=0; function sees(dt, on) DT=dt; PADF["<buttonOnFlags>k__BackingField"]=on; PADF["<padButtonDown>k__BackingField"]=4; STORE={{}}; local a={{ 0, PAD, 4, 0x1000 }}; HOOK[{CB}][1](a); return a[3], PADF["<padButtonDown>k__BackingField"] end')
expect('under a bar with the book: no strike, the bars flash once', (ev('sees(900, 0x3000)'), ev('sees(900, 0x3000)'), ev('REFUSED')), ((0, 4), (0, 4), 1)); expect('without the book, or with a bar: as ever', (ev('sees(900, 0x1000)'), ev('sees(1000, 0x3000)')), ((4, 4), (4, 4)))
L.execute('state.ride.queen=false'); expect('switched off', ev('strike(0x3000)'), 7)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
