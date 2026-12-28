"""Stand-in for src/ride_angelo.lua under src/ride.lua : V rides a Proto Angelo.   usage: python3 tools/test_angelo.py src/ride.lua src/ride_angelo.lua      (the engine's part and the demon's are those of test_ride.py and test_capture.py; ways and turns are his own, kit links.py)"""
import sys, math, os, re
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src, his = (open(p, encoding='utf8').read() for p in sys.argv[1:3]); ev = L.eval; here = os.path.dirname(os.path.abspath(__file__)); read = lambda n: open(os.path.join(here, n), encoding='utf8').read()
engine = re.search(r"L\.execute\('''(.*?)\n'''\)", read('test_ride.py'), re.S).group(1); blocks = re.findall(r"L\.execute\('''\n(.*?)\n'''\)", read('test_capture.py'), re.S); queen = next(x for x in blocks if 'TAIL=obj' in x); game = next(x for x in blocks if 'function tick(n)' in x)
L.execute(engine)
for a, b in (('app.Em0103', 'app.Em0601'), ('Swollen_Tail1', 'Chest'), ('em0103_UBW_Ride', 'em0601_UBW_Ride'), ('{ 22, 27, 62, 75, 32, 52, 59, 81, 53, 70, 89 }', '{ 11, 16, 26, 31, 37, 38, 42 }'), ('b==192 and i==2', 'b==192 and i==4'), ('get_enemyID=6', 'get_enemyID=15')): assert a in queen, a; queen = queen.replace(a, b)
L.execute(queen)
L.execute('''
LEN[192][3]=98; LEN[192][4]=98; LEN[4000]={ [1000]=305, [0]=305 }; LEN[0]={ [0]=476, [11]=97, [12]=162, [13]=109, [1200]=66 }; LEN[1]={ [0]=96, [1]=75, [2]=64, [21]=74, [203]=340 }; LEN[2]={ [700]=380, [701]=103 }
LEN[20]={ [0]=374, [5]=340, [10]=166, [15]=228, [20]=157, [30]=153, [31]=74, [32]=255, [40]=87, [41]=64, [42]=80, [44]=295, [46]=75, [80]=54, [81]=440, [82]=24, [83]=125, [90]=50, [91]=48, [92]=70, [9090]=50, [9091]=38, [5000]=60 }
WAY={ [1]={ [0]={ {0,0}, {24,.07}, {48,.68}, {72,1.51}, {96,2.57} }, [1]={ {0,0}, {75,2.84} }, [2]={ {0,0}, {16,.53}, {32,.76}, {64,.86} }, [21]={ {0,0}, {74,-2.42} }, [203]={ {0,0}, {32,-2.85}, {64,-5.11}, {96,-6.23}, {128,-6.97}, {340,-8.76} } }, [20]={
 [0]={ {0,0}, {8,-.04}, {16,0}, {24,.12}, {32,.35}, {40,.61}, {48,.94}, {56,1.4}, {64,1.56}, {80,1.46}, {128,1.37}, {160,1.53}, {200,.05}, {374,-.4} }, [5]={ {0,0}, {24,.13}, {32,.42}, {40,.89}, {48,1.17}, {56,1.4}, {64,1.77}, {72,2.19}, {80,2.52}, {88,2.69}, {128,2.52}, {192,2.61}, {340,.63} },
 [30]={ {0,0}, {88,.27}, {104,.94}, {120,2.17}, {136,3.6}, {153,5.45} }, [31]={ {0,0}, {74,8.6} }, [32]={ {0,0}, {8,.9}, {16,1.9}, {24,2.47}, {32,2.85}, {40,3.16}, {48,3.44}, {56,3.73}, {64,4.02}, {96,4.7}, {128,4.69}, {160,3.34}, {255,3.06} }, [40]={ {0,0}, {56,.47}, {64,.89}, {72,1.8}, {87,3.75} }, [41]={ {0,0}, {64,8.75} }, [42]={ {0,0}, {24,2.91}, {40,4.6}, {80,5.83} },
 [44]={ {0,0}, {32,3.46}, {64,6}, {96,7.68}, {120,8.53}, {295,8.73} }, [80]={ {0,0}, {54,-2.55} }, [90]={ {0,0}, {50,1.39} }, [91]={ {0,0}, {48,1.17} }, [92]={ {0,0}, {40,1.51}, {70,4.49} } } }
TURNS={ [9090]={ {0,0}, {16,0}, {24,-98}, {32,-161}, {40,-180}, {50,-180} }, [9091]={ {0,0}, {8,50}, {16,140}, {24,180}, {38,180} }, [44]={ {0,0}, {32,3}, {48,33}, {64,81}, {80,129}, {96,167}, {112,180}, {295,180} } }
SIZE=1; GTR=QUEEN:call("get_GameObject"):call("get_Transform"); GTR.call=(function(old) return function(s,k,...) if k=="get_LocalScale" then return P(SIZE,SIZE,SIZE) elseif k=="set_LocalScale" then SIZE=(...).x; return end; return old(s,k,...) end end)(GTR.call)
-- his chest, standing, 1.83 m up, as big as he is, and how it is turned; turned with him
TAIL=obj("Joint", { get_Position=function() local a=2*math.atan(EQ.y, EQ.w); return P(EP.x+math.sin(a)*-0.205*SIZE,EP.y+1.83*SIZE,EP.z+math.cos(a)*-0.205*SIZE) end, get_Rotation=function() local q={ x=.078,y=-.249,z=-.011,w=.965 }; return { w=EQ.w*q.w-EQ.y*q.y, x=EQ.w*q.x+EQ.y*q.z, y=EQ.w*q.y+EQ.y*q.w, z=EQ.w*q.z-EQ.y*q.x } end })
EMAN.call=function(_,k) return { call=function(_,k,i) if k=="get_Count" then return 1 end return QUEEN end } end
PUFFS={}; comp=function(x, t) return { call=function(_,k,id,at) if t:find("ObjectEffectManager") then PUFFS[#PUFFS+1]={ at.x, at.y, at.z, DRAWN } end end } end
''')
L.execute('(function() ' + his + '\nend)(); (function() ' + src + '\nend)()')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values())[-6:])
turn = ('  VM.f=VM.f+VM.s;', '  local tu = QM.b==20 and TURNS[QM.i]; if tu then local r=math.rad(along(tu, QM.f+QM.s)-along(tu, QM.f))/2; EQ={ w=EQ.w*math.cos(r)-EQ.y*math.sin(r), x=0, y=EQ.w*math.sin(r)+EQ.y*math.cos(r), z=0 } end\n  VM.f=VM.f+VM.s;')
for a, b in (('EnemyID=6', 'EnemyID=15'), ('Em0103.', 'Em0601.Normal.'), ('HER.."Ground.Start"', 'HER.."Start"'), turn): assert a in game, a; game = game.replace(a, b)
L.execute(game.replace('WAY[20][5]=', 'local _='))
L.execute('DT=5000; TC="app.fsm2.player.pl0200.VTargetConstraintAction:start"; CONST={ Const=1 }; ACT=obj("Constraint", {}, CONST, 4242); HOOK[TC][1]{ 0, ACT }; C0=CONST.Const; on(3000); HOOK[TC][1]{ 0, ACT }')
expect('a plain finish has the game\'s way, a capture turns it round: V goes by him; he gets no order of the state; a bar', (ev('C0'), ev('CONST.Const'), ev('S1'), ev('R'), ev('DT')), (1, 0, 'skip', 501, 2000))
L.execute('tick(3)'); expect('he comes out of his stun, V is gone from where he was', (ev('QM.b'), ev('QM.i'), ev('VM.b'), ev('VM.i'), ev('DRAWN'), len(ev('PUFFS'))), (2, 701, 192, 3, False, 1))
L.execute('tick(10)'); expect('and at his shoulder', (ev('DRAWN'), len(ev('PUFFS')), round(ev('VP.x'), 1) > 0, 0 < ev('VP.y') < 1.5), (True, 2, True, True)); L.execute('tick(50)'); expect('riding', (ev('shared.riding'), ev('QM.i')), (True, 701))
L.execute('tick(80)'); expect('stands, 10 % bigger, V holding on', (ev('QM.b'), ev('QM.i'), round(ev('SIZE'), 3), ev('VM.i')), (0, 0, 1.1, 4)); L.execute('DT=9000; tick(600)'); expect('and on and on', (ev('VM.i'), ev('shared.riding')), (4, True))
L.execute('J=TAIL:call("get_Position"); GX, GY, GZ = VP.x-EP.x, VP.y-EP.y, VP.z-EP.z; EQ={ w=math.cos(.6), x=0, y=math.sin(.6), z=0 }; tick(2); D=math.sqrt((VP.x-EP.x)^2+(VP.z-EP.z)^2)'); expect('he turns, V goes with him: left of him, as far out as before', (abs(math.hypot(ev('GX'), ev('GZ')) - ev('D')) < 0.01, abs(math.hypot(ev('GX'), ev('GZ')) - .45) < .5), (True, True))
RIDE = 'on(9000); tick(190); TARGET={}; '
def at(x, z): return f'P({x},0,{z})' if z is not None else 'nil'
L.execute(RIDE.format('nil') + 'push(0,0.5); tick(120)'); expect('a little: he walks', (ev('QM.b'), ev('QM.i')), (1, 1)); L.execute('push(0,1); tick(100); A=EP.z; tick(60)'); expect('all the way: the dash', (ev('QM.b'), ev('QM.i'), 6 < ev('EP.z') - ev('A') < 8), (20, 31, True)); L.execute('PADF[K]=0x1000; tick(1); PADF[K]=0; tick(1)'); expect('V Attack out of it: the slam, from where the sword is up', (ev('QM.i'), 24 <= ev('QM.f') < 28), (32, True))
L.execute(RIDE.format('nil') + 'push(0,1); tick(160); push(0,0); tick(4)'); expect('let go: he stops', (ev('QM.b'), ev('QM.i')), (1, 2)); L.execute('tick(80)'); expect('and stands', (ev('QM.b'), ev('QM.i')), (0, 0))
L.execute(RIDE.format('nil') + 'Z=EP.z; push(0,-1); tick(300)'); expect('back: he goes back, looking on', (ev('QM.b'), ev('QM.i'), ev('EP.z') < ev('Z') - 6, abs(ev('deg()')) < 3), (1, 21, True, True)); L.execute('push(0,0); tick(20)'); expect('let go: stands', (ev('QM.b'), ev('QM.i')), (0, 0))
SEQ = 'SEQ={}; HITS={}; SHOTS={}; W=-1; for i=1,%d do %s; tick(); if (QM.b==20 or QM.b==0 or QM.b==1) and QM.b*100000+QM.i~=W then SEQ[#SEQ+1]=QM.b==20 and QM.i or -QM.i end; W=QM.b*100000+QM.i end; PADF[K]=0; push(0,0)'
seq = lambda: [x for x in ev('SEQ').values()]; shots = lambda: sorted({(x[1], x[3]) for x in ev('SHOTS').values()})
L.execute(RIDE.format('nil') + SEQ % (330, 'PADF[K]=i%16==1 and 0x1000 or 0')); expect('pressed on: his four, and anew', seq()[:5], [0, 20, 10, 15, 0]); expect('each with its own hit', shots(), [(16, 0), (26, 10), (31, 15), (37, 20)])
expect('which only staggers but for the last', (ev('OURSETS[16].DamageTypeBlown'), ev('OURSETS[37].DamageTypeBlown'), ev('OURSETS[31].DamageTypeBlown'), ev('OURSETS[16].DamageValue')), (-1, -1, 6, 300.0))
for z in (2, 3, 4.5):
    L.execute(RIDE.format(at(0, z)) + 'PADF[K]=0x1000; tick(1); PADF[K]=0; for i=1,90 do tick(); if QM.i==0 and QM.f>=64 and QM.b==20 then break end end'); expect(f'the slash, he is {z} m off: as far as it takes', (ev('QM.i'), abs(z - 1.7 - ev('EP.z')) < 0.35), (0, True))
