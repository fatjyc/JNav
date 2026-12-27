local _, ui = ...
local frame = CreateFrame("Frame", nil, UIParent)
frame:SetSize(250, 108)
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
local function position()
    frame:SetScale(JNavDB.scale or 1)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", (JNavDB.x or 0)/frame:GetScale(), (JNavDB.y or 190)/frame:GetScale())
end
frame:SetScript("OnMouseWheel", function(self, delta)
    JNavDB.scale = math.max(.6, math.min(2, self:GetScale()+delta*.1))
    position()
end)

local title = frame:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
title:SetPoint("BOTTOM",frame,"CENTER",0,30)
title:SetWidth(248)
local status = frame:CreateFontString(nil,"OVERLAY","GameFontHighlight")
status:SetPoint("TOP",frame,"CENTER",0,-30)
local lines = {}
for i=1,6 do
    local shadow = i>3
    local line = frame:CreateLine(nil,shadow and "BACKGROUND" or "ARTWORK")
    line:SetThickness(shadow and 11 or 7)
    if shadow then line:SetColorTexture(0,0,0,.8) else line:SetColorTexture(.2,1,.79,1) end
    lines[i]=line
end

-- 单位方向向量 (dx,dy) 与它的垂线组成箭头。
local function arrow(dx,dy)
    for i,line in ipairs(lines) do
        if dx then
            local side = (i-1)%3
            local back = side==0 and -21 or 4
            local offset = side==0 and 0 or (side==1 and 15 or -15)
            line:SetStartPoint("CENTER",frame,dx*back-dy*offset,dy*back+dx*offset)
            line:SetEndPoint("CENTER",frame,dx*21,dy*21)
            line:Show()
        else
            line:Hide()
        end
    end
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

local function worldMap(t)
    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local canvas = WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
    if not canvas then return end
    local id = WorldMapFrame:GetMapID()
    local pos = t.pos
    if id ~= t.zone then
        pos = nil
        if id and C_Map.GetMapPosFromWorldPos then
            local ok, mapID, projected = pcall(C_Map.GetMapPosFromWorldPos,t.continent,t.world,id)
            if ok and mapID==id then pos = projected end
        end
    end
    if not pos or pos.x<0 or pos.x>1 or pos.y<0 or pos.y>1 then
        if world then world:Hide() end
        return
    end
    if not world then world=pin(canvas) end
    world:ClearAllPoints()
    world:SetPoint("CENTER",canvas,"TOPLEFT",pos.x*canvas:GetWidth(),-pos.y*canvas:GetHeight())
    world:SetSize(24/canvas:GetScale(),24/canvas:GetScale())
    world:Show()
end

function ui.hide()
    frame:Hide()
    mini:Hide()
    if world then world:Hide() end
end
ui.hide()

function ui.show(t)
    JNavDB = JNavDB or {}
    position()
    title:SetText(t.title)
    status:SetText(t.name)
    arrow()
    frame:Show()
end

function ui.update(t,east,north)
    worldMap(t)
    local facing = GetPlayerFacing()
    if not east or not facing then
        arrow()
        mini:Hide()
        status:SetText(("%s  %.1f, %.1f"):format(t.name,t.pos.x*100,t.pos.y*100))
        return
    end
    local d = math.sqrt(east*east+north*north)
    status:SetText(("%.0f 码  ·  %s"):format(d,t.name))
    if d==0 then arrow() mini:Hide() return end
    local x,y = east/d,north/d
    local c,s = math.cos(facing),math.sin(facing)
    local dx,dy = x*c+y*s,y*c-x*s
    arrow(dx,dy)
    if GetCVar("rotateMinimap")=="1" then x,y=dx,dy end
    minimap(x,y,d)
end
ui.frame=frame
