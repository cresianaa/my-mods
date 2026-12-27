"""Loads the finished paks' scripts in plain Lua 5.4 and drives them with a fake game."""
import os
import sys

S = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if sys.version_info[:2] == (3, 13) and os.name == 'nt':
    sys.path.insert(0, os.path.join(S, 'deps'))
from lupa.lua54 import LuaRuntime

lua = LuaRuntime(encoding='latin1')
files = {}
for root in sys.argv[1:]:
    for d, _, fs in os.walk(root):
        for f in fs:
            assert not f.endswith('.png'), f
            if f.endswith('.luac'):
                files[f[:-5]] = open(os.path.join(d, f), 'rb').read().decode('latin1')
if 'lt_Common_MainHead' not in files:
    with open(os.path.join(S,'inputs','UltReady_OrigMainHead.luac'),'rb') as vanilla:
        files['lt_Common_MainHead'] = vanilla.read().decode('latin1')
print('modules', sorted(files))
g = lua.globals()
g.src = lambda n: files.get(n.split('/')[-1])
lua.execute(r'''
log = {}
local function Any(name) return setmetatable({}, { __index = function(t, k) local v = Any and Any(k) or nil rawset(t, k, v) return v end, __call = function() return Any("r") end }) end
_G.Any = Any
local W = {} W.__index = W
function widget(name)
  local w = setmetatable({ name = name, Font = { FontObject = name, TypefaceFontName = "Default", Size = 23, OutlineSettings = {} }, kids = {}, params = {}, Brush = {}, WidgetStyle = {}, opacity = 1 }, W)
  w.Slot = { p = { X = 26, Y = 7 }, s = { X = 100, Y = 100 }, z = 1 }
  function w.Slot:GetPosition() return self.p end function w.Slot:GetSize() return self.s end function w.Slot:GetZOrder() return self.z end
  function w.Slot:SetPosition(v) self.p = v end function w.Slot:SetSize(v) self.s = v end function w.Slot:SetZOrder(v) self.z = v end
  function w.Slot:SetAnchors(a) self.anchors=a end function w.Slot:SetAlignment(a) self.align=a end
  function w.Slot:SetAutoSize(a) self.auto=a end
  return w
end
function W:GetParent() self.parent = self.parent or widget(self.name .. "_parent") return self.parent end
function W:GetName() return self.name end
function W:GetChildrenCount() return #self.kids end
function W:GetChildAt(i) return self.kids[i+1] end
function W:GetRenderOpacity() return self.opacity end
function W:AddChild(c) self.kids[#self.kids + 1] = c c.parent = self return c.Slot end
function W:RemoveFromParent()
  if not self.parent then return end
  for i,w in ipairs(self.parent.kids) do
    if w == self then table.remove(self.parent.kids, i) break end
  end
  self.parent = nil
end
function W:SetVisibility(v) self.vis = v end function W:SetPercent(v) self.pct = v end function W:SetText(t) self.text=t self.writes=(self.writes or 0)+1 end
function W:SetFont(f) self.Font=f end
function W:SetColorAndOpacity(c) self.color=c end
function W:SetShadowColorAndOpacity(c) self.shadow=c end
function W:SetShadowOffset(v) self.shadowOffset=v end
function W:SetClipping(c) self.clip=c end
function W:SetRenderOpacity(v) self.opacity = v end function W:SetRenderScale(v) self.scale = v end
function W:SetRenderShear(v) self.shear = v end
function W:SetBrush(b) self.Brush = b end function W:SetFillColorAndOpacity(c) self.fill = c end function W:SetRenderTransformAngle(a) self.angle=a end
function W:SetActiveWidgetIndex(i) self.active = i end function W:NativeSetText() end function W:PlayAnimation() end
function W:GetDynamicMaterial() local s = self return { SetScalarParameterValue = function(_, k, v) s.params[k] = v end, SetTextureParameterValue = function() end } end
ult = { [11] = { 30, 100 }, [22] = { 100, 100 }, [33] = { 0, 120 } }
local function vec(...) local a = { ... } return { X = a[1], Y = a[2], R = a[1], G = a[2], B = a[3], A = a[4] } end
UE = {
  ESlateVisibility = { Collapsed = 1, HitTestInvisible = 3, SelfHitTestInvisible = 4 }, EWorldState = { EWS_Fight = 7, EWS_PostFight = 8, EWS_Normal = 1 },
  FLinearColor = vec, FVector2D = vec, FVector4 = vec, FAnchors = function() return {} end, FSlateColor = function() return {} end,
  FSlateBrush = function() return { OutlineSettings = {} } end, ESlateBrushDrawType = {RoundedBox=2}, ESlateBrushRoundingType = {FixedRadius=1}, EWidgetClipping = {ClipToBounds=3},
  EKeys = setmetatable({}, { __index = function(_, k) return k end }),
  UGameplayStatics = { GetPlayerController = function() return { IsInputKeyDown = function(_, k) return keys[k] == true end } end },
  UKismetSystemLibrary = { IsValid = function(t) return not t.dead end },
  UBorder = "UBorder", UCanvasPanel = "UCanvasPanel", UTextBlock = "UTextBlock",
  NewObject = function(c) assert(c and c~="UImage") creations=(creations or 0)+1 return widget(c) end,
  USPCharacterInfoFacade = { StaticClass = function() end },
  USPGameSystemManager = { Get = function() return { GetGameSystem = function() return {
    GetCharacterHealthInfo = function() return true, 100, 100 end,
    GetWeaponDepotAllEnergyByInstID_CPP = function(_,id,w,d)
      assert(w == 0 and d == 99)
      if not cds or not cds[id] then return false,0,0 end
      return true,cds[id],12
    end,
    GetWeaponDepotAllBulletEnergy_CPP = function(_,d,w)
      assert(d == 99 and w == 0)
      return true,5,10
    end,
    GetUltimateAmmoDepotByCharacterID = function(_, id) local u = ult[id] if not u then return false, 0, 0 end return true, u[2], u[1] end } end } end },
}
tickers, nextId = {}, 0
saved, keys, toasts = {}, {}, {}
Popup = { ShowToastWidget = function(_, t) toasts[#toasts + 1] = t end }
local quiet = setmetatable({}, { __index = function() return function() end end })
_SP = {
  GetWorld = function() end,
  Logger = quiet, OwningGameInstance = {}, PathUtil = { DirectoryType = { Saved = 1 } },
  LoadManager = { SaveStringToFile = function(_, n, t) saved[#saved + 1] = n .. ": " .. t end },
  LuaCoreTicker = { RegisterLuaCoreTick_FastTick = function(_, o, f) nextId = nextId + 1 tickers[nextId] = { o, f } return nextId end,
                    UnRegisterLuaCoreTick_FastTick = function(_, id) tickers[id] = nil end },
  WorldStateSystem = { GetCurrentWorldState = function() return 7 end }, ModuleManager = { CurrentModule = { ModuleType = 1, SubModules = { Popup = Popup } } },
  CommonDefine = { ModuleType = { WantedPoster = 9 }, LuaFilePath = {}, WidgetLuaBindingType = {} },
  UIManager = { CreateIconLoader = function() return { LoadIcon = function() end, UnInitializeIconLoader = function() end } end },
  SPUtil = { CountTableNum = function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end },
  MakeClass = function() return {} end,
}
table.insert(package.searchers, 2, function(name) local s = src(name) if s then return assert(load(s, "@" .. name, "bt")) end return "no" end)
function pump(n, dt) for _ = 1, n do for id, t in pairs(tickers) do t[2](t[1], dt) end end end
function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
''')
lua.execute(r'''
-- a portrait made the way the game makes it: the class is copied into the object
Head = require("lt_Common_MainHead")
function portrait(i, id)
  local item = setmetatable({ PlayAnimation = function() end }, { __index = function(t, k) local w = widget(k) rawset(t, k, w) return w end })
  local fire = widget("Panel_BigSkill_Activate")
  item.CP_Skill:AddChild(fire)
  item.CP_Skill:SetRenderOpacity(0.85)
  fire:AddChild(item.NS_Skill_Fire_Loop)
  if i==3 then item.CP_Skill:AddChild(widget("FutureLabel")) end
  local h = {} for k, v in pairs(Head) do h[k] = v end
  local data = { GetTeamHeadIcon = function() return "x" end, character_id = id }
  local owner = { CanAdmis = true, WidgetName = "w", GetOtherSubModule = function(_, n)
    return { GetCharacterData = function(_, r) return ult[r] and data or nil end, GetCharacterCornerTagIconPath = function() end,
             GetPlayerMappingCurrentKey = function() return "One" end, GetSubModuleSystem = function() return { GetCurRoleIndex = function() return 1 end } end } end }
  h:OnConstruct(owner, item, i)
  h:SetRoleID(id, i, nil)
  h:SetSelectedIndex(1)
  return h
end
heads = { portrait(1, 11), portrait(2, 22), portrait(3, 33), portrait(4, 44) }
''')
ok = True


