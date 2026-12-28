local map = 1425
-- 辛特兰：任务 2770 的路线，补上任务 4787 共用的转弯点。
local route = {
    {66.67,66.75,"入口上楼"},
    {66.63,68.83,"向东转"},
    {67.91,69.04,"上楼"},
    {67.78,70.69,"向西北折返"},
    {65.07,68.93,"上楼"},
    {63.77,70.68,"向东南折返"},
    {65.39,72.99,"沿路向东"},
    {67.16,73.31,"上楼"},
    {67.15,75.46,"向西折返"},
    {64.54,74.99,"沿路向西北"},
    {62.17,71.38,"上楼"},
    {59.92,70.16,"继续上楼"},
    {58.68,70.28,"向南转"},
    {59.16,74.13,"向南找祭坛"},
    {59.64,77.90,"辛萨罗祭坛"},
}
local _, ui = ...
local walk = ui.walk
local target, index, path, destination
local paused, goal
local function remember(point)
    goal=point
    local history=JNavDB.history or {}
    JNavDB.history=history
    for i,old in ipairs(history) do
        if old.zone==point.zone and old.x==point.x and old.y==point.y then
            table.remove(history,i)
            break
        end
    end
    table.insert(history,1,point)
    if #history>10 then table.remove(history) end
end
local cancelComparison
local function cancelLanding()
    if cancelComparison then cancelComparison() end
    cancelComparison=nil
end

local function stop()
    paused,goal=nil,nil
    cancelLanding()
    walk.clear()
    target, index, path, destination = nil, nil, nil, nil
    ui.hide()
end

local function setTarget(zone, x, y, title, radius)
    local info = C_Map.GetMapInfo(zone)
    local pos = CreateVector2D(x/100,y/100)
    local continent, world = C_Map.GetWorldPosFromMapPos(zone,pos)
    if not info or not world then
        print("JNav 无法定位这张地图。")
        return false
    end
    stop()
    target = {zone=zone, pos=pos, name=info.name, title=title,
              continent=continent, world=world, radius=radius or 5}
    destination = target
    ui.show(target)
    print(("JNav %s  %.2f, %.2f"):format(title, x, y))
    return true
end

