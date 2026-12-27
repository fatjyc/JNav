-- Run from the addon directory with Lua 5.1. No third-party addons loaded.
local frames, lines, fonts, textures = {}, {}, {}, {}
local function noop() end
local function widget(list)
    local w={scripts={},shown=true}
    list[#list+1]=w
    function w:SetScript(k,f) self.scripts[k]=f end
    function w:Show() self.shown=true end
    function w:Hide() self.shown=false end
    function w:IsShown() return self.shown end
    function w:CreateLine() return widget(lines) end
    function w:CreateTexture() return widget(textures) end
    function w:CreateFontString() return widget(fonts) end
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
    return w
end
UIParent=widget({})
Minimap=widget({})
WorldMapFrame=widget({})
WorldMapFrame.ScrollContainer={Child=widget({})}
function CreateFrame() return widget(frames) end
local zone,x,y,facing,dead,taxi=1425,.5,.5,0,false,false
function GetPlayerFacing() return facing end
function UnitIsDeadOrGhost() return dead end
function UnitOnTaxi() return taxi end
function GetCVar(k) return "0" end
function CreateVector2D(u,v) return {x=u,y=v} end
function WorldMapFrame:GetMapID() return zone end
C_Map={
    GetBestMapForUnit=function() return zone end,
    GetMapInfo=function(id)
        if id==1425 or id==1452 then return {name="zone"..id} end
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
end
local way,run=SlashCmdList.JNAVWAY,SlashCmdList.JNAV
local function tick()
    for _,f in ipairs(frames) do
        if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end
    end
end
local function near(a,b) assert(math.abs(a-b)<.001) end
way("60 50 East")
tick()
assert(fonts[1].text=="East" and fonts[2].text:find("300"))
assert(frames[2].shown and frames[3].shown)
near(frames[2].px,91)
near(frames[3].px,120)
near(frames[3].py,-100)
frames[1].scripts.OnMouseWheel(frames[1],1)
near(JNavDB.scale,1.1)
frames[1].scripts.OnDragStop(frames[1])
near(JNavDB.x,10)
near(JNavDB.y,12)
assert(lines[1].x>0)
near(lines[1].y,0)
facing=-math.pi/2
tick()
assert(lines[1].y>0)
near(lines[1].x,0)
facing=0
way("50 45 North")
tick()
assert(lines[1].y>0 and fonts[2].text:find("100"))
way("40 50 West")
tick()
assert(lines[1].x<0)
way("50 60 South")
tick()
assert(lines[1].y<0)
for _,s in ipairs({"#1452 101 37","#999999 12 34","#1452 1.2.3 4","#1452 12","#1452 -5 2","#1452 23 4x"}) do
    way(s)
    assert(fonts[1].text=="South")
end
way(" #1452 61.2, 37.2 Frost Saber ")
tick()
assert(fonts[1].text=="Frost Saber" and not lines[1].shown)
assert(not frames[2].shown and not frames[3].shown)
zone=1452
tick()
assert(lines[1].shown)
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
assert(not frames[2].shown and not frames[3].shown)
GearInsightForever=nil
local standalone={}
assert(loadfile("Display.lua"))("JNav",standalone)
assert(loadfile("JNav.lua"))("JNav",standalone)
SlashCmdList.JNAVWAY("#1452 61.2 37.2 霜刃长靴")
assert(standalone.frame.shown)
SlashCmdList.JNAV("stop")
assert(not standalone.frame.shown)
print("PASS")