for z in (3, 4, 5, 6):
    L.execute(RIDE.format(at(0, z)) + 'push(0,1); PADF[K]=0x1000; tick(1); PADF[K]=0; push(0,0); for i=1,90 do tick(); if QM.i==32 and QM.f>=52 then break end end'); expect(f'forward, {z} m: the slam at once, on him', (ev('QM.i'), abs(z - 2.0 - ev('EP.z')) < 0.45), (32, True))
for x, z in ((0, 9), (5, 9), (0, 15), (-6, 14)):
    L.execute(RIDE.format(at(x, z)) + 'push(0,1); tick(1); PADF[K]=0x1000; tick(1); PADF[K]=0; push(0,0); ' + SEQ % (300, 'if QM.i==32 and QM.f>=52 then break end') + '; A=2*math.atan(EQ.y, EQ.w); CX, CZ = EP.x+math.sin(A)*2, EP.z+math.cos(A)*2'); expect(f'{x}, {z}: the dash, and then the slam on him', (seq()[-1], 30 in seq(), math.hypot(ev('CX') - x, ev('CZ') - z) < 0.8), (32, True, True))
L.execute(RIDE.format('nil') + 'push(0,1); tick(1); PADF[K]=0x1000; tick(1); PADF[K]=0; push(0,0); ' + SEQ % (260, 'local _')); expect('nobody there: a short dash, the slam, and he stands', (seq()[-3:], ev('SHOTS[1][1]')), ([31, 32, 0], 42))
L.execute(RIDE.format(at(0, 4)) + 'push(0,-1); PADF[K]=0x1000; tick(1); PADF[K]=0; push(0,0); SHOTS={}; for i=1,90 do tick(); if QM.i==5 and QM.f>=82 then break end end'); expect('back: the launcher, on him', (ev('QM.i'), abs(4 - 2.0 - ev('EP.z')) < 0.45, ev('OURSETS[37].DamageTypeBlown'), abs(ev('deg()')) < 3), (5, True, 5, True))
for s, t, want in ((1, 'P(4,0,0)', 90), (-1, 'P(-4,0,0)', -90), (1, 'P(3,0,3)', 45), (1, 'nil', 90), (-1, 'nil', -90)):
    L.execute(RIDE.format(t) + f'push({s},0); PADF[K]=0x1000; tick(1); PADF[K]=0; push(0,0); ' + SEQ % (130, 'if QM.i==0 and QM.b==20 and QM.f>=64 then break end'))
    expect(f'to a side ({s}, {t}): he turns round into the slash, and looks at him', (seq()[-1], seq()[-2] in (9090, 9091), abs(abs((ev('deg()') + 180) % 360 - 180) - abs(want)) < 12), (0, True, True))