local function navigate(i)
    if i > #route then
        stop()
        print("JNav 已到祭坛，请在断牙长者旁右键神圣之槌。")
        return
    end
    local point = route[i]
    local title = ("[%d/%d] %s"):format(i, #route, point[3])
    if not setTarget(map, point[1], point[2], title, i == #route and 5 or 10) then return end
    index=i
    local last=route[#route]
    remember({zone=map,x=last[1],y=last[2],title=last[3],altar=true})
    target.mode="walk"
    target.trail={{continent=target.continent,world=target.world,mode="walk"}}
    for k=i+1,#route do
        local c,w=C_Map.GetWorldPosFromMapPos(map,CreateVector2D(route[k][1]/100,route[k][2]/100))
        if w then table.insert(target.trail,{continent=c,world=w,mode="walk"}) end
    end
end

local actions = {flight="飞往",boat="乘船前往",zeppelin="乘飞艇前往"}
local function selectLeg()
    walk.clear()
    target=path[1]
    if target~=destination then
        local nextStop=path[2]
        target.detail=destination.title
        if target.mode=="walk" then
            local kind=nextStop.mode
            local place=kind=="flight" and "飞行管理员" or (kind=="boat" and "码头" or "飞艇塔")
            target.title="前往"..place.." · "..target.name
            target.detail=actions[kind].." "..nextStop.name
            if kind=="flight" and (target.uncertain or nextStop.uncertain) then
                target.detail=target.detail.."（待确认）"
            end
        else
            target.title=actions[target.mode].." "..target.name
            if target.mode=="flight" and target.uncertain then target.detail="确认航点 · "..destination.title end
        end
    else
        target.detail=target.name~=target.title and target.name or nil
    end
    ui.show(target)
end

local function advance()
    table.remove(path,1)
    selectLeg()
end

ui.frame:RegisterEvent("TAXIMAP_OPENED")
ui.frame:SetScript("OnEvent",function()
    ui.readTaxi()
    if destination and not paused and not index and not destination.walkOnly and not destination.direct then
        cancelLanding()
        path=nil
    end
end)

local elapsed = 0
ui.frame:SetScript("OnUpdate", function(_,dt)
    elapsed = elapsed + dt
    if elapsed < .05 or not target or paused then return end
    elapsed = 0
    local zone = C_Map.GetBestMapForUnit("player")
    local pos = zone and C_Map.GetPlayerMapPosition(zone,"player")
    local continent, player
    if pos then continent, player = C_Map.GetWorldPosFromMapPos(zone,pos) end
    if not player then
        ui.update(target)
        return
    end
    local origin={continent=continent,world=player}
    local riding=UnitOnTaxi("player")
    if riding and cancelComparison then
        cancelLanding()
        target=destination
        ui.show(target)
    end
    if not index and not path and not riding and not cancelComparison then
        local proposed,edges
        if destination.walkOnly then proposed={destination}
        else proposed,edges=ui.plan(origin,destination) end
        local function accept()
            cancelComparison=nil
            path=proposed
            selectLeg()
        end
        if edges then cancelComparison=ui.compareLandings(proposed,edges,accept) end
        if not cancelComparison then accept() end
    end
    if cancelComparison then
        ui.update(destination,nil,nil,nil,nil,"正在比较落地后的步行路线")
        return
    end
    if path and #path>1 and not UnitIsDeadOrGhost("player") then
        if target.mode=="walk" and ((riding and path[2].mode=="flight")
            or (continent~=target.continent and continent==path[2].continent)) then
            advance()
        end
    end
    if continent ~= target.continent then
        ui.update(target,nil,nil,origin,path)
        return
    end
    -- 魔兽世界坐标的 X 向北、Y 向西，单位为码。
    local east = player.y-target.world.y
    local north = target.world.x-player.x
    local radius=target.radius or (target.id and (target.mode=="flight" and 60 or 12) or 55)
    if east*east+north*north <= radius^2 and not UnitIsDeadOrGhost("player")
        and not riding and (not index or zone==map) then
        if index then
            navigate(index+1)
        elseif path and #path>1 then
            advance()
        else
            print("JNav 已到达："..target.title)
            stop()
        end
        return
    end
    local remaining,trail,message
    if path and target.mode=="walk" and not destination.direct and not riding
        and not UnitIsDeadOrGhost("player") and (walk.active or east*east+north*north>40^2) then
        local point
        point,remaining,trail,message=walk.guide(origin,target,path)
        if point then
            east,north=player.y-point.y,point.x-player.x
        end
    end
    ui.update(target,east,north,origin,trail or path or target.trail,remaining,message)
end)

SLASH_JNAVWAY1 = "/way"
local function way(msg,walkOnly)
    msg = msg:match("^%s*(.-)%s*$")
    local id, coords = msg:match("^#(%d+)%s+(.+)$")
    local zone = tonumber(id) or C_Map.GetBestMapForUnit("player")
    local x, y, label = (coords or msg):match("^(%d+%.?%d*)[,%s]+(%d+%.?%d*)(.*)$")
    x, y = tonumber(x), tonumber(y)
    if not x or not y or x > 100 or y > 100 or label:match("^%S") then
        print("JNav 用法：/way #1452 61.2 37.2 霜刃长靴，当前地图可省略 #编号。")
        return
    end
    local info = zone and zone <= 2147483647 and C_Map.GetMapInfo(zone)
    if not info then
        print("JNav 无法识别地图，请检查地图编号。")
        return
    end
    label = label:match("^%s*(.*)$")
    if not setTarget(zone, x, y, label ~= "" and label or info.name) then return end
    remember({zone=zone,x=x,y=y,title=destination.title})
    if walkOnly==true then
        destination.walkOnly=true
        destination.mode="walk"
    end
end
SlashCmdList.JNAVWAY = way

-- GearInsight 直接调用自己的 Print，不经过聊天事件过滤器。
local gi = GearInsightForever
if gi and gi.Print then
    local original = gi.Print
    local links = {}
    gi.Print = function(msg)
        if type(msg) == "string" and msg:match("^/way #%d+ [%d.]+ [%d.]+ ") and not msg:find("|", 1, true) then
            local key = "addon:JNav:" .. (#links + 1)
            links[#links + 1] = msg:sub(6)
            msg = "|cff66ccff|H" .. key .. "|h[" .. msg .. " · 点击导航]|h|r"
        end
        return original(msg)
    end

    -- 同一次点击可能同时触发事件和旧版钩子。
    local lastLink, lastTime
    local function click(link)
        if type(link) ~= "string" then return end
        local id = link:match("^addon:JNav:(%d+)$")
        local command = id and links[tonumber(id)]
        if not command then return end
        local now = GetTime()
        if link == lastLink and now - lastTime < 0.3 then return end
        lastLink, lastTime = link, now
        way(command)
    end
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("SetItemRef", function(_, link) click(link) end, links)
    end
    if SetItemRef then hooksecurefunc("SetItemRef", click) end
end

local function mode()
    if index then return "altar" end
    if destination.direct then return "direct" end
    return destination.walkOnly and "walk" or "smart"
end

local function replan(kind)
    if not destination then return end
    if kind=="altar" then navigate(index) return end
    if index then
        local point=goal
        if not setTarget(point.zone,point.x,point.y,point.title) then return end
        remember({zone=point.zone,x=point.x,y=point.y,title=point.title})
    end
    cancelLanding()
    walk.clear()
    paused,path=nil,nil
    destination.direct=kind=="direct"
    destination.walkOnly=kind=="walk"
    destination.mode="walk"
    target=destination
    if destination.direct then path={destination} end
    ui.hide()
    ui.show(target)
end

function ui.setRoads(enabled)
    JNavDB.preferRoads=enabled
    if destination and not paused and not index and not destination.direct then replan(mode()) end
    if ui.refreshSettings then ui.refreshSettings() end
end

local function togglePause()
    if not destination then return end
    paused=not paused
    if paused then
        cancelLanding()
        walk.clear()
        ui.hide()
        ui.show({title="导航已暂停",detail="右键恢复 · "..destination.title})
    else
        ui.show(target)
    end
end

local function copyPoint(point)
    StaticPopupDialogs.JNAV_COPY={
        text="按 Ctrl+C 复制目的地坐标",button1=CLOSE,hasEditBox=true,
        timeout=0,whileDead=true,hideOnEscape=true,
        OnShow=function(self,data)
            local edit=self.EditBox or self.editBox
            edit:SetText(data or self.data)
            edit:SetFocus()
            edit:HighlightText()
        end,
    }
    StaticPopup_Show("JNAV_COPY",nil,nil,("/way #%d %.2f %.2f %s"):format(point.zone,point.x,point.y,point.title))
end

local function openMenu()
    JNavDB=JNavDB or {}
    MenuUtil.CreateContextMenu(target and ui.frame or UIParent,function(_,root)
        root:CreateTitle("JNav 导航")
        if destination then
            local point=goal
            if point then
                root:CreateButton("在地图上查看目的地",function() ui.viewDestination(point) end)
                root:CreateButton("复制目的地坐标",function() copyPoint(point) end)
            end
            root:CreateButton("重新规划路线",function()
                if destination then replan(mode()) end
            end):SetEnabled(not paused)
            local modes=root:CreateButton("导航模式")
            modes:SetEnabled(not paused)
            for _,item in ipairs({{"智能导航","smart"},{"仅步行","walk"},{"直线导航","direct"}}) do
                local kind=item[2]
                modes:CreateRadio(item[1],function() return destination and mode()==kind end,function() replan(kind) end)
            end
            root:CreateCheckbox("优先沿道路行走",function() return JNavDB.preferRoads~=false end,
                function() ui.setRoads(JNavDB.preferRoads==false) end)
            root:CreateDivider()
            local canSkip=(index and index<#route) or (path and #path>1)
            root:CreateButton("跳过当前路标",function() SlashCmdList.JNAV("next") end):SetEnabled(not paused and not not canSkip)
            root:CreateButton(paused and "恢复导航" or "暂停导航",togglePause)
            root:CreateButton("停止导航",stop)
            root:CreateDivider()
        end
        root:CreateCheckbox("锁定箭头位置",function() return JNavDB.locked==true end,
            function() JNavDB.locked=not JNavDB.locked end)
        local recent=root:CreateButton("导航历史")
        local history=JNavDB.history or {}
        recent:SetEnabled(#history>0)
        for _,entry in ipairs(history) do
            local info=C_Map.GetMapInfo(entry.zone)
            local label=("%s · %s (%.1f, %.1f)"):format(entry.title,info and info.name or entry.zone,entry.x,entry.y)
            recent:CreateButton(label,function()
                if entry.altar then navigate(1)
                elseif setTarget(entry.zone,entry.x,entry.y,entry.title) then remember(entry) end
            end)
        end
        root:CreateButton("插件设置",ui.openSettings)
    end)
end

ui.frame:SetScript("OnMouseUp",function(_,button)
    if button=="RightButton" then openMenu() end
end)

SLASH_JNAV1 = "/jnav"
SlashCmdList.JNAV = function(msg)
    msg = msg:match("^%s*(.-)%s*$")
    if msg=="everlook" or msg=="永望镇" then
        local station=ui.stations[UnitFactionGroup("player")=="Horde" and 53 or 52]
        stop()
        destination={continent=station[2],world=CreateVector2D(station[3],station[4]),
            title="永望镇飞行点",name="冬泉谷",mode="walk",radius=8,walkOnly=true}
        target=destination
        ui.show(target)
        local id,pos=C_Map.GetMapPosFromWorldPos(station[2],destination.world,1452)
        if id==1452 and pos then
            remember({zone=id,x=pos.x*100,y=pos.y*100,title=destination.title})
        end
    elseif msg=="menu" or msg=="菜单" then
        openMenu()
    elseif msg:match("^walk%s") then
        way(msg:sub(6),true)
    elseif msg == "settings" or msg == "设置" then
        ui.openSettings()
    elseif msg == "alpha" or msg:match("^alpha%s") then
        local percent=tonumber(msg:match("^alpha%s+(%d+)$"))
        if percent and percent>=10 and percent<=100 then
            ui.setAlpha(percent)
        end
        print(("JNav 箭头不透明度 %d%%，输入 /jnav alpha 10-100 调整。"):format(JNavDB and JNavDB.alpha or 100))
    elseif msg == "stop" then
        stop()
        print("JNav 已停止。")
    elseif msg == "" or msg == "辛萨罗祭坛" then
        navigate(1)
    elseif msg == "next" and not paused and path and #path>1 then
        advance()
    elseif msg == "direct" and destination then
        replan("direct")
    elseif msg == "next" and not paused and index and index < #route then
        navigate(index + 1)
    elseif msg:match("^%d+$") and route[tonumber(msg)] then
        navigate(tonumber(msg))
    else
        print("JNav  /jnav 开始，/jnav 1-15 指定路标，/jnav next 下一点，/jnav direct 直达，/jnav settings 设置，/jnav alpha 不透明度，/jnav stop 停止。")
    end
end
