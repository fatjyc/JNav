local _, ui = ...
local frame = CreateFrame("Frame", nil, UIParent)
frame:SetSize(250, 132)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:EnableMouseWheel(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x,y = self:GetCenter()
    local cx,cy = UIParent:GetCenter()
    JNavDB.x, JNavDB.y = x*self:GetScale()-cx, y*self:GetScale()-cy
end)
function ui.position()
    frame:SetScale(JNavDB.scale or 1)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", (JNavDB.x or 0)/frame:GetScale(), (JNavDB.y or 190)/frame:GetScale())
end
frame:SetScript("OnMouseWheel", function(self, delta)
    if IsShiftKeyDown() then
        ui.setAlpha(math.max(10, math.min(100, (JNavDB.alpha or 100)+delta*10)))
        return
    end
    JNavDB.scale = math.max(.6, math.min(2, self:GetScale()+delta*.1))
    ui.position()
    if ui.refreshSettings then ui.refreshSettings() end
end)

local title = frame:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
title:SetPoint("TOP",frame,"CENTER",0,-4)
title:SetWidth(280)
local status = frame:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
status:SetTextColor(1,.72,.16)
local detail = frame:CreateFontString(nil,"OVERLAY","GameFontHighlight")
detail:SetPoint("TOP",title,"BOTTOM",0,-2)
detail:SetWidth(280)
local gem = frame:CreateTexture(nil,"ARTWORK")
gem:SetTexture("Interface\\AddOns\\JNav\\Emerald.tga")
gem:SetSize(62,62)
gem:SetPoint("CENTER",frame,"CENTER",0,30)
function ui.setAlpha(percent)
    JNavDB = JNavDB or {}
    JNavDB.alpha = percent
    gem:SetAlpha(percent/100)
    if ui.refreshSettings then ui.refreshSettings() end
end

local lastBand
function ui.tint(icon,distance)
    local band = (JNavDB.distanceColor==false or distance<=50) and "near" or (distance<=200 and "mid" or "far")
    if icon==gem then
        if band==lastBand then return end
        lastBand=band
    end
    -- 先去掉翡翠底色再着色，近距离恢复原贴图。
    icon:SetDesaturated(band~="near")
    if band=="far" then
        icon:SetVertexColor(.38,.78,1)
    elseif band=="mid" then
        icon:SetVertexColor(1,.78,.18)
    else
        icon:SetVertexColor(1,1,1)
    end
end

local angle
local function arrow(dx,dy)
    if not dx then
        gem:Hide()
        angle=nil
        return
    end
    local desired=math.atan2(-dx,dy)
    if angle then
        local delta=math.atan2(math.sin(desired-angle),math.cos(desired-angle))
        desired=angle+delta*.8
    end
    angle=desired
    gem:SetRotation(angle)
    gem:Show()
end

local function pin(parent)
    local holder = CreateFrame("Frame",nil,parent)
    holder:SetFrameLevel(parent:GetFrameLevel()+100)
    local icon = holder:CreateTexture(nil,"OVERLAY")
    icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_4")
    icon:SetAllPoints(holder)
    holder:SetSize(18,18)
    holder:Hide()
    return holder
end
local mini = pin(Minimap)
local world
local indoor = {300,240,180,120,80,50}
local outdoor = {1400/3,400,1000/3,800/3,200,400/3}
local function minimap(dx,dy,distance)
    local zoom = Minimap:GetZoom()
    local sizes = tonumber(GetCVar("minimapZoom"))==zoom and outdoor or indoor
    local width = Minimap:GetWidth()
    local radius = math.min(width/2-9, distance*width/(sizes[zoom+1] or 400))
    mini:ClearAllPoints()
    mini:SetPoint("CENTER",Minimap,"CENTER",dx*radius,dy*radius)
    mini:Show()
end

local segments={}
local overlay
local function hideRoute()
    for _,line in pairs(segments) do line:Hide() end
end