# the charge
CH = 'D0=DT; push(0,-1); tick(8); push(0,1); tick(4); PADF[K]=0x1000; tick(2); '
L.execute(RIDE.format('nil') + CH + SEQ % (200, 'if i==60 then PADF[K]=0 end; push(0,0)')); expect('back to front: the charge for a bar, let go early: one stretch, the sweep', (seq()[:4], ev('D0') - ev('DT') >= 1000), ([40, 41, 42, 10], True))
L.execute(RIDE.format('nil') + CH + 'N41=0; ' + SEQ % (420, 'push(0,0); if QM.i==41 then N41=N41+1 end; if QM.i==42 then PADF[K]=0 end')); expect('held: four laps at most', (seq()[:4], 230 < ev('N41') < 260), ([40, 41, 42, 10], True)); expect('and its hits come all the way', len([1 for x in ev('SHOTS').values() if x[1] == 11]) > 200, True)
L.execute(RIDE.format('nil') + CH + SEQ % (330, 'push(0, i>95 and i<140 and -1 or 0); if i==120 then Y1=deg() end; if i>300 then PADF[K]=0 end')); expect('the stick back: he skids round, once, and on', (seq()[:4], abs(abs(ev('deg()')) - 180) < 15), ([40, 41, 44, 41], True))
L.execute('on(1200); tick(190); ' + CH + 'tick(3)'); expect('under a bar: refused', (ev('QM.i') == 40), False)
L.execute(RIDE.format('nil') + 'PADF[K]=0x1000; tick(1); PADF[K]=0; tick(50); ' + CH + SEQ % (120, 'local _')); expect('out of the slash: by its own way into it', [x for x in seq() if x in (40, 41, 92)][:2], [92, 41])
# the guard
G = 'PADF[K]=0x1000; tick(100); '
HARM = 'function harm(who, by) STORE={}; DI=obj("Info", { get_AttackHitController=by }, { Damage=50.0, DamageReaction=9.0, DamageReactionSubBelowThreshold=9.0 }); return HOOK["app.HitController:damageProc"][1]{ 0, who, DI } end; OTHER=obj("HC",{},{},99)'
L.execute(HARM); L.execute(RIDE.format('nil') + G); expect('held: the guard', ev('QM.i'), 81); L.execute('tick(600)'); expect('for as long as it is held', ev('QM.i'), 81); L.execute('PADF[K]=0; tick(3)'); expect('let go: the sword comes down', ev('QM.i'), 83)
L.execute(RIDE.format('nil') + G); expect('a hit on V in it: none', (ev('harm(VHC, OTHER)'), ev('DI:get_field("Damage")')), ('skip', 50.0)); L.execute(SEQ % (110, 'local _')); expect('and he answers: the flick, the slash', seq()[:3], [82, 90, 0]); expect('which hits', (16, 0) in shots(), True)
L.execute(RIDE.format('nil') + G + 'push(0,-1); harm(QHC, OTHER); ' + SEQ % (110, 'push(0,-1)')); expect('with the stick back: the spin, and up with him', (seq()[:3], ev('OURSETS[37].DamageTypeBlown')), ([82, 91, 20], 5))
L.execute(RIDE.format('nil') + G + 'harm(QHC, QHC); harm(QHC, VHC); tick(3)'); expect('his own hit, or V\'s: no answer', ev('QM.i'), 81)
L.execute('Z=EP.z; push(0,-1); tick(100); push(0,0)'); expect('the stick back in it: he slides back', (ev('QM.i'), ev('QM.b'), ev('EP.z') < ev('Z') - 5), (203, 1, True)); L.execute('tick(60)'); expect('and has it up again', ev('QM.i'), 81); L.execute('PADF[K]=0')
L.execute(RIDE.format('nil') + 'harm(VHC, OTHER); tick(5)'); expect('without the guard V is hurt, and nobody answers', (ev('DI:get_field("Damage")'), ev('QM.i')), (50.0, 0))
L.execute(RIDE.format('nil') + 'PADF[K]=8; tick(1); PADF[K]=0; ' + SEQ % (380, 'local _')); expect('the taunt: his command', seq(), [-11, -12, -13, 0] if -11 in seq() else None)
# an edge
L.execute('OLD=CAST.call; EDGE=nil; CAST.call=function(s,k,a,c,...) if EDGE and math.max(a.z,c.z)>EDGE then return false end return OLD(s,k,a,c,...) end')
for n, press in (('the dash and the slam', 'push(0,1); tick(1); PADF[K]=0x1000; tick(1); push(0,0); PADF[K]=0; '), ('the charge', CH + 'push(0,0); '), ('the slash', 'PADF[K]=0x1000; tick(1); PADF[K]=0; ')):
    e = 1.6 if n == 'the slash' else 6; L.execute(RIDE.format('nil') + f'EDGE={e}; ' + press + 'TOP=0; for i=1,300 do tick(); TOP=math.max(TOP, EP.z) end; PADF[K]=0; EDGE=nil'); expect(f'{n}, an edge before him: he does not go over it', (e - 3 < ev('TOP') <= e, ev('shared.riding')), (True, True))
