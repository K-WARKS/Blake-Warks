"""Stand-in for src/arrive.lua : lock-on moves out of the tattoos.   usage: python3 tools/test_arrive.py src/arrive.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, APP, HOOKS, CALLS, FX = {}, {}, {}, {}, {}
function obj(kind, m, f) return { f=f or {}, get_address=function() return 1 end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end,
  set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end, call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end } end
b = function(k) return "<"..k..">k__BackingField" end
P = function(x,y,z) return { x=x, y=y, z=z } end
function fsm(who) return obj("MotionFsm2", { getCurrentNodeName=function(i) return who.node end }) end
NODE = { Wait="Wait.Battle", Stinger="Stinger.Normal.Start", Skewer="Skewer.Action.Start", HighTime="HighTime.Attack" }
function motion(moving) S.f = S.f + 1; for _, w in pairs(WH) do if w.next then w.node, w.next, w.f = w.next, nil, 0 end end; if moving ~= false then S.hip = 0.95 end; APP.UpdateMotion() end      -- the states change with the motions, after the behaviours
function frame(n, moving) for i=1,n do APP.UpdateBehavior(); motion(moving) end end
function familiar(name)
  local w = { node="Empty" }
  w.o = obj("OrderInfo", { reset=function() w.o.f.Action="" end }, { Action="" }); w.pos = P(1,1,0)
  w.c = obj("ServantController", { ["setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"]=function(n,l,f,m,c,t)
      assert(l==0 and f==10.0 and m==1 and c==0 and t==1); CALLS[#CALLS+1]="order "..n; w.o.f.Action=n end }, { [b"status"]=0, [b"commandType"]=0, [b"isInstruction"]=false, [b"order"]=w.o, CharacteristicParameter=obj("ServantParameter", { get_orderAction=obj("OrderActionParameter", {}, { OrderArea=15.0 }) }) })
  w.f, w.hip, w.fresh = 0, 0.95, true
  w.joint = obj("Joint", { get_LocalPosition=function() return P(0, w.hip, 0) end, set_LocalPosition=function(p) w.hip = p.y end })
  w.motion = obj("Motion", { getLayer=function(i) assert(i==0); return obj("Layer", { get_Frame=function() return w.f end }) end })
  w.mesh = obj("Mesh", { get_Enabled=function() return w.on end, set_Enabled=function(x) w.on=x end })
  w.oem = obj("ObjectEffectManager", { ["requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)"]=function(a,c,d) FX[#FX+1]=a.."-"..c; return {} end })
  w.go = obj(name, { get_cachedMotion=function() return w.motion end, getBlendParts=function(i) assert(i==14); return obj("GameObject", { get_DrawSelf=true }) end, get_GameObject=obj("GameObject", { get_Transform=obj("Transform", { getJointByName=function(n) assert(n=="Hip"); return w.joint end }) }), get_cachedMesh=function() return w.mesh end, get_drawSelf=function() return w.draw end, set_drawSelf=function(x) w.draw=x end, get_cachedEffect=function() return w.oem end, ["triggerSE(System.String)"]=function(n) FX[#FX+1]=n end, get_cachedServantController=w.c, get_position=function() return w.pos end, set_position=function(p) w.pos=p end,
    ["setAction(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"]=function(n,l,a,f,m,c,x,y,z,p) assert(l==0 and x and y and not z); CALLS[#CALLS+1]="begins "..n; w.next=NODE[n] or n..".Start" end }, { [b"appearNo"]=4, [b"cachedMotionFSM2"]=fsm(w) }); return w
end
VW = { node="BaseMove.Wait" }; G, FREE, RECALLS, HI = true, true, false, 2.0
S, GR = familiar("Em5801"), familiar("Em5800"); WH = { [0]=S, [1]=GR }
function cond(appear, from, much) local o = obj("Conditions", {}, { Appear=appear }); o.m={ [0x28]=from, [0x2C]=much }; o.read_float=function(s,a) return s.m[a] end; o.write_float=function(s,a,x) s.m[a]=x end; return o end
CO = { cond(4, 2.5, 997.5), cond(3, 0.0, 1.0) }
SK = obj("ShadowData", {}, { Stinger=1, DartSpecial=true, Spear=true }); GK = obj("GriffonData", {}, { Rush=true, ElectricScissors=1 }); PAD = obj("PadInput", {}, { [b"buttonOnFlags"]=0x11 })
T = { pos=P(3,0,4) }; TARGET = obj("LockOnObject", { get_isValid=true, get_position=function() return T.pos end }); EV = 0; Vector3f = { new=P }
V = obj("PlayerV", { get_lockOnTarget=function() return TARGET end, get_targetLengthXZ=function() return math.sqrt(T.pos.x^2+T.pos.z^2) end, get_systemStatus=obj("CharacterStatus", { getRawData=function() return EV end }), get_shadow=S.go, get_griffon=GR.go, isGround=function() return G end, get_groundHeight=function() return G and 0.0 or HI end, get_isInstructionGesture=function() return FREE end, get_position=function() return P(0, G and 0 or HI, 0) end, get_padInput=PAD,
  summonsServant=function(who, seq, kind, draw) assert(kind==-2 and seq==false and draw==true); local w = WH[who]; if w.c.f[b"status"]==0 then w.c.f[b"status"]=1; w.c.f[b"isInstruction"]=true; w.o.f.Action="Appear"; CALLS[#CALLS+1]="summon "..who end end,
  setInstructionAction=function(c) assert(c.f[b"isInstruction"]==false); CALLS[#CALLS+1]="gesture" end,
  ["setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"]=function(a) CALLS[#CALLS+1]="pose "..a; VW.node = a==4 and "SummonShadow.Air.Air-Summon_Shadow" or "SummonGriffon.Air.Summon" end },
  { [b"cachedMotionFSM2"]=fsm(VW), _IsSummon=false, [b"saveData"]=obj("VData", {}, { Shadow=SK, Griffon=GK }),
    CharacteristicParameter=obj("GilverParameter", {}, { ServantAppear=obj("A", {}, { Shadow=obj("S", {}, { ConditionsList=obj("List", { get_Count=2, get_Item=function(i) return CO[i+1] end }) }) }) }) })
function getV() return V end; shared = { on=function(k) return not (OFF and OFF[k]) end, aboard=function() return ABOARD==true end, his=function() return ABOARD==true or HIS==true end, arriveOff=false, recallHeld=function() return RECALLS end }; log = { info=function(x) LOG[#LOG+1]=x end }
re = { on_script_reset=function(f) RESET=f end, on_application_entry=function(n,f) APP[n]=f end }
local store
thread = { get_hook_storage=function() return store end }
sdk = { create_managed_string=function(x) return x end, to_ptr=function(x) return x end, PreHookResult={ SKIP_ORIGINAL="skip" }, to_int64=function(x) return x==true and 1 or x==false and 0 or x end, find_type_definition=function(t) assert(t=="app.PlayerV" or t=="app.ServantController" or t=="app.EnemyWeapon"); return { get_method=function(s,n) return n end } end, hook=function(m,pre,post) HOOKS[m]={pre,post} end }
function game(w, method, command)                       -- as PlayerV.update..CommandCancel at status 0; args[1]: thread context, [2] this
  w.c.f[b"commandType"] = command; store = {}
  if HOOKS[method][1]({ 0, 1 }) ~= "skip" then CALLS[#CALLS+1]="the game" end; RET = HOOKS[method][2](0); frame(1); HIP0 = S.hip; frame(1); HIP1 = S.hip
end
function reset() for _, w in pairs(WH) do w.c.f[b"status"]=0; w.o.f.Action=""; w.node="Empty"; w.draw=false; w.on=false; w.pos=P(1,1,0) end; FX={}; VW.node="BaseMove.Wait"; for i=1,8 do APP.UpdateBehavior() end; for _, w in pairs(WH) do w.next=nil; w.node="Empty" end; CALLS={}; G, FREE, RECALLS = true, true, false; HI=2.0 end
function run(w, method, command) game(w, method, command); return table.concat(CALLS, ", ") end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def run(who, command, before=''): L.execute('reset() ' + before); return ev('run')(L.globals()['S' if who == 's' else 'GR'], 'updateShadowCommandCancel' if who == 's' else 'updateGriffonCommandCancel', command)
G_ = 'summon 0, gesture, order %s, begins Wait, begins %s'
expect('Stinger', [run('s', 1), ev('RET')], [G_ % (('Stinger',) * 2), 1]); expect('High Time', run('s', 2), G_ % ('HighTime', 'HighTime')); expect('Skewer', run('s', 16), G_ % ('Skewer', 'Skewer'))
expect('in the air: his pose, her moves of the ground', [run('s', c, 'G=false; S.pos=P(5,2,0)') for c in (1, 2, 16)], [(G_ % (n, n)).replace(', begins ' + n, ', pose 4, begins ' + n) for n in ('Stinger', 'HighTime', 'Skewer')])
L.execute('T.pos=P(3,0,0)'); run('s', 1, 'G=false; S.pos=P(5,2,0)'); expect('she begins on the ground, a metre from him', [ev('S.pos.x'), ev('S.pos.y'), ev('S.pos.z')], [1, 0, 0])
expect('in the air, V not free', run('s', 1, 'G=false; FREE=false'), G_ % (('Stinger',) * 2)); expect('no ground: the game', run('s', 1, 'G=false; HI=20.0'), 'the game')
expect('aboard Nightmare: the game', run('s', 1, 'ABOARD=true;'), 'the game'); L.execute('ABOARD=false')
expect('Stinger not bought', run('s', 1, 'SK.f.Stinger=0'), 'the game'); L.execute('SK.f.Stinger=1')
expect('Griffon', [run('g', c) for c in (4, 8, 32)], ['summon 1, gesture, order %s, begins %s' % (n, n) for n in ('Rush', 'AmbientElectric', 'ElectricScissors')]); expect('Griffon in the air', run('g', 4, 'G=false'), 'summon 1, gesture, order Rush, begins Rush, pose 3')
run('g', 8, 'GR.pos=P(8,2,0)'); expect('Griffon, back: he begins at his side', [ev('GR.pos.x'), ev('GR.pos.y')], [1, 2]); run('g', 4, 'GR.pos=P(8,2,0)'); expect('the others where the summon put him', ev('GR.pos.x'), 8)
expect('Griffon, not bought', [run('g', 4, 'GK.f.Rush=false'), run('g', 32, 'GK.f.ElectricScissors=0')], ['the game', 'the game'])
expect('no direction', run('s', 0), 'the game'); expect('Recall held', run('s', 1, 'RECALLS=true'), 'the game')
expect('no lock-on', run('s', 1, 'PAD.f[b"buttonOnFlags"]=1'), 'the game'); L.execute('PAD.f[b"buttonOnFlags"]=0x11')
expect('already out', run('s', 1, 'S.c.f[b"status"]=1'), 'the game'); expect('on the way in', run('s', 1, 'S.c.f[b"status"]=3'), 'the game')
run('s', 1, 'T.pos=P(5,0,0)'); expect('Stinger, near enough: not seen at once', [ev('S.draw'), ev('S.on')], [False, False]); L.execute('frame(5)')
expect('the puddle, heard; she under the floor, where she was', [ev('table.concat(FX, ", ")'), round(ev('S.hip'), 2), ev('S.pos.x'), ev('S.draw')], ['SND_MOT_EM5801_SHADOW_APPEAR, 2-1', -1.05, 1, False])
L.execute('frame(3, false)'); expect('a motion that stands still: no deeper', round(ev('S.hip'), 2), -1.05)
L.execute('frame(24)'); expect('drawn before the dash, still under', [ev('S.draw'), round(ev('S.hip'), 2)], [True, -1.05]); L.execute('S.node="Stinger.Normal.Loop"; frame(1)'); expect('the dash is its own', ev('S.hip'), 0.95)
run('s', 1, 'T.pos=P(9.5,0,0)'); L.execute('frame(25)'); expect('Stinger, too far: nearer', round(ev('S.pos.x'), 2), 3.0)
run('s', 2, 'T.pos=P(0,0,6.8)'); L.execute('frame(11)'); expect('High Time: under the floor to him, and there the puddle again', [round(ev('S.pos.z'), 2), ev('FX[#FX]'), ev('#FX'), round(ev('S.hip'), 2)], [5.0, '2-1', 3, -1.05])
L.execute('frame(4)'); expect('comes up', [ev('S.draw'), -1.0 < ev('S.hip') < 0.9], [True, True]); L.execute('S.node="HighTimeJump.Attack"; frame(4)'); expect('is up, for the leap, too', ev('S.hip'), 0.95)
run('s', 16, 'T.pos=P(0,0,5)'); expect('Skewer: out of the tattoos by way of Wait, not above the ground for a frame', [ev('S.node'), round(ev('HIP0'), 2), round(ev('HIP1'), 2)], ['Skewer.Action.Start', -1.05, -1.05])
L.execute('frame(20)'); expect('at his side, seen as she comes up', [round(ev('S.pos.z'), 2), ev('S.draw'), -1.0 < ev('S.hip') < 0.5], [0, True, True]); L.execute('frame(25)'); expect('up before the cannon takes her place', ev('S.hip'), 0.95)
run('s', 16, 'T.pos=P(0,0,40)'); L.execute('frame(13)'); expect('Skewer, far off: the range of the game and a little more', round(ev('S.pos.z'), 2), 17.0)
run('s', 2, 'T.pos=P(0,0,13)'); L.execute('frame(12)'); expect('High Time: all the way', round(ev('S.pos.z'), 2), 11.2)
run('s', 1, 'T.pos=P(3,0,4)'); L.execute('S.node="Empty"; frame(12)'); expect('it never began: not left unseen', ev('S.draw'), True)
L.execute('GK.f.Rush=true'); run('g', 4); L.execute('for i=1,20 do APP.UpdateBehavior() end; GR.draw=false; APP.UpdateBehavior()'); expect('Griffon, too; what hides him in the move is let be', [ev('GR.draw'), ev('GR.on'), ev('table.concat(FX, ", ")')], [False, True, 'SND_MOT_EM5800_SUMMON, 0-1, 2-0'])
L.execute('GR.node="Wait.Battle"; APP.UpdateBehavior()'); expect('but not after it', ev('GR.draw'), True)
expect('her air attack from low down, the other conditions as they were', [ev('CO[1].m[0x28]'), ev('CO[1].m[0x2C]'), ev('CO[2].m[0x28]'), ev('CO[2].m[0x2C]')], [0.5, 999.5, 0.0, 1.0])
expect('the summon itself is not hooked', ev('HOOKS.summonsServant'), None)
L.execute('reset(); S.c.f[b"status"]=1; S.pos=P(1,1,0); S.node="Dart.Dart.Start"; for i=1,30 do APP.UpdateBehavior() end; T.pos=P(9,0,9); S.node="Dart.Dart.Loop"; S.pos=P(3.1,1,4); APP.UpdateBehavior()')
expect('her air attack: over the enemy, and there she stays', [round(ev('S.pos.' + a), 2) for a in 'xyz'], [3.0, 1, 4.0])
L.execute('S.node="Wait"; APP.UpdateBehavior(); S.pos=P(1,1,0); S.node="Dart.Dart.Start"; for i=1,30 do APP.UpdateBehavior() end'); expect('none within reach: as the game does it', [ev('S.pos.x'), ev('S.pos.z')], [1, 0])
L.execute('T.pos=P(3,0,4); S.node="Dart.DartRush.Start"; for i=1,5 do APP.UpdateBehavior() end'); expect('only that attack', ev('S.pos.x'), 1)
L.execute('reset(); S.c.f[b"status"]=1; S.o.f.Action="Combo"; EV=16; for i=1,40 do APP.UpdateBehavior() end; EV=0; for i=1,19 do APP.UpdateBehavior() end'); expect('waiting order: not yet, and not in a scene', ev('#CALLS'), 0)
L.execute('for i=1,30 do APP.UpdateBehavior() end'); expect('then it is begun, once', [ev('table.concat(CALLS, ", ")'), ev('S.o.f.Action')], ['begins Combo', ''])
H0 = ev('CO[1].m[0x28]'), ev('CO[2].m[0x28]'); L.execute('OFF={ familiars=true }; APP.UpdateBehavior()'); H1 = ev('CO[1].m[0x28]'), ev('CO[2].m[0x28]'); expect('switched off: the game\'s height again', (H0 != H1, 2.5 in H1), (True, True))
expect('   and the game\'s summon', run('s', 1), 'the game'); L.execute('OFF=nil; APP.UpdateBehavior()'); expect('on again', (ev('CO[1].m[0x28]'), ev('CO[2].m[0x28]')), H0); L.execute('RESET()'); expect('a script reset leaves nothing behind', (ev('CO[1].m[0x28]'), ev('CO[2].m[0x28]')), H1)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
