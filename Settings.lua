local _, ui = ...
local panel = CreateFrame("Frame","JNavSettings",UIParent)
panel:Hide()

local function label(text,x,y,font)
    local s=panel:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    s:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y)
    s:SetText(text)
    return s
end

local syncing=false
local function slider(name,text,y,minimum,maximum,change)
    label(text,24,y,"GameFontNormal")
    local value=label("",440,y)
    local bar=CreateFrame("Slider",name,panel)
    bar:SetPoint("TOPLEFT",panel,"TOPLEFT",156,-y+4)
    bar:SetSize(260,22)
    bar:SetOrientation("HORIZONTAL")
    bar:SetMinMaxValues(minimum,maximum)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    local track=bar:CreateTexture(nil,"BACKGROUND")
    track:SetPoint("CENTER",bar,"CENTER",0,0)
    track:SetSize(248,4)
    track:SetColorTexture(.55,.44,.27,1)
    bar:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    bar:GetThumbTexture():SetSize(28,28)
    bar:SetScript("OnValueChanged",function(_,v)
        if not syncing then change(math.floor(v+.5)) end
    end)
    return function(v)
        bar:SetValue(v)
        value:SetText(v.."%")
    end
end

local function build()
    label("JNav   导航箭头",24,18,"GameFontNormalLarge")
    label("预览随设置更新，修改自动保存。",24,48)
    local previews={}
    local distances={300,100,25}
    for i,text in ipairs({"远处 · 300 码","中段 · 100 码","附近 · 25 码"}) do
        local icon=panel:CreateTexture(nil,"ARTWORK")
        icon:SetTexture("Interface\\AddOns\\JNav\\Emerald.tga")
        icon:SetPoint("CENTER",panel,"TOPLEFT",104+(i-1)*158,-140)
        previews[i]=icon
        local caption=label(text,30+(i-1)*158,211)
        caption:SetWidth(148)
        caption:SetJustifyH("CENTER")
    end
    local alpha=slider("JNavAlpha","箭头不透明度",262,10,100,ui.setAlpha)
    local scale=slider("JNavScale","导航大小",308,60,200,function(v)
        JNavDB.scale=v/100
        ui.position()
        ui.refreshSettings()
    end)
    local color=CreateFrame("CheckButton","JNavDistance",panel,"UICheckButtonTemplate")
    color:SetPoint("TOPLEFT",panel,"TOPLEFT",19,-343)
    label("按当前路标距离变色，关闭后固定为翡翠绿",56,352)
    color:SetScript("OnClick",function(self)
        JNavDB.distanceColor=not not self:GetChecked()
        ui.refreshSettings()
    end)
    local reset=CreateFrame("Button","JNavReset",panel,"UIPanelButtonTemplate")
    reset:SetSize(142,26)
    reset:SetText("重置箭头位置")
    reset:SetPoint("TOPLEFT",panel,"TOPLEFT",22,-393)
    reset:SetScript("OnClick",function()
        JNavDB.x,JNavDB.y=nil,nil
        ui.position()
    end)
    label("导航时左键拖动箭头，右键打开此页。",180,400)
    label("滚轮调整大小，Shift + 滚轮调整不透明度。",24,442)
    local roads=CreateFrame("CheckButton","JNavRoads",panel,"UICheckButtonTemplate")
    roads:SetPoint("TOPLEFT",panel,"TOPLEFT",19,-470)
    label("步行优先走道路，关闭后仍按可通行地形绕山",56,479)
    roads:SetScript("OnClick",function(self)
        JNavDB.preferRoads=not not self:GetChecked()
        ui.walk.clear()
    end)

    function ui.refreshSettings()
        if syncing or not panel:IsShown() then return end
        syncing=true
        local opacity=JNavDB.alpha or 100
        local size=JNavDB.scale or 1
        alpha(opacity)
        scale(math.floor(size*100+.5))
        color:SetChecked(JNavDB.distanceColor~=false)
        roads:SetChecked(JNavDB.preferRoads~=false)
        for i,icon in ipairs(previews) do
            icon:SetSize(62*size,62*size)
            icon:SetAlpha(opacity/100)
            ui.tint(icon,distances[i])
        end
        syncing=false
    end
end

panel:SetScript("OnShow",function()
    JNavDB=JNavDB or {}
    if not ui.refreshSettings then build() end
    ui.refreshSettings()
end)
local category=Settings.RegisterCanvasLayoutCategory(panel,"JNav")
Settings.RegisterAddOnCategory(category)
function ui.openSettings()
    Settings.OpenToCategory(category:GetID())
end
ui.frame:SetScript("OnMouseUp",function(_,button)
    if button=="RightButton" then ui.openSettings() end
end)