def check(name, cond):
    global ok
    ok &= bool(cond)
    print('ok  ' if cond else 'FAIL', name)


ev = lua.eval
if 'UltReady_Main' in files or 'SkillCooldowns_Main' in files:
    lua.execute(open(os.path.join(S,'tests','layout.lua'),encoding='utf8').read())
if 'UltReady_Main' in files:
    lua.execute('U = require("UltReady_Main") V = U.Views')
    check('charge 30%', ev('V[heads[1]].share') == 0.3 and not ev('V[heads[1]].ready'))
    check('charging: fill without crown', ev('V[heads[1]].looks[1].fill.vis == 3 and V[heads[1]].looks[2].crown.vis == 1'))
    check('normal slot geometry', ev('V[heads[1]].looks[1].root.Slot.s.X == 136 and V[heads[1]].looks[1].root.angle == 9'))
    check('selected slot geometry', ev('V[heads[1]].looks[2].root.Slot.s.X == 153 and V[heads[1]].looks[2].root.angle == 9'))
    check('native counter uses separate game font', ev('V[heads[1]].looks[1].timer.Font.FontObject == "TextBlock_CD" and heads[1].WidgetBP.TextBlock_CD.Font.Size == 23'))
    check('only the known ultimate flame is muted', ev('heads[2].WidgetBP.CP_Skill.opacity==0 and heads[2].WidgetBP.Image_SelectBg_Gow.opacity==1 and heads[3].WidgetBP.CP_Skill.opacity==0.85'))
    check('key prompt z order unchanged', ev('heads[1].WidgetBP.UMG_InputPrompt:GetParent().Slot.z == 1'))
    check('already charged at spawn: crown without flash', ev('V[heads[2]].looks[1].crown.vis == 3 and V[heads[2]].looks[2].crown.vis == 3 and V[heads[2]].looks[2].flash == nil'))
    lua.execute('heads[1]:UpdateUltimateCD(99.9, 100)')
    check('almost full does not look full', ev('V[heads[1]].looks[1].crown.vis == 1 and not V[heads[1]].ready'))
    lua.execute(r"""
startWidgets=creations
for i = 0, 100 do
    heads[1]:UpdateUltimateCD(i,100)
    for _, g in ipairs(V[heads[1]].looks) do
        assert(g.fill.clip == 3 and g.fill.parent.clip == 3)
        if i==0 then assert(g.fill.vis == 1)
        else
            assert(g.clip.s.X > (g.previous or 0) and g.clip.s.X <= g.radius*2)
            if i==50 then assert(math.abs(g.clip.s.X - g.radius) < 0.01) end
            if i==100 then assert(g.clip.s.X == g.radius*2) end
            g.previous = g.clip.s.X
        end
    end
end
heads[1]:UpdateUltimateCD(1,100)
""")
    check('native arc fills monotonically without allocations', ev('creations==startWidgets and V[heads[1]].looks[1].fill.vis==3 and #saved==0'))
    check('no flash after spending', ev('V[heads[1]].looks[1].flash == nil and V[heads[1]].remaining == nil'))
    lua.execute('heads[1]:UpdateUltimateCD(30, 100)')
    check('full is ready', ev('V[heads[2]].ready') is True)
    check('empty slot draws nothing', ev('V[heads[4]] == nil or not V[heads[4]].shown'))
    check('ticker attached', ev('U.ticker ~= nil'))
    lua.execute('heads[1]:UpdateUltimateCD(100, 100)')
    check('becomes ready on both panels', ev('V[heads[1]].ready and V[heads[1]].looks[1].crown.vis == 3 and V[heads[1]].looks[2].crown.vis == 3'))
    check('no extra highlight or flash widget', ev('V[heads[1]].looks[1].readyArc == nil and V[heads[1]].looks[1].flash == nil and V[heads[1]].looks[2].flash == nil'))
    lua.execute('pump(2, 0.095) heads[1]:UpdateUltimateCD(100,100) pump(2,0.1)')
    check('static crown persists without a fade timer', ev('V[heads[1]].looks[1].crown.opacity == 1 and V[heads[1]].looks[1].crown.vis == 3 and V[heads[1]].remaining == nil'))
    lua.execute('heads[1]:UpdateUltimateCD(119,100) pump(200, 0.02)')
    check('no recurring light on overcharge', ev('V[heads[1]].looks[1].flash == nil and V[heads[1]].ready'))
    lua.execute('heads[1]:UpdateUltimateCD(0, 100) heads[2]:UpdateUltimateCD(40, 100) pump(2, 0.1)')
    check('spent: crown off, one ticker', ev('V[heads[1]].looks[1].fill.vis == 1 and U.ticker ~= nil and count(tickers) == 1'))
    lua.execute('heads[1]:UpdateUltimateCD(5, 0)')
    check('zero maximum hidden', ev('not V[heads[1]].shown'))
    lua.execute('heads[1]:UpdateUltimateCD(-4, 120)')
    check('negative value clamped', ev('V[heads[1]].looks[1].fill.vis == 1 and V[heads[1]].share == 0'))
    lua.execute('heads[1]:SetRoleID(22,1,nil)')
    check('changing character: crown without glint', ev('V[heads[1]].ready and V[heads[1]].looks[1].flash == nil'))
    lua.execute('heads[1]:SetRoleID(11,1,true)')
    check('blocked slot hidden', ev('not V[heads[1]].shown'))
    lua.execute('heads[1]:SetRoleID(11,1,nil)')
    lua.execute('heads[2]:UpdateUltimateCD(100, 100) ult[22] = { 100, 100 } keys["End"] = true pump(3, 0.1)')
    check('End without Ctrl does nothing', ev('U.enabled and #toasts == 0'))
    lua.execute('keys["End"] = nil pump(1, 0.1) keys.LeftControl = true pump(1, 0.1) keys["End"] = true pump(9, 0.1)')
    check('Ctrl+End held: off once, message', ev('not U.enabled and #toasts == 1 and toasts[1] == "Ult Ready: OFF"'))
    check('off: restore original flame opacity', ev('heads[1].WidgetBP.CP_Skill.opacity==0.85 and heads[2].WidgetBP.CP_Skill.opacity==0.85'))
    check('off: nothing drawn', ev('V[heads[1]].looks[1].root.vis == 1 and V[heads[2]].looks[1].root.vis == 1 and V[heads[2]].looks[2].flash == nil'))
    lua.execute('keys = {} pump(1, 0.1) heads[1]:UpdateUltimateCD(60, 100) ult[11] = { 60, 100 } pump(2, 0.1)')
    check('off: stays off when the charge changes', ev('V[heads[1]].looks[1].root.vis == 1'))
    lua.execute('keys = { RightControl = true, ["End"] = true } pump(2, 0.1) keys = {}')
    check('on again: current values without glint', ev('U.enabled and V[heads[1]].share == 0.6 and V[heads[1]].looks[1].root.vis == 3 and V[heads[2]].looks[1].crown.vis == 3 and V[heads[2]].looks[1].flash == nil and toasts[2] == "Ult Ready: ON"'))
    lua.execute('pump(1, 0.1) toasts = {}')
    lua.execute('heads[2]:UpdateHealth(0, 100)')
    check('fallen: original flame opacity restored', ev('heads[2].WidgetBP.CP_Skill.opacity==0.85 and heads[1].WidgetBP.CP_Skill.opacity==0'))
    check('fallen: hidden', ev('V[heads[2]].shown == false and V[heads[2]].looks[1].root.vis == 1'))
    lua.execute('heads[2]:UpdateHealth(50, 100)')
    check('revived: back', ev('V[heads[2]].shown == true'))
    lua.execute('heads[3]:SetRoleID(44, 3, nil)')
    check('slot emptied: hidden', ev('V[heads[3]].shown == false'))
    lua.execute('_SP.ModuleManager.CurrentModule.ModuleType = 9 heads[1]:UpdateUltimateCD(50, 100) _SP.ModuleManager.CurrentModule.ModuleType = 1')
    check('wanted poster: hidden', ev('V[heads[1]].shown == false'))
    lua.execute(open(os.path.join(S,'tests','ultimate.lua'),encoding='utf8').read())
    lua.execute('released = V[heads[1]].looks[1].root firePanel = heads[1].WidgetBP.CP_Skill heads[1]:OnDestroy()')
    check('on destruction restore the exact original opacity', ev('firePanel.opacity==0.85'))
    check('destroyed: widget removed and controller forgotten', ev('V[heads[1]] == nil and released.parent == nil'))
    lua.execute('for i = 2, 4 do heads[i]:OnDestroy() end pump(1, 0.1)')
    check('panel gone: ticker stops', ev('U.ticker == nil and count(tickers) == 0'))