-- Clip world-space legs at the current map boundaries before drawing.
local function drawRoute(canvas,id,origin,path)
    hideRoute()
    if not origin or not path then return end
    local ok,c,tl=pcall(C_Map.GetWorldPosFromMapPos,id,CreateVector2D(0,0))
    local valid,_,br=pcall(C_Map.GetWorldPosFromMapPos,id,CreateVector2D(1,1))
    if not ok or not valid or not tl or not br or tl.y==br.y or tl.x==br.x then return end
    local function xy(point)
        return (point.world.y-tl.y)/(br.y-tl.y),(point.world.x-tl.x)/(br.x-tl.x)
    end
    local a=origin
    for i,b in ipairs(path) do
        if a.continent==c and b.continent==c then
            local x,y=xy(a)
            local u,v=xy(b)
            local dx,dy=u-x,v-y
            local lo,hi=0,1
            local function clip(start,d)
                if d==0 then
                    if start<0 or start>1 then hi=-1 end
                    return
                end
                local t1,t2=-start/d,(1-start)/d
                lo=math.max(lo,math.min(t1,t2))
                hi=math.min(hi,math.max(t1,t2))
            end
            clip(x,dx)
            clip(y,dy)
            if hi>lo and (dx~=0 or dy~=0) then
                local line=segments[i] or overlay:CreateLine(nil,"BACKGROUND")
                segments[i]=line
                local w,h=canvas:GetWidth(),-canvas:GetHeight()
                line:SetStartPoint("TOPLEFT",canvas,(x+lo*dx)*w,(y+lo*dy)*h)
                line:SetEndPoint("TOPLEFT",canvas,(x+hi*dx)*w,(y+hi*dy)*h)
                line:SetThickness(3/canvas:GetScale())
                if b.mode=="walk" then line:SetColorTexture(.1,1,.6,.9)
                else line:SetColorTexture(1,.72,.1,.9) end
                line:Show()
            end
        end
        a=b
    end
end

local function worldMap(t,origin,path)
    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local canvas = WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
    if not canvas then return end
    local id = WorldMapFrame:GetMapID()
    if not id then return end
    if not world then
        world=pin(canvas)
        overlay=CreateFrame("Frame",nil,canvas)
        overlay:SetAllPoints(canvas)
        overlay:SetFrameLevel(canvas:GetFrameLevel()+99)
    end
    drawRoute(canvas,id,origin,path)
    local pos = t.pos
    if id ~= t.zone then
        pos = nil
        if C_Map.GetMapPosFromWorldPos then
            local ok, mapID, projected = pcall(C_Map.GetMapPosFromWorldPos,t.continent,t.world,id)
            if ok and mapID==id then pos = projected end
        end
    end
    if not pos or pos.x<0 or pos.x>1 or pos.y<0 or pos.y>1 then
        if world then world:Hide() end
        return
    end
    world:ClearAllPoints()
    world:SetPoint("CENTER",canvas,"TOPLEFT",pos.x*canvas:GetWidth(),-pos.y*canvas:GetHeight())
    world:SetSize(24/canvas:GetScale(),24/canvas:GetScale())
    world:Show()
end

function ui.hide()
    hideRoute()
    frame:Hide()
    mini:Hide()
    if world then world:Hide() end
end
ui.hide()

function ui.show(t)
    JNavDB = JNavDB or {}
    gem:SetAlpha((JNavDB.alpha or 100)/100)
    ui.position()
    title:SetText(t.title)
    detail:SetText(t.detail or "")
    status:ClearAllPoints()
    status:SetPoint("TOP",t.detail and detail or title,"BOTTOM",0,-3)
    status:SetText("")
    arrow()
    frame:Show()
end

function ui.update(t,east,north,origin,path)
    worldMap(t,origin,path)
    local facing = GetPlayerFacing()
    if not east or not facing then
        arrow()
        mini:Hide()
        if t.pos then status:SetText(("%s  %.1f, %.1f"):format(t.name,t.pos.x*100,t.pos.y*100))
        else status:SetText(t.mode=="boat" and "乘船换乘" or (t.mode=="zeppelin" and "飞艇换乘" or "等待定位")) end
        return
    end
    local d = math.sqrt(east*east+north*north)
    ui.tint(gem,d)
    local speed,run=GetUnitSpeed("player")
    if t.mode=="flight" and not UnitOnTaxi("player") then
        status:SetText("请选择航点")
    elseif t.mode=="boat" or t.mode=="zeppelin" then
        status:SetText(("%.0f 码 · 等待靠岸"):format(d))
    else
        local rate=speed and speed>0 and speed or (run and run>0 and run or 7)
        if t.mode=="flight" and rate<15 then rate=32 end
        local seconds=math.ceil(d/rate)
        status:SetText(("%.0f 码   约 %d:%02d"):format(d,math.floor(seconds/60),seconds%60))
    end
    if d==0 then arrow() mini:Hide() return end
    local x,y = east/d,north/d
    local c,s = math.cos(facing),math.sin(facing)
    local dx,dy = x*c+y*s,y*c-x*s
    arrow(dx,dy)
    if GetCVar("rotateMinimap")=="1" then x,y=dx,dy end
    minimap(x,y,d)
end
ui.frame=frame
