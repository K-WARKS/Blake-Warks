"""Stand-in for src/menu.lua: what is owned and switched on, the shop, the list of skills, names, clips.   usage: python3 tools/test_menu.py src/menu.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, S, SAVED, shared, CLOCK = {}, {}, {}, nil, {}, 0
local PANEL = { ["via.gui.Control"]={ ["via.gui.Panel"]=1 }, ["via.gui.TransformObject"]={["via.gui.Panel"]=1,["via.gui.SelectItem"]=1} }
function obj(kind, f, m) f, m = f or {}, m or {}; local o; o = { kind=kind, f=f, m=m, mem={}, add_ref=function(s) return s end,
  get_type_definition=function() return { is_a=function(_, x) return x==kind or (PANEL[x] or {})[kind]==1 end } end,
  get_field=function(s,k) local x=s.f[k]; assert(x~=nil or k=="MovieHolderList", kind.." has no field "..k); return x end, set_field=function(s,k,x) s.f[k]=x end,
  read_dword=function(s,a) return s.mem[a] or 0 end, write_dword=function(s,a,x) assert(a%4==0 and x>=0); s.mem[a]=x; if s.wrote then s.wrote(a,x) end end,
  call=function(s,k,...) k=k:gsub("%(.*",""); local x=s.m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
function guid(x) return obj("System.Guid", {}, { ToString=x }) end
function list(t) return obj("List", {t=t}, { get_Count=function() return #t end, get_Item=function(i) assert(i>=0 and i<#t); return t[i+1] end, Add=function(x) t[#t+1]=x end, Insert=function(i,x) table.insert(t,i+1,x) end, RemoveAt=function(i) table.remove(t,i+1) end, Clear=function() for i=#t,1,-1 do t[i]=nil end end, set_Item=function(i,x) t[i+1]=x end }) end
G = {}                                                   -- what stands at 0x10: which original a copy comes from
local function entry(kind, f, n) local o=obj(kind, f); o.mem[0x10]=n; G[n]=o; return o end
sdk = { PreHookResult={SKIP_ORIGINAL="skip"}, to_ptr=function(x) return x end, to_int64=function(x) return x end, to_managed_object=function(x) return x end, create_managed_string=function(x) return x end,
  create_instance=function(kind) if kind=="app.SkillPriceCategory" then local o=obj(kind, {Category=-1}, { [".ctor"]=function() end }); o.f.PriceList=list({}); o.wrote=function(a,x) if a==0x30 then o.f.Category=x end end; return o end
    if kind=="via.Prefab" then local p; return obj(kind, {}, { [".ctor"]=function() end, set_Path=function(x) p=x end, get_Path=function() return p end }) end
    assert(kind=="app.SkillPriceParameter" or kind=="app.SkillInfo", kind); local o=obj(kind); o.wrote=function(a,x) if a==0x10 then for k,y in pairs(G[x].f) do o.f[k]=y end end end; return o end,
  get_managed_singleton=function() return MOVIES end, hook=function(m,a,b) HOOK[m]={a,b} end,
  find_type_definition=function(t) return { t=t, get_method=function(_,m) if t=="via.gui.message" then return { call=function(_,_,g) return "text "..g.id.." <ICON ACT_BtnL><ICON ACT_BtnU>" end } end return t..":"..m end } end }
ValueType = { new=function() local g; g=obj("System.Guid", {}, { [".ctor"]=function(x) g.id=x end }); return g end }; os.clock=function() return CLOCK end
thread = { get_hook_storage=function() return S end }; log = { info=function(x) LOG[#LOG+1]=x end }; json = { load_file=function() return nil end, dump_file=function(f,x) SAVED=f end }
function hook(name, ...) S={}; local a={...}; a[0]=nil; local r=HOOK[name][1]({0,...}); return r, function(x) return HOOK[name][2](x) end end
function has(a, id) local r,f=hook("app.UserCapabilityManager:isCheckSkillMemory", a, id); return r=="skip" and f("game") or f("game") end
function set(how, a, id) return (hook("app.UserCapabilityManager:"..how, a, id)) end
-- Vergil's shop and list
NAMES = { [27]="a87d13e7-422d-4d6c-8cc7-5247844779a0", [37]="afb86ae9-cb50-48e8-94fa-d91ee15e563e", [38]="f072e01c-6cb0-43ff-b172-38d2db4e467a", [39]="094b8fb5-fec3-4d84-bcbc-0ce69da87479", [40]="de4dcc77-73a7-4974-82ae-b4781b8811e2", [30]="31799167-b850-481d-9968-5943372e564b", [31]="72f11b32-1fc7-4027-9877-d5fc4ca7ee47", [28]="2b7ebac6-f546-4232-b3a1-1343421cf83a", [32]="2b95f114-1c60-49e2-a28e-83ba8c43d312", [33]="9432e24e-d1bd-40dc-979f-567fd63c9cfe",
  [50]="f303603b-2f5e-45da-84dd-45732c84a964", [51]="73f3dbf2-24a3-4fbd-89a6-5323e07816e2", [52]="a9612678-87c7-48c8-8d5a-1006fd3449cf", [53]="fe5b396b-8415-4ffc-b00b-471495b53ae5", [21]="fc18d64f-db77-42ab-8a1e-6a9cce139500", [339]="cd565195-f05c-4471-982f-537327e5b869", [70]="494e265c-0ef8-4b28-869b-b5ab09265ee3", [71]="998821d6-0da2-4d0b-a117-6bd2dd601a05", [120]="bed6513b-54cc-4072-a72b-b6732b7d9d98", [60]="b689f80d-7414-4562-ac08-234123d41e81" }
local function goods(ids) local t={}; for _,i in ipairs(ids) do t[#t+1]=entry("app.SkillPriceParameter", {SkillID=i, Price=i*10, IsCanTry=true, NameID=guid(NAMES[i])}, 1000+i) end; return list(t) end
local function infos(ids) local t={}; for _,i in ipairs(ids) do t[#t+1]=entry("app.SkillInfo", {SkillID=i, NameID=guid(NAMES[i]), CommandID=guid("c"..i)}, 2000+i) end; return list(t) end
local function shopPage(c, g) local o=obj("app.SkillPriceCategory", {Category=c, PriceList=g}); o.mem[0x30]=c; return o end
VSHOP = list({ shopPage(0, list({})), shopPage(27, goods({})) }); local his=list({ shopPage(30, goods({27,28,30,31,32,33})), shopPage(31, goods({37,38,39,40})) }); local neros=list({ shopPage(1, goods({120})) })
SHOP = obj("app.ui2027GUI", { playerID=2, SellSkillData=list({ obj("d", {CategoryList=neros}), 0, obj("d", {CategoryList=VSHOP}), obj("d", {CategoryList=his}) }) })
local function listPage(c, l) return obj("app.SkillListCategory", {Category=c, DataList=l, TotalNum=l.m.get_Count(), PossessNum=l.m.get_Count()}) end
local JUMP, KICK = obj("app.SkillInfo", {SkillID=-1, NameID=guid("8b2056b9-4e77-4fdd-8495-0807bb69aa87"), CommandID=guid("j")}), obj("app.SkillInfo", {SkillID=-2, NameID=guid("96cb64cc-9eb1-49e0-8fa1-43b3f80c40e2"), CommandID=guid("k")})
local GAMBIT = obj("app.SkillInfo", {SkillID=343, NameID=guid("gambit"), CommandID=guid("851c5b1c-1a1a-4117-9b8e-50f100e42358")})
nerosList = list({ listPage(1, infos({60,120})) }); hisList = list({ listPage(30, infos({50,27,28,51,52,30,31,32,33,53})), listPage(31, infos({37,38,39,40})), listPage(29, infos({21})) })
NIGHT = {70,339,71}
function menu() PAGES = list({ listPage(0, list({ JUMP, KICK })), listPage(27, list({ GAMBIT })), listPage(24, infos(NIGHT)) })
  UI = obj("app.ui3110GUI", { playerID=2, categoryData=PAGES, SkillData=list({ obj("d", {CategoryList=nerosList}), 0, 0, obj("d", {CategoryList=hisList}) }) }, { registerCategoryData=function(c) assert(has(2, 30)==1); PAGES.m.Add(listPage(30, list({ 1, 2 }))) end })
  hook("app.ui3110GUI:setupSkillData", UI); HOOK["app.ui3110GUI:setupSkillData"][2](0) end
function names(c) local r={}; for _,p in ipairs(PAGES.f.t) do if p.f.Category==c then for _,s in ipairs(p.f.DataList.f.t) do r[#r+1]=s.f.SkillID end; r[#r+1]=p.f.PossessNum.."/"..p.f.TotalNum end end; return table.concat(r," ") end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
L.execute('(function() ' + src + '\nend)()'); ev = L.eval; has = ev('has')
expect('the game\'s own are asked as before', has(2, 301), 'game'); expect('not bought', (has(2, 900), has(3, 900), ev('shared.skill("rochade")')), (0, 0, False)); expect('his anyway', (has(2, 912), has(3, 912)), (1, 1))
expect('bought', (ev('set("checkSkillMemory", 2, 900)'), ev('shared.skill("rochade")'), has(2, 900)), ('skip', False, 1)); expect('and on', (ev('set("checkSkillMemory", 3, 900)'), ev('shared.skill("rochade")'), ev('SAVED')), ('skip', True, 'unlimited_blake_works_skills.json'))
expect('off', (ev('set("resetSkillMemory", 3, 900)'), ev('shared.skill("rochade")'), has(2, 900)), ('skip', False, 1)); expect('nothing of it reaches the save, nothing of the game\'s is kept', ev('set("checkSkillMemory", 2, 301)'), None); ev('set("checkSkillMemory", 3, 900)')
L.execute('for _ = 1, 2 do hook("app.ui2027GUI:updateSkillCategoryList", SHOP) end')
expect('for sale', ev('(function() local r={} for _,p in ipairs(VSHOP.f.t) do r[#r+1]=p.f.Category..":" for _,s in ipairs(p.f.PriceList.f.t) do r[#r+1]=s.f.SkillID.."="..s.f.Price end end return table.concat(r," ") end)()'), '0: 27: 900=370 901=380 902=390 903=400 30: 914=270 904=300 907=310 915=320 916=330 908=280 905=5000 906=7000'); expect('Over Drive after our Drive, at his price', ev('(function() local t=VSHOP.f.t[3].f.PriceList.f.t; return t[5].f.SkillID.." "..t[5].f.UnlockID.." "..t[5].f.Price end)()'), '916 915 330'); expect('Roulette after Aerial Combo', ev('(function() local t=VSHOP.f.t[3].f.PriceList.f.t; return t[7].f.UnlockID.." "..t[8].f.UnlockID.." "..string.format("%x %x %x %x", t[7].mem[0x30], t[7].mem[0x34], t[7].mem[0x38], t[7].mem[0x3c]) end)()'), '-1 905 b689f80d 45627414 412308ac 811ed423'); expect("Vergil's stay his", ev('G[1037].f.SkillID'), 37)
L.execute('hook("app.ui2027GUI:checkSkillAchievement", SHOP); T = has(2, 901); HOOK["app.ui2027GUI:checkSkillAchievement"][2](0)'); expect('the trophy for owning all does not ask for ours', (ev('T'), has(2, 901)), (1, 0))
L.execute('menu()'); expect('Rook Lift behind Nightmare Combo B, his from the start', ev('names(24)'), '70 339 917 71 4/4'); L.execute('NIGHT={70,71}; menu()'); expect('   without it at the end', ev('names(24)'), '70 71 917 3/3'); expect('the list', (ev('names(0)'), ev('names(27)'), ev('names(30)')), ('-1 343 -2 3/3', '900 1/4', '910 911 912 913 4/12')); expect('no pretending afterwards', has(2, 30), 'game')
L.execute('''local function text(id, nxt) local o; o=obj("via.gui.Text", {}, { get_MessageId=function() return guid(id) end, get_Next=function() return nxt end, set_Message=function(x) o.said=x end }); return o end
B = text("851c5b1c-1a1a-4117-9b8e-50f100e42358"); A = text("afb86ae9-cb50-48e8-94fa-d91ee15e563e", B); C = text("something else", A); ITEM = obj("via.gui.SelectItem", {}, { get_Child=function() return C end })
hook("app.ui2027GUI:setupSkillInfo", SHOP, ITEM); HOOK["app.ui2027GUI:setupSkillInfo"][2](0); D, SHOP.f.playerID = A.said, 3; A.said=nil; hook("app.ui2027GUI:setupSkillInfo", SHOP, ITEM); HOOK["app.ui2027GUI:setupSkillInfo"][2](0)''')
expect('names', (ev('D'), ev('A.said'), ev('C.said'), ev('B.said')), ('CANES ROCHADE', None, None, 'text 45911be5-6efb-4bcb-84b2-3f5ace0832e5 <ICON ACT_BtnD><ICON ACT_BtnU>'))
L.execute('''PL = {}; for i = 1, 32 do PL[i] = obj("via.Prefab", {}, { get_Path="page"..i }) end; M = obj("app.SkillMovieManager", { MovieResoucePrefabList=list(PL) }); for _ = 1, 2 do hook("app.SkillMovieManager:requestReadyPrefab", M) end''')
expect('Nightmare\'s page, too', [ev('PL[%d]:call("get_Path")' % i) for i in (26, 27)], ['Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_Nightmare.pfb', 'page27']); expect('pages with more clips', [ev('PL[%d]:call("get_Path")' % i) for i in (22, 23, 24, 25)], ['page22', 'Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_Abilities.pfb', 'Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_Cane.pfb', 'page25'])
L.execute('''local screen; screen=obj("via.gui.Texture", {}, { get_Name="t_movie", get_Next=function() end, set_Visible=function(x) SEEN=x end, setTexture=function(x) TEX=x end, set_U0=function() end, set_V0=function() end, set_U1=function(x) assert(x==320) end, set_V1=function(x) assert(x==170) end }); local c; c=obj("via.gui.Panel", {}, { get_Name="c_movie", get_Child=screen, get_Next=function() end }); local panel=obj("via.gui.Panel", {}, { get_Name="p", get_Child=c, get_Next=function() end })
ASKED, PLAYING, BACK = {}, false, 0; MOVIES = obj("app.SkillMovieManager", { MovieHolderList=1, MoviePlayer=obj("via.movie.Movie", {}, { get_MovieTextureResource="film" }) }, { requestMoviePlay=function(g) ASKED[#ASKED+1]=g end, isMoviePlay=function() return PLAYING end })
R = obj("app.ui3110GUI", { playerID=2, listData=list({ obj("i",{NameID="one"}), obj("i",{NameID="two"}) }), listIndex=0, categoryIndex=1, skillList=obj("l",{},{ get_SelectedItem=obj("via.gui.SelectItem",{},{ get_Child=panel }) }) }, { setupSkillThumbnail_Texture=function() BACK=BACK+1; ON=nil end, setPlayState=function(c, state, n) assert(c:call("get_Name")=="c_movie" and n==0); ON=state end })
function frame(t) CLOCK=CLOCK+t; hook("app.ui3110GUI:doUpdate", R); HOOK["app.ui3110GUI:doUpdate"][2](0) end; frame(0); frame(0.2)''')
expect('a moment first', ev('#ASKED'), 0); L.execute('frame(0.4); frame(0.1)'); expect('then its clip', (ev('#ASKED'), ev('ASKED[1]'), ev('ON')), (1, 'one', None)); L.execute('PLAYING=true; frame(0.1)'); expect('on the screen', (ev('ON'), ev('SEEN'), ev('TEX')), ('MOVIE', True, 'film')); PICS = lambda: hookpics(); hookpics = L.eval('function() return (hook("app.ui3110GUI:setupSkillThumbnail_Texture", R)) end'); expect('the game may not put the picture back', PICS(), 'skip')
L.execute('PLAYING=false; R.f.listIndex=1'); expect('on the next row it does', PICS(), None); L.execute('ON=nil; frame(0.1); frame(0.6); frame(0.1)'); expect('the next: pictures back, its own clip', (ev('ASKED[2]'), ev('ON'), ev('SEEN')), ('two', None, False)); L.execute('hook("app.ui3110GUI:doOnClose", R)'); expect('closed', ev('#ASKED'), 2)
expect('errors', [x for x in ev('LOG').values()], [])
