-- Run from the addon directory with Lua 5.1. No third-party addons loaded.
local frames, lines, fonts, textures = {}, {}, {}, {}
local function noop() end
local function widget(list)
    local w={scripts={},shown=true}
    list[#list+1]=w
    function w:SetScript(k,f) self.scripts[k]=f end
    function w:Show()
        local wasShown=self.shown
        self.shown=true
        if not wasShown and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function w:Hide()
        local wasShown=self.shown
        self.shown=false
        if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function w:IsShown() return self.shown end
    function w:CreateLine() return widget(lines) end
    function w:CreateTexture() return widget(textures) end
    function w:CreateFontString() return widget(fonts) end
    function w:SetRotation(r) self.rotation=r end
    function w:RegisterEvent() end
    function w:SetText(s) self.text=s end
    function w:SetEndPoint(_,_,x,y) self.x,self.y=x,y end
    function w:SetPoint(_,_,_,x,y) self.px,self.py=x,y end
    function w:GetWidth() return 200 end
    function w:GetHeight() return 200 end
    function w:GetScale() return self.scale or 1 end
    function w:GetFrameLevel() return 1 end
    function w:SetFrameLevel() end
    function w:GetZoom() return 0 end
    function w:GetCenter() return 100,120 end
    for k in ("SetSize SetColorTexture SetThickness SetTexture SetVertexColor SetDrawLayer SetAllPoints SetStartPoint ClearAllPoints EnableMouse SetMovable RegisterForDrag SetClampedToScreen StartMoving StopMovingOrSizing SetScale SetFrameStrata SetWidth SetTextColor SetAlpha EnableMouseWheel SetJustifyH"):gmatch("%S+") do w[k]=noop end
    function w:SetScale(s) self.scale=s end
    function w:SetAlpha(a) self.alpha=a end
    function w:SetDesaturated(on) self.gray=on end
    function w:SetVertexColor(r,g,b) self.r,self.g,self.b=r,g,b end
    function w:SetValue(v)
        self.value=v
        if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end
    end
    function w:GetChecked() return self.checked end
    function w:SetChecked(v) self.checked=v end
    function w:GetThumbTexture() return widget(textures) end
    for k in ("SetMinMaxValues SetValueStep SetObeyStepOnDrag SetOrientation SetThumbTexture"):gmatch("%S+") do w[k]=noop end
    return w
end
UIParent=widget({})
Minimap=widget({})
WorldMapFrame=widget({})
WorldMapFrame.ScrollContainer={Child=widget({})}
local controls={}
local category
Settings={
    RegisterCanvasLayoutCategory=function(panel,name)
        assert(name=="JNav")
        return {panel=panel,GetID=function() return 42 end}
    end,
    RegisterAddOnCategory=function(c) category=c end,
    OpenToCategory=function(id)
        assert(id==category:GetID())
        category.panel:Show()
    end,
}
function CreateFrame(kind,name)
    local f=widget(name and {} or frames)
    if name then controls[name]=f _G[name]=f end
    return f
end
local zone,x,y,facing,dead,taxi=1425,.5,.5,0,false,false
function UnitFactionGroup() return "Horde" end
function GetUnitSpeed() return 0,7 end
function GetPlayerFacing() return facing end
local shift=false
function IsShiftKeyDown() return shift end
function UnitIsDeadOrGhost() return dead end
function UnitOnTaxi() return taxi end
function GetCVar(k) return "0" end
function CreateVector2D(u,v) return {x=u,y=v} end
function WorldMapFrame:GetMapID() return zone end
C_Map={
    GetBestMapForUnit=function() return zone end,
    GetMapInfo=function(id)
        if id==1425 or id==1452 or id==1451 then return {name="zone"..id} end
    end,
    GetPlayerMapPosition=function() if x then return CreateVector2D(x,y) end end,
    GetWorldPosFromMapPos=function(m,p) return m,CreateVector2D(-p.y*2000,-p.x*3000) end,
    GetMapPosFromWorldPos=function() return nil,nil end
}
SlashCmdList={}
local output,hook,callback
GearInsightForever={Print=function(s) output=s end}
function SetItemRef() end
function hooksecurefunc(_,f) hook=f end
function GetTime() return 10 end
EventRegistry={RegisterCallback=function(_,_,f,o) callback=function(l) f(o,l) end end}
local ns={}
for file in io.lines("JNav.toc") do
    local path=file:match("^([%w.]+%.lua)")
    if path then assert(loadfile(path))("JNav",ns) end
    if loadTerrain and file:find("Files.xml",1,true) then loadTerrain(ns) end
end
local way,run=SlashCmdList.JNAVWAY,SlashCmdList.JNAV
local function tick()
    for _,f in ipairs(frames) do
        if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end
    end
end
local function near(a,b) assert(math.abs(a-b)<.001) end
local menu
local function description()
    local d={}
    function d:CreateTitle(s) self.title=s end
    function d:CreateDivider() end
    function d:SetEnabled(v) self.enabled=v end
    function d:CreateButton(s,click)
        local entry=description()
        self[s]=entry
        entry.click=click
        return entry
    end
    function d:CreateRadio(s,checked,click)
        local entry=self:CreateButton(s,click)
        entry.checked=checked
        return entry
    end
    d.CreateCheckbox=d.CreateRadio
    return d
end
MenuUtil={CreateContextMenu=function(owner,build)
    menu=description()
    build(owner,menu)
end}
local function open()
    frames[1].scripts.OnMouseUp(frames[1],"RightButton")
    return menu
end
if runTerrain then
    runTerrain(ns,run,way,tick,frames,fonts,lines,function(c,u,v)
        zone,x,y=c,u,v
    end,open)
    return
end
way("60 50 East")
tick()
assert(fonts[1].text=="East" and fonts[2].text:find("300") and fonts[2].text:find("0:43"))
assert(frames[2].shown and frames[3].shown)
assert(lines[1].shown)
near(lines[1].x,120)
near(lines[1].y,-100)
GetUnitSpeed=function() return 14,7 end
tick()
assert(fonts[2].text:find("0:22"))
GetUnitSpeed=function() return 0,7 end
near(frames[2].px,91)
near(frames[3].px,120)
near(frames[3].py,-100)
frames[1].scripts.OnMouseWheel(frames[1],1)
near(JNavDB.scale,1.1)
frames[1].scripts.OnDragStop(frames[1])
near(JNavDB.x,10)
near(JNavDB.y,12)
local gem=textures[1]
assert(gem.alpha==1 and gem.gray and gem.b>gem.r)
shift=true
frames[1].scripts.OnMouseWheel(frames[1],-1)
near(gem.alpha,.9)
near(JNavDB.scale,1.1)
assert(not frames[1].alpha and not fonts[1].alpha)
for i=1,12 do frames[1].scripts.OnMouseWheel(frames[1],-1) end
near(gem.alpha,.1)
for i=1,12 do frames[1].scripts.OnMouseWheel(frames[1],1) end
near(gem.alpha,1)
shift=false
run("alpha 65")
run("alpha 0")
run("alpha 101")
near(gem.alpha,.65)
assert(frames[1].shown)
ns.update({name="zone"},200,0)
assert(gem.gray and gem.r>gem.b)
ns.update({name="zone"},50,0)
assert(not gem.gray and gem.r==1 and gem.g==1 and gem.b==1)
tick()
assert(gem.gray and gem.b>gem.r)
near(textures[1].rotation,-math.pi/2)
facing=-math.pi/2
for i=1,6 do tick() end
near(textures[1].rotation,0)
facing=0
way("50 45 North")
tick()
assert(math.cos(textures[1].rotation)>.99 and fonts[2].text:find("100"))
way("40 50 West")
tick()
assert(math.sin(textures[1].rotation)>.99)
way("50 60 South")
tick()
assert(math.cos(textures[1].rotation)<-.99)
for _,s in ipairs({"#1452 101 37","#999999 12 34","#1452 1.2.3 4","#1452 12","#1452 -5 2","#1452 23 4x"}) do
    way(s)
    assert(fonts[1].text=="South")
end
way(" #1452 61.2, 37.2 Frost Saber ")
tick()
assert(fonts[1].text=="Frost Saber" and not textures[1].shown)
assert(not frames[2].shown and not frames[3].shown)
zone=1452
tick()
assert(textures[1].shown)
local gi=GearInsightForever
gi.Print("普通消息")
assert(output=="普通消息")
gi.Print("/way #1452 61.2 37.2 霜刃长靴")
local link=assert(output:match("|H(addon:[^|]+)|h"))
run("2")
hook("item:123")
assert(fonts[1].text:find("2/15"))
callback(link)
hook(link)
tick()
assert(fonts[1].text=="霜刃长靴")
x,y=.612,.372
tick()
assert(not frames[1].shown)
zone=1425
run("")
run("next")
assert(fonts[1].text:find("2/15"))
run("stop")
assert(not frames[1].shown)
run("辛萨罗祭坛")
x,y=.6667,.6675
dead=true
tick()
dead=false
taxi=true
tick()
taxi=false
assert(fonts[1].text:find("1/15"))
local n=0
for s in io.lines("JNav.lua") do
    local u,v=s:match('^%s*{([%d.]+),([%d.]+),"')
    if u then
        n=n+1
        x,y=u/100+.004,v/100
        tick()
        assert(fonts[1].text:find(n.."/15"))
        x=u/100+(n==15 and .001 or .003)
        tick()
    end
end
assert(n==15 and not frames[1].shown)
for _,line in ipairs(lines) do assert(not line.shown) end
assert(not frames[2].shown and not frames[3].shown)
GearInsightForever=nil
-- Simulate the entire flight, including opening the real character's taxi list.
local orgPos=CreateVector2D(1600,-4200)
local atMap=1
local goal=CreateVector2D(6750,-4700)
C_Map.GetPlayerMapPosition=function() return {player=true} end
C_Map.GetWorldPosFromMapPos=function(_,p)
    if p.player then return atMap,orgPos end
    if p.x==0 then return 1,CreateVector2D(9000,0) end
    if p.x==1 then return 1,CreateVector2D(0,-9000) end
    return 1,goal
end
C_TaxiMap={GetTaxiNodesForMap=function()
    return {{nodeID=23,name="奥格瑞玛"},{nodeID=53,name="永望镇"}}
end}
function NumTaxiNodes() return 2 end
function TaxiNodeName(i) return i==1 and "奥格瑞玛" or "永望镇" end
function TaxiNodeGetType(i) return i==1 and "CURRENT" or "REACHABLE" end
way("#1452 61.2 37.2 霜刃长靴")
tick()
assert(fonts[1].text:find("飞行管理员") and fonts[3].text:find("永望镇"))
assert(lines[1].shown and lines[2].shown)
orgPos=CreateVector2D(1678,-4316)
frames[1].scripts.OnEvent()
tick()
tick()
assert(JNavFlights[53] and fonts[1].text:find("飞往") and fonts[2].text:find("选择"))
taxi=true
orgPos=CreateVector2D(6813,-4611)
tick()
assert(fonts[1].text:find("飞往") and fonts[2].text:find(":"))
taxi=false
tick()
assert(fonts[1].text=="霜刃长靴")
orgPos=goal
tick()
assert(not frames[1].shown)
atMap=0
orgPos=CreateVector2D(2062,293)
way("#1452 61.2 37.2 霜刃长靴")
tick()
tick()
assert(fonts[1].text:find("飞艇") and not textures[1].shown)
atMap=1
orgPos=CreateVector2D(1318,-4658)
tick()
assert(fonts[1].text:find("飞行管理员"))
run("direct")
assert(fonts[1].text=="霜刃长靴")
run("stop")
local preview=#textures+1
run("settings")
local panel=assert(controls.JNavSettings)
assert(category.panel==panel and panel.shown and not frames[1].shown)
assert(textures[preview].gray and textures[preview+1].gray and not textures[preview+2].gray)
controls.JNavAlpha:SetValue(75)
controls.JNavScale:SetValue(125)
near(gem.alpha,.75)
near(frames[1].scale,1.25)
controls.JNavDistance:SetChecked(false)
controls.JNavDistance.scripts.OnClick(controls.JNavDistance)
assert(JNavDB.distanceColor==false)
assert(not textures[preview].gray and not textures[preview+1].gray)
near(textures[preview].alpha,.75)
controls.JNavReset.scripts.OnClick()
assert(not JNavDB.x and not JNavDB.y and JNavDB.alpha==75)
panel:Hide()
assert(not frames[1].shown)
way("60 50 East")
tick()
assert(not gem.gray)
run("direct")
assert(open()["跳过当前路标"].enabled==false and not panel.shown)
menu["插件设置"].click()
assert(panel.shown)
run("alpha 65")
assert(controls.JNavAlpha.value==65)
controls.JNavDistance:SetChecked(true)
controls.JNavDistance.scripts.OnClick(controls.JNavDistance)
panel:Hide()
tick()
assert(frames[1].shown and gem.gray)
local moved=false
frames[1].StartMoving=function() moved=true end
open()["锁定箭头位置"].click()
frames[1].scripts.OnDragStart(frames[1])
assert(not moved and open()["锁定箭头位置"].checked())
menu["锁定箭头位置"].click()
frames[1].scripts.OnDragStart(frames[1])
assert(moved)
local edit=widget({})
edit.SetFocus=noop
function edit:HighlightText() self.selected=true end
StaticPopupDialogs={}
function StaticPopup_Show(key,_,_,data) StaticPopupDialogs[key].OnShow({EditBox=edit},data) end
local opened
function OpenWorldMap(id) opened=id end
function WorldMapFrame:GetMapID() return opened or zone end
way("#1452 61.2 37.2 霜刃长靴")
tick()
assert(fonts[1].text:find("飞行管理员"))
assert(open()["跳过当前路标"].enabled)
open()["复制目的地坐标"].click()
assert(edit.selected and edit.text=="/way #1452 61.20 37.20 霜刃长靴")
open()["在地图上查看目的地"].click()
assert(opened==1452)
open()["暂停导航"].click()
tick()
assert(fonts[1].text=="导航已暂停")
open()["恢复导航"].click()
assert(fonts[1].text:find("飞行管理员"))
for _,mode in ipairs({"仅步行","直线导航","智能导航"}) do
    open()["导航模式"][mode].click()
    tick()
    assert(open()["导航模式"][mode].checked())
    if mode=="智能导航" then assert(fonts[1].text:find("飞行管理员"))
    else assert(fonts[1].text=="霜刃长靴") end
end
open()["优先沿道路行走"].click()
assert(JNavDB.preferRoads==false)
open()["重新规划路线"].click()
tick()
assert(fonts[1].text:find("飞行管理员"))
run("14")
open()["复制目的地坐标"].click()
assert(edit.text=="/way #1425 59.64 77.90 辛萨罗祭坛")
open()["跳过当前路标"].click()
assert(fonts[1].text:find("15/15") and open()["跳过当前路标"].enabled==false)
for i=1,12 do way("#1452 "..i.." 20 Test"..i) end
way("#1452 8 20 Test8")
assert(#JNavDB.history==10 and JNavDB.history[1].title=="Test8" and JNavDB.history[10].title=="Test3")
open()["停止导航"].click()
assert(not frames[1].shown)
run("menu")
menu["导航历史"]["Test8 · zone1452 (8.0, 20.0)"].click()
assert(frames[1].shown and fonts[1].text=="Test8")
run("stop")
local standalone={}
local reloadedGem=#textures+1
assert(loadfile("Transport.lua"))("JNav",standalone)
assert(loadfile("Planner.lua"))("JNav",standalone)
assert(loadfile("Walking.lua"))("JNav",standalone)
assert(loadfile("Display.lua"))("JNav",standalone)
assert(loadfile("JNav.lua"))("JNav",standalone)
SlashCmdList.JNAVWAY("#1452 61.2 37.2 霜刃长靴")
assert(standalone.frame.shown)
near(textures[reloadedGem].alpha,.65)
SlashCmdList.JNAV("stop")
assert(not standalone.frame.shown)
local function at(c,u,v)
    return {continent=c,world=CreateVector2D(u,v),title="霜刃长靴"}
end
local org,ever=at(1,1660,-4350),at(1,6750,-4700)
local plan=ns.plan(org,ever,2,{[23]=true,[53]=true})
assert(plan[1].id==23 and plan[2].id==53 and plan[2].mode=="flight")
assert(plan[#plan].world.x==6750)
local blocked=ns.plan(org,ever,2,{[53]=false})
for _,leg in ipairs(blocked) do assert(leg.id~=53 and leg.id~=52) end
assert(#ns.plan(ever,at(1,6740,-4700),2,{})==1)
local function crosses(start,team,mode)
    for _,leg in ipairs(ns.plan(start,ever,team,{})) do
        if leg.mode==mode then return true end
    end
end
assert(crosses(at(0,2062,293),2,"zeppelin"))
assert(crosses(at(0,-14330,580),1,"boat"))
print("PASS")