if 'SwapReady_Main' in files:
    lua.execute(r'''
heads = { portrait(1, 11), portrait(2, 22), portrait(3, 33), portrait(4, 44) }
heads[4].RoleIndex = -1
can = { [0] = true, true, false }
asked = {}
op = { switchCDActive = false, IsSwitchCooldownActive = function(s) return s.switchCDActive end, GetCurRoleIndex = function() return 1 end,
  CanSwitchInCharacter = function(_, i) return i ~= banned end,
  RoleManager = { CanChangeCharacter = function(_, i) asked[i] = true return can[i] end } }
List = require("c_UMG_MainHeadList_New_V2")
panel = {} for k, v in pairs(List) do panel[k] = v end
Swap = require("SwapReady_Main")
panel.HeadControllerList, panel.CharacterOperatorSystem = heads, op
Swap.Start(panel) Swap.Start(panel)
pump(10, 0.02)
function grey(i) return heads[i].WidgetBP.Image_HeadIcon.params.Desaturation or 0 end
''')
    check('hooks in place', ev('rawget(List, "SwapReadyInstalled") and List.OnInitialize ~= nil'))
    check('one ticker', ev('count(tickers)') >= 1 and ev('panel.SwapReadyTick ~= nil'))
    check('refused is grey', ev('grey(3)') == 1 and ev('heads[3].WidgetBP.Role.opacity') < 0.5)
    check('allowed keeps colour', ev('grey(2)') == 0 and ev('grey(1)') == 0)
    check('asks from 0, never the empty slot', ev('asked[2] and asked[1] and not asked[-2] and not asked[3]'))
    lua.execute('heads[3]:UpdateHealth(90, 100) pump(1, 0.02)')
    check('stays grey after a health update', ev('grey(3)') == 1)
    lua.execute('can[2] = true pump(10, 0.02)')
    check('colour returns', ev('grey(3)') == 0 and ev('heads[3].WidgetBP.Role.opacity') == 1)
    lua.execute('op.switchCDActive = true pump(10, 0.02)')
    check('cooldown greys the others only', ev('grey(2)') == 1 and ev('grey(3)') == 1 and ev('grey(1)') == 0)
    lua.execute('op.switchCDActive = false banned = 2 pump(30, 0.02)')
    check('story rule greys', ev('grey(2)') == 1 and ev('grey(3)') == 0)
    lua.execute('banned = nil can[2] = false pump(30, 0.02) heads[3]:UpdateHealth(0, 100) pump(10, 0.02)')
    check('fallen keeps the game look', ev('grey(3)') == 1 and ev('heads[3].WidgetBP.Role.opacity') == 1)
    lua.execute('heads[3]:UpdateHealth(50, 100) pump(10, 0.02) keys = { Home = true } pump(2, 0.02)')
    check('Home without Ctrl does nothing', ev('Swap.enabled and #toasts == 0') and ev('grey(3)') == 1)
    lua.execute('keys = {} pump(1, 0.02) keys = { LeftControl = true, Home = true } pump(10, 0.02)')
    check('Ctrl+Home held: off once, colour back', ev('not Swap.enabled and #toasts == 1 and toasts[1] == "Swap Ready: OFF"') and ev('grey(3)') == 0 and ev('heads[3].WidgetBP.Role.opacity') == 1)
    lua.execute('keys = {} pump(2, 0.02) keys = { RightControl = true, Home = true } pump(10, 0.02) keys = {}')
    check('on again: grey', ev('Swap.enabled and toasts[2] == "Swap Ready: ON"') and ev('grey(3)') == 1)
    lua.execute('Swap.Stop(panel)')
    check('stops', ev('panel.SwapReadyTick == nil'))
if 'SkillCooldowns_Main' in files:
    lua.execute(open(os.path.join(S,'tests','skills.lua'),encoding='utf8').read())
    lua.execute(open(os.path.join(S,'tests','menu.lua'),encoding='utf8').read())
check('no errors logged', ev('#saved') == 0)
print('\n'.join(ev('table.concat(saved, "\\n")').splitlines()))
sys.exit(0 if ok else 1)
