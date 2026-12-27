local Original = require("s_CSM_UIC_RoleWeapon")
local Skills = require("SkillCooldowns_Main")
local State = require("SkillCooldowns_State")
local Art = require("SkillCooldowns_Art")
local Strip = require("SkillCooldowns_Strip")
assert(rawget(Original,"SkillCooldownsInstalled"))
Skills.Install(Original)

-- a fake renderer: counts targets and refuses unbalanced or misplaced drawing
UE.UImage = "UImage"
UE.NewObject = function(c, owner) assert(c and owner) creations=(creations or 0)+1 return widget(c) end
UE.ETextureRenderTargetFormat = { RTF_RGBA8_SRGB = 1 }
UE.EBlendMode = { BLEND_Opaque = 0, BLEND_Translucent = 2, BLEND_AlphaComposite = 5, BLEND_AlphaHoldout = 6 }
UE.ESPTinsleyAmmoType = { None = 0, SingleShot = 1, TripleShot = 2, ChargedShot = 3 }
UE.FDrawToRenderTargetContext = function() return {} end
UE.FCanvasUVTri = function() return {} end
UE.TArray = function() return { list={}, Add=function(self,v) self.list[#self.list+1]=v end, Num=function(self) return #self.list end } end
local live, open, stamps, bends, missing = 0, nil, 0, 0, nil
local loads = {}
UE.UObject = { Load = function(path)
  local file, object = path:match("/([%w_]+)%.([%w_]+)$")
  assert(file == object and (path:find("^/Game/UI/Common/Atlas/Sprites/CommonSubModule/Character_skills/CharacterUI_Assets/CharacterSkills_%a+/T_")
      or path:find("^/Game/UI/VX/VX_Demo/VX_CharacterSkill/Texture/%a+/T_UIFX_")), path)
  loads[path] = true
  if missing and path:find(missing, 1, true) then return nil end
  return { Blueprint_GetSizeX=function() return 700 end, Blueprint_GetSizeY=function() return 200 end, path=path }
end }
UE.UKismetRenderingLibrary = {
  CreateRenderTarget2D = function(owner,w,h) assert(owner and w>=1 and h>=1 and w==math.floor(w) and h==math.floor(h)) live=live+1
    return {w=w,h=h,alive=true} end,
  ClearRenderTarget2D = function(_,rt) assert(rt.alive) end,
  ReleaseRenderTarget2D = function(rt) assert(rt.alive and open==nil) rt.alive=false live=live-1 end,
  BeginDrawCanvasToRenderTarget = function(_,rt) assert(open==nil and rt.alive) open=rt
    return {K2_DrawTexture=function(_,t,p,s,uv,uvs,c,mode) assert(t and t~=rt and p and s.X>0 and s.Y>0 and uv and uvs and c and mode)
      assert(t.alive ~= false) stamps=stamps+1 end,
    K2_DrawTriangle=function(_,t,net) assert(t.alive and t~=rt and net:Num()>=40 and net:Num()%2==0)
      for _,q in ipairs(net.list) do for v=0,2 do
        local at,uv,c=q["V"..v.."_Pos"],q["V"..v.."_UV"],q["V"..v.."_Color"]
        assert(at.X==at.X and at.Y==at.Y and uv.X>=0 and uv.X<=1 and (uv.Y==0 or uv.Y==1) and c.A==1)
      end end
      stamps=stamps+1 bends=bends+1 end} end,
  EndDrawCanvasToRenderTarget = function() assert(open) open=nil end,
}
local probe = getmetatable(widget("probe"))
function probe:SetBrushResourceObject(o) assert(o) self.resource=o end
function probe:SetRenderTransformPivot(v) self.pivot=v end

heads = {portrait(1,11),portrait(2,22),portrait(3,33),portrait(4,44)}
local panel = { HeadControllerList=heads }
local vm = {GetWidgetLuaObject=function(_,n) assert(n=="UMG_MainHeadList") return panel end}
local modules = { [11]="Gratia", [22]="Bentham", [33]="SuSan" }
local front = {}
local control = { CurSkillSystem=front, GetSkillSystemByCharID=function(_,cid)
  return cid==11 and front or {},modules[cid] end }
local byID = {[11]={[999]=45,[100]=30},[22]={[10084001]=12.5,[10082001]=2},[33]={[10133002]=40,[10133001]=100}}
local info = {
  GetWeaponDepotAllBulletEnergy_CPP=function(_,depot,weapon)
    assert((depot==999 or depot==100) and weapon==0)
    return true,byID[11][depot],100
  end,
  GetWeaponDepotAllEnergyByInstID_CPP=function(_,id,weapon,depot)
    assert(weapon==0 or weapon==4)
    local v=byID[id] and byID[id][depot]
    return v~=nil,v,100
  end,
  GetUltimateAmmoDepotByCharacterID_CPP=function(_,id)
    return true,100,ult[id][1]
  end,
  IsElementEnoughChangeCharacterSkill_CPP=function() return true,{true,false,false} end
}
local tickCount=0
local system = setmetatable({
    curRoleID=11,
    currentUltimateAmmo={},
    CharacterOperatorSystem={GetCurRoleIndex=function() return 1 end,onCurrentCharacterChangedEvent={UnRegister=function() end}},
    PlayerDetailDataModule={GetCurrentTeamList=function() return {11,22,33} end},
    TeamData={GetCurrentCharacterSlotToIndex=function(_,i) return i end},
    OnWeaponUltimateCD={ExecuteIfBind=function() tickCount=tickCount+1 end},
    OnWeaponAdmisChange={Broadcast=function() end},
    CharacterInfo=info,
    ParentSubModule={GetViewModel=function() return vm end},
    GetOtherSubModule=function(_,name)
      assert(name=="SkillUI")
      return {GetSubModuleSystem=function(_,n) assert(n=="SkillUIControl") return control end}
    end
},{__index=Original})
_SP.ModuleManager.CurrentModule.GetModuleType=function() return 1 end
local function run(n)
  for i=1,n or 1 do system:OnCoreTick(0.1) end
end
local function view(i) return Skills.Views[heads[i]] end
keys, toasts = {}, {}
run()
assert(tickCount==3,'original events must still run')
run(20)
assert(#saved==0,table.concat(saved))
local function shown(w) return w.vis==3 end
-- the filling is cut by a half plane that turns about the centre of the portrait
local function at(g,p,sweep)
    local v,f=g.view,sweep or g.view.fill
    if p<=0 then return f.window.vis==1 end
    local want=(p>=1 and 215 or Strip.cut(v.bar,p))-180
    return shown(f.window) and math.abs(f.window.angle-want)<0.001 and f.image.angle==-f.window.angle
end
local function bar(i,p,ready)
    for _,g in ipairs(view(i).layers) do
        if not at(g,p) or shown(g.view.lit)~=ready or not shown(g.view.panel) then return false end
    end
    return true
end
local function pips(i)
    local t={}
    for _,l in ipairs(view(i).layers[1].view.lamps) do
        if l.vessel then t[l.index]=l.vessel.window.vis==3 and "g" or "-"
        else t[l.index]=l.next and shown(l.next) and "n" or shown(l.on) and "1" or "0" end
    end
    return table.concat(t)
end
local gauge = view(2).layers[1]
assert(bar(1,0.45,false) and pips(1)=="","Gratia has a bar and nothing else")
assert(bar(2,0.125,false) and pips(2)=="110000",pips(2))
assert(bar(3,0.40,true) and pips(3)=="110",pips(3))
assert(not view(4) and gauge.root.angle==9 and gauge.timer.Font.FontObject=='TextBlock_CD')
for i=1,3 do for k,g in ipairs(view(i).layers) do
  -- the half plane and its picture turn about the same point: the portrait's centre
  local v,f=g.view,g.view.fill
  local w,im=f.window.Slot,f.image.Slot
  assert(f.window.clip==3 and f.window.pivot.X==0 and w.p.X==g.cx and math.abs(w.p.Y+w.s.Y/2-g.cy)<0.001)
  assert(math.abs(w.p.X+im.p.X+f.image.pivot.X*im.s.X-g.cx)<0.001 and math.abs(w.p.Y+im.p.Y+f.image.pivot.Y*im.s.Y-g.cy)<0.001)
  assert(math.abs(v.k-(k==1 and 1 or 64/55.5))<0.001)
end end
print("ok   reserve and field readings, lamps and the turning cut")
-- every kept picture is alive, everything else was given back
local function pictures(node,into)
  if node.resource then assert(node.resource.alive) into[node.resource]=true end
  for _,kid in ipairs(node.kids) do pictures(kid,into) end
  return into
end
local kept={}
for i=1,3 do assert(view(i).look.job==nil) for _,g in ipairs(view(i).layers) do pictures(g.root,kept) end end
local n=0 for _ in pairs(kept) do n=n+1 end
assert(n==live and bends>0,'intermediate targets must be released '..n..' '..live)
local created, painted = creations, stamps
for i=1,7 do byID[22][10084001]=12.5+i; run() end
assert(view(2).eta==4 and shown(gauge.timer) and gauge.timer.text=="~4s",tostring(view(2).eta))
assert(at(gauge,0.195),'the bar stays visible beside the time')
run()
assert(view(2).eta==nil and gauge.timer.vis==1 and at(gauge,0.195),'stalled energy must remove estimate')
byID[22][10084001]=50
run()
assert(bar(2,0.5,true))
byID[22][10084001]=100
run()
assert(bar(2,1,true))
byID[22][10084001]=0
run()
assert(bar(2,0,false))
byID[22][10082001]=6 run() assert(pips(2)=="111111")
byID[22][10082001]=0 run() assert(pips(2)=="000000")
assert(creations==created and stamps==painted,"updates must not create or paint anything")
print("ok   estimate, stall, half, full, spend and reuse")
keys={Insert=true}
run()
assert(Skills.enabled)
keys={} run()
keys={Insert=true,LeftControl=true}
run(7)
assert(not Skills.enabled and #toasts==1 and view(2).layers[1].root.vis==1 and view(2).layers[2].root.vis==1)
keys={} run()
keys={Insert=true,RightControl=true}
run(2)
keys={}
assert(Skills.enabled and #toasts==2 and view(2).layers[1].root.vis==3)
print("ok   Ctrl+Insert toggles once and suppresses both panels")
byID[22][10084001]=nil
run()
assert(not view(2).shown)
byID[22][10084001]=25
heads[2].IsDead=true
run()
assert(not view(2).shown)
heads[2].IsDead=false
run()
assert(at(gauge,0.25) and gauge.root.vis==3)
local before=gauge.view.panel
heads[2]:SetRoleID(33,2,nil)
heads[2].RoleBaseInfo.character_id=33
run(20)
assert(view(2).id==33 and view(2).name=="SuSan" and before.parent==nil and pips(2)=="110")
panel.bIsWantedPoster=true
run()
assert(not view(2).shown)
panel.bIsWantedPoster=false
run()
assert(bar(2,0.40,true))
modules[33]="Default"
run()
assert(not view(2).shown)
print("ok   lost data, death, revive, changed character, wanted poster and unknown skill")

-- every character: the rule itself, at zero, at the exact threshold and full
local function read(name,depots,active,sys)
    local cfg={CurSkillSystem=sys,GetSkillSystemByCharID=function() return sys or {},name end}
    local facade={
      GetWeaponDepotAllEnergyByInstID_CPP=function(_,id,w,d) assert(id==33) local v=depots[w..","..d] if v then return true,v[1],v[2] end return false,0,0 end,
      GetWeaponAmmoInfo_CPP=function(_,d,w) local v=depots[w..","..d] if v then return true,v[1],v[2] end return false end,
      GetTinsleyCustomAmmoSlots_CPP=function() return true,depots.slots end}
    return State.read({RoleID=33,RoleBaseInfo={character_id=33}},facade,cfg,active and 33 or 11)
end
local function expect(name,depots,ready,charged,row,active,sys)
    local r=read(name,depots,active,sys)
    assert(r,name.." no reading")
    local t={} for i,v in ipairs(r.pips or {}) do t[i]=v=="next" and "n" or v==0 and "0" or v==1 and "1" or "g" end
    local got=table.concat(t)
    assert(r.ready==ready and r.charged==charged and got==row,
      name.." "..tostring(r.ready).." "..tostring(r.charged).." "..got)
    local art,used=Art.bars[r.art or name],{}
    assert(art,name.." has no bar")
    if art.wake then used[art.wake]=true end
    for i,l in pairs(art.lamps or {}) do if l then used[l.value or i]=true end end
    if r.pips and not r.art then assert(#used==#r.pips and #used>0,name.." lamps do not match the values") end
    if not r.pips then assert(#used==0,name.." lamps without values") end
    assert(State.estimate({},r.share,r.goal,r.ready,r.source,0.1)==nil)
    return r
end
expect("Munin",{["4,101"]={0,20},["4,102"]={0,6}},false,false,"000000")
expect("Munin",{["4,101"]={3,20},["4,102"]={3.9,6}},true,false,"111000")
expect("Munin",{["4,101"]={20,20},["4,102"]={0,6}},true,true,"000000")
expect("Gratia",{["0,999"]={99,100},["0,100"]={0,100}},false,false,"")
expect("Gratia",{["0,999"]={100,100},["0,100"]={40,100}},true,false,"")
expect("SuSan",{["0,10133002"]={5.9,6},["0,10133001"]={3,6},["0,10133003"]={0,3}},false,false,"100")
expect("SuSan",{["0,10133002"]={0,6},["0,10133001"]={6,6},["0,10133003"]={3,3}},true,true,"111")
expect("Alf",{["0,4001"]={6,6},["0,4003"]={2,6}},true,false,"1100000")
expect("Alf",{["0,4001"]={3,6},["0,4003"]={6,6}},false,false,"1111111")
assert(read("Alf",{["0,4001"]={6,6},["1,10044002"]={50,100}},true,{WeaponIndex=1}).share==0.5)
expect("Argos",{["0,10072001"]={10,100}},false,false,"0")
expect("Argos",{["0,10072001"]={20,100}},false,false,"1")
expect("Argos",{["0,10072001"]={100,100}},true,false,"1")
expect("Ashley",{["0,15014101"]={25,100},["0,15014102"]={59,100}},false,false,"11000")
expect("Ashley",{["0,15014101"]={26,100},["0,15014102"]={100,100}},true,false,"11111")
expect("Ashley",{["0,15014101"]={100,100},["0,15014201"]={50,100}},false,false,"00000",true,{WeaponIndex=2})
expect("Bensen",{["0,15081001"]={50,100},["0,15081002"]={100,100}},true,true,"")
expect("Bentham",{["0,10084001"]={50,100},["0,10082001"]={4,9}},true,false,"111100")
expect("Cordelia",{["0,100"]={70,100}},false,false,"110")
expect("Cordelia",{["0,100"]={100,100}},true,false,"111")
expect("Cynthia",{["0,106"]={50,100},["0,101"]={100,100}},false,false,"1")
expect("Faessy",{["0,101401"]={50,100},["0,101403"]={50,100}},false,false,"g1")
expect("Faessy",{["0,101401"]={49,100},["0,101403"]={0,100}},false,false,"00")
expect("Firtho",{["0,101"]={55,100}},true,false,"")
expect("Firtho",{["0,101"]={55,100}},false,false,"",true,{MinSkillThreshold=0.6})
expect("Grimm",{["0,10054001"]={50,100},["0,10054002"]={2,3}},true,false,"110")
expect("Grimm",{["0,10054001"]={49,100},["0,10054002"]={100,100}},false,false,"111")
expect("Gucia",{["0,1"]={10,100},["0,101"]={1,100},["0,102"]={50,100}},true,true,"g")
expect("Lisa",{["0,10091001"]={100,100},["0,10091002"]={2,3}},true,false,"110")
expect("Lorin",{["0,10062002"]={0,100},["0,10062004"]={2,2}},true,true,"11")
expect("Morgane",{["0,1"]={60,100}},true,false,"")
expect("Rex",{["0,4001"]={50,100},["0,4002"]={1,3}},true,false,"1n0")
expect("Rex",{["0,4001"]={10,100},["0,4002"]={3,3}},true,true,"111")
expect("Rosy",{["0,15042001"]={4,6},["0,101"]={0,100}},false,false,"111100")
local thorns=expect("Rosy",{["0,15042001"]={0,6},["0,101"]={70,100}},false,true,"000000")
assert(thorns.share==0.7 and thorns.art=="RosyThorns" and Art.bars.RosyThorns)
expect("Skink",{["0,1001"]={3,6}},true,false,"")
expect("Skink",{["0,1001"]={6,6}},true,true,"")
assert(read("Tinsley",{},false)==nil and read("Tinsley",{["0,1"]={2,3}},false)==nil,"unknown shells: nothing to show")
expect("Tinsley",{["0,1"]={0,3}},false,false,"0000")
expect("Tinsley",{slots={1,2,0,0}},true,false,"1n00",true,{})
expect("Tinsley",{slots={0,0,0,3}},true,true,"0001",true,{})
expect("Tinsley",{},true,true,"0001",false)
State.forget()
assert(read("Tinsley",{},false)==nil and read("Default",{},false)==nil)
print("ok   rules of all 21 characters at empty, threshold and full")

-- every bar: outside the HP ring, between the ult arc and the key prompt
local bars=0
for name,b in pairs(Art.bars) do
    bars=bars+1
    local radius,last=Strip.radius(b),nil
    assert(radius-b.low*b.rise>=Strip.CLEAR-0.001 and radius<=72,name)
    assert(math.abs(Strip.angle(b,b.from)-Strip.START)<0.001 and math.abs(Strip.angle(b,b.to)-Strip.FINISH)<0.001,name)
    assert(Strip.START>=62 and Strip.FINISH<=180)
    for x=b.from,b.to do
        local a=Strip.angle(b,x)
        assert(not last or a>last,name.." turns back at "..x)
        last=a
    end
    if b.fill then
        local prev=0
        for i=0,100 do local a=Strip.cut(b,i/100) assert(a>prev and a<=180 and a>=62,name) prev=a end
    end
    local function drawn(l,flat)
        assert(Art.path(l[1]) and l[4] and l[5],name)
        if flat then assert(l[4]>0 and l[2]-l[4]/2>=b.from-60 and l[2]+l[4]/2<=b.to+60 and l[3]-l[5]/2>=-84-20 and l[3]+l[5]/2<=52+4,name.." "..l[1]) end
        UE.UObject.Load(Art.path(l[1]))
    end
    for _,key in ipairs({"off","lit","fill","hot","top"}) do for _,l in ipairs(b[key] or {}) do drawn(l,true) end end
    for _,l in pairs(b.lamps or {}) do if l then
        assert(#l.on>0,name)
        for _,look in ipairs({"off","on","next"}) do for _,p in ipairs(l[look] or {}) do drawn(p,not l.w) end end
        if l.w then
            local x,y=Strip.spot(b,l)
            local r,box=l.size/2*math.max(1,l.w/l.h),Strip.BOX
            assert(x-r>=box.x and x+r<=box.x+box.w and y-r>=box.y and y+r<=box.y+box.h,name.." lamp leaves the picture")
        end
    end end
end
assert(bars==22)
print("ok   bars of every character keep clear of HP ring, ult arc and key prompt")

-- a texture that a game update removed: a plain arc instead, one log line, still correct
modules[33]="Bentham" byID[33]={[10084001]=50,[10082001]=3}
missing="T_Benthamkills"
run(20)
local plain=view(2).layers[1].view.plain
assert(view(2).name=="Bentham" and plain and shown(plain.arc) and shown(plain.fill) and plain.share==0.5)
assert(#saved>=1 and saved[1]:find("missing texture"))
saved={} missing=nil
print("ok   missing art falls back to a plain arc and is logged")
-- one character, two bars: the old one stays until the new one is painted
modules[33]="Rosy" byID[33]={[15042001]=50,[101]=0}
run(20)
local usual=view(2).look
assert(view(2).name=="Rosy" and usual and usual[1].bar==Art.bars.Rosy)
byID[33][101]=70
run()
assert(view(2).look==usual and shown(usual[1].panel))
run(20)
assert(view(2).look~=usual and view(2).look[1].bar==Art.bars.RosyThorns and usual[1].panel.vis==1 and at(gauge,0.7))
painted=stamps
byID[33][101]=0
run()
assert(view(2).look==usual and shown(usual[1].panel) and stamps==painted)
print("ok   the second bar of a character replaces the first and back")
system:OnUnInitialize()
assert(not view(1) and gauge.root.parent==nil and open==nil)
assert(#saved==0,table.concat(saved))
print("ok   clean shutdown and no logged errors")
