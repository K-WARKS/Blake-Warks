"""Stand-in for src/airbook.lua : reading in a jump.   usage: python3 tools/test_airbook.py src/airbook.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOKS, CALLS = {}, {}, {}
b = function(k) return "<"..k..">k__BackingField" end
function obj(kind, m, f, a) return { f=f or {}, get_address=function() return a or 1 end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end, set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end,
  call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end } end
LEG, ARM, GROUND, RIDE, FULLP = "BaseMove.Jump.JumpUp.JumpUp", "None", false, false, false
PRESS = obj("PressChecker", { get_isSuccess=function() return FULLP end }, { [b"timer"]=30.0 }); DATA = obj("VData", {}, { DTRecovery=true })
LAY = { f=0.0, mode=0 }; SE = {}; VGO = obj("GameObject", {}, {}, 50)
V = obj("PlayerV", { get_GameObject=VGO, ["triggerSE(System.String)"]=function(n) SE[#SE+1]=n end,
  get_cachedMotion=obj("Motion", { getLayer=function(i) assert(i==0); return obj("Layer", { get_Frame=function() return LAY.f end, get_SequenceUpdateMode=function() return LAY.mode end, set_SequenceUpdateMode=function(x) LAY.mode=x end }) end }), isGround=function() return GROUND end, get_isRide=function() return RIDE end, get_dtRecoveryPress=PRESS,
  ["setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"]=function(a,l,f,i,m,c,x,y) CALLS[#CALLS+1]="open "..a.."/"..l; ARM="DTRecovery.Start" end,
  ["setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"]=function(n,l) CALLS[#CALLS+1]="to "..n.."/"..l; ARM=n end },
  { [b"cachedMotionFSM2"]=obj("Fsm", { getCurrentNodeName=function(l) return l==0 and LEG or ARM end }), [b"saveData"]=DATA }, 5)
function getV() return V end; log = { info=function(x) LOG[#LOG+1]=x end }; re = { on_application_entry=function(n,f) FRAME=f end }
local store = {}; thread = { get_hook_storage=function() return store end }
sdk = { to_managed_object=function(x) return x end, to_ptr=function(x) return x end, create_managed_string=function(x) return x end, PreHookResult={ SKIP_ORIGINAL="skip" }, find_type_definition=function(t) return { get_method=function(s,n) return t.."."..n end } end, hook=function(m,a,z) HOOKS[m]={a,z} end }
function check(tag, who) local h=HOOKS["app.fsm2.character.CharacterTagCheckCondition.evaluate"]; h[1]({ 0, obj("Condition", {}, { Tag=tag, Layer=0, [b"cachedCharacter"]=who or V }) }); return h[2](1) end
function event(name, layer) local e, h = obj("Event", {}, { ActionName=name, Layer=layer }), HOOKS["app.fsm2.player.SetActionEvent.execute"]; h[1]({ 0, e }); local during = e.f.Layer; h[2](0); return during.."/"..e.f.Layer end
function voice(go) return HOOKS["app.WwiseFacialController.trigger(System.UInt32)"][1]({ 0, obj("Facial", { get_GameObject=obj("GameObject", {}, {}, go) }) }) end
function run(set) CALLS={}; LEG, ARM, GROUND, RIDE, FULLP, reading, DATA.f.DTRecovery = "BaseMove.Jump.JumpUp.JumpUp", "None", false, false, true, nil, true; set(); FRAME(); return table.concat(CALLS, ", ") end
reading = nil
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
ev = L.eval; L.execute('(function() ' + src + '\nend)()'); run = lambda s='': ev('run')(ev('function() ' + s + ' end'))
expect('opened in a jump', [run(), ev('PRESS.f[b"timer"]')], ['open 18/2', 0]); expect('in a fall', run('LEG="BaseMove.Fall"'), 'open 18/2')
expect('not there', [run(s) for s in ('FULLP=false', 'GROUND=true', 'RIDE=true', 'LEG="BaseMove.Jump.DoubleJumpUp._Fall"', 'LEG="Attack.Air"', 'ARM="ComeBackU"', 'DATA.f.DTRecovery=false')], [''] * 7)
expect('open: a jump, an enemy step, a landing leave it', [run('reading={}; ARM="DTRecovery.Loop"; LEG="%s"' % l) for l in ('BaseMove.Jump.JumpFront.JumpFront', 'BaseMove.Jump.JumpUp.EnemyStepUp', 'BaseMove.GroundCheckBranch')], [''] * 3)
expect('the double jump and the glide close it', [run('reading={}; ARM="DTRecovery.Loop"; LEG="%s"' % l) for l in ('BaseMove.Jump.DoubleJumpUp.DoubleJumpUpSuccess', 'Glide.Start')], ['to None/2'] * 2)
expect('on the ground nothing', run('reading={}; ARM="DTRecovery.Loop"; LEG="Glide.Start"; GROUND=true'), '')
L.execute('LEG="BaseMove.Jump.JumpUp.JumpUp"; reading=nil'); expect('the check, no book: the game', ev('check(928932554)'), 1); L.execute('reading={}'); expect('with it: no jump', ev('check(928932554)'), 0)
expect('another tag, another character: the game', [ev('check(5)'), ev('check(928932554, obj("Dante", {}, {}, 6))')], [1, 1]); L.execute('LEG="BaseMove.Jump.DoubleJumpUp._Fall"'); expect('the double jump is one', ev('check(928932554)'), 1)
expect('landing at a run', [ev('event("JumpLandingUpper", 2)'), ev('event("JumpLandingUpper", 1)'), ev('event("Other", 2)')], ['1/2', '1/1', '2/2']); L.execute('reading=nil'); expect('no book: as ever', ev('event("JumpLandingUpper", 2)'), '2/2')
L.execute('reading={}; LEG="Avoid.ShadowAvoidLeft"'); expect("Shadow's dodge leaves it, his voice waits, others' don't", [ev('check(3903811957)'), ev('voice(50)'), ev('voice(51)')], [0, 'skip', None]); L.execute('LEG="Avoid.GriffonAvoidBack"'); expect("Griffon's closes it", [ev('check(3903811957)'), ev('voice(50)')], [1, None])
expect("in the air, too", run('reading={}; ARM="DTRecovery.Loop"; LEG="Avoid.ShadowAvoidRight"'), '')
L.execute('SE={}; reading={}; ARM="DTRecovery.Loop"; LEG="BaseMove.Jump.JumpUp.EnemyStepUp"; GROUND=false; LAY.f=0.0; FRAME()'); expect('enemy step: no events, its sound', [ev('LAY.mode'), ev('#SE')], [3, 1]); L.execute('LAY.f=1.0; FRAME()'); expect('until past frame 1', ev('LAY.mode'), 3)
L.execute('LAY.f=2.0; FRAME()'); expect('then as ever', [ev('LAY.mode'), ev('#SE')], [0, 1]); L.execute('LAY.f=0.0; FRAME(); reading=nil; FRAME()'); expect('no book any more', ev('LAY.mode'), 0); L.execute('SE={}; FRAME()'); expect('no book: as ever', [ev('LAY.mode'), ev('#SE')], [0, 0])
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