# the end
L.execute(RIDE.format('nil') + 'PUFFS={}; PADF[K]=4; tick(1); PADF[K]=0; tick(10); A=VM.i; tick(24); B, C, D, S = VM.i, QM.i, DRAWN, SIZE; F1, F2 = VM.f, QM.f; tick(12); E1, N = DRAWN, #PUFFS; tick(4)')
expect('off: he leaps back, is gone, and is there again in his own execution, both at the same frame, the demon as big as he was', (ev('A'), ev('B'), ev('C'), ev('D'), abs(ev('S') - 1) < 1e-6, abs(ev('F1') - ev('F2')) < 1.6, ev('E1'), ev('N'), ev('shared.riding'), ev('NODE')), (1200, 1000, 0, False, True, True, True, 2, False, 'Checkmate.FinishDedicated.Em0601.Normal.Start'))
L.execute('NODE="BaseMove.Wait"; tick(90); on(3000); tick(5); NODE="Damage.x"; tick(3)'); expect('thrown out while he is gone: seen again', (ev('DRAWN'), ev('shared.riding')), (True, False)); L.execute('NODE="BaseMove.Wait"; tick(90)')
L.execute('on(3000); tick(190); NODE="Damage.x"; tick(60)'); expect('thrown off: the demon has his own size again', (abs(ev('SIZE') - 1) < 1e-6, ev('shared.riding')), (True, False))
L.execute('NODE="BaseMove.Wait"; tick(90); HOOK[TC][1]{ 0, ACT }'); expect('and the next plain finish is the game\'s', ev('CONST.Const'), 1)
bad = [x for x in ev('LOG').values() if ' error' in x]; expect('no errors', bad, [])
print('all right')
