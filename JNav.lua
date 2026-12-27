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
local target, index

local function stop()
    target, index = nil, nil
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
    if setTarget(map, point[1], point[2], title, i == #route and 5 or 10) then index=i end
end

local elapsed = 0
ui.frame:SetScript("OnUpdate", function(_,dt)
    elapsed = elapsed + dt
    if elapsed < .05 or not target then return end
    elapsed = 0
    local zone = C_Map.GetBestMapForUnit("player")
    local pos = zone and C_Map.GetPlayerMapPosition(zone,"player")
    local continent, player
    if pos then continent, player = C_Map.GetWorldPosFromMapPos(zone,pos) end
    if not player or continent ~= target.continent then
        ui.update(target)
        return
    end
    -- 魔兽世界坐标的 X 向北、Y 向西，单位为码。
    local east = player.y-target.world.y
    local north = target.world.x-player.x
    if east*east+north*north <= target.radius^2 and not UnitIsDeadOrGhost("player")
        and not UnitOnTaxi("player") and (not index or zone==map) then
        if index then
            navigate(index+1)
        else
            print("JNav 已到达："..target.title)
            stop()
        end
        return
    end
    ui.update(target,east,north)
end)

SLASH_JNAVWAY1 = "/way"
local function way(msg)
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
    setTarget(zone, x, y, label ~= "" and label or info.name)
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

SLASH_JNAV1 = "/jnav"
SlashCmdList.JNAV = function(msg)
    msg = msg:match("^%s*(.-)%s*$")
    if msg == "stop" then
        stop()
        print("JNav 已停止。")
    elseif msg == "" or msg == "辛萨罗祭坛" then
        navigate(1)
    elseif msg == "next" and index and index < #route then
        navigate(index + 1)
    elseif msg:match("^%d+$") and route[tonumber(msg)] then
        navigate(tonumber(msg))
    else
        print("JNav  /jnav 开始，/jnav 1-15 指定路标，/jnav next 下一点，/jnav stop 停止。")
    end
end
