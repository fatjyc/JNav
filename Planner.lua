local _, nav = ...
local names, discovered = {}, {}

-- Forever sometimes reports every node as discovered. Prefer this character's taxi window.
local function readMap()
    if not C_TaxiMap or not C_TaxiMap.GetTaxiNodesForMap then return end
    for _,map in ipairs({1414,1415}) do
        local ok,list = pcall(C_TaxiMap.GetTaxiNodesForMap,map)
        if ok and list then
            local hidden = false
            for _,v in ipairs(list) do
                if v.isUndiscovered then hidden=true end
            end
            for _,v in ipairs(list) do
                if v.nodeID then
                    names[v.nodeID]=v.name
                    if hidden and v.isUndiscovered~=nil then discovered[v.nodeID]=not v.isUndiscovered end
                end
            end
        end
    end
end

function nav.readTaxi()
    if not NumTaxiNodes then return end
    readMap()
    JNavFlights = JNavFlights or {}
    local scan = {}
    for i=1,NumTaxiNodes() do
        local name,kind=TaxiNodeName(i),TaxiNodeGetType(i)
        if name and (kind=="CURRENT" or kind=="REACHABLE" or kind=="UNREACHABLE") then
            scan[name]=true
        elseif name and kind=="DISTANT" and not scan[name] then
            scan[name]=false
        end
    end
    for id,n in pairs(nav.stations) do
        local learned=scan[names[id] or n[1]]
        if learned~=nil then JNavFlights[id]=learned end
    end
end

local function distance(a,b)
    local x,y=a.world.x-b.world.x,a.world.y-b.world.y
    return math.sqrt(x*x+y*y)
end

-- Shortest estimated travel time. Walking is a straight segment, never across continents.
function nav.plan(start,finish,team,known)
    if not team then
        local faction=UnitFactionGroup("player")
        team=faction=="Horde" and 2 or 1
        readMap()
    end
    local class=UnitClass and select(2,UnitClass("player"))
    local nodes,edges,byID={start,finish},{},{}
    local function add(c,x,y,name,id)
        local node={continent=c,world=CreateVector2D(x,y),name=name,id=id}
        nodes[#nodes+1]=node
        edges[node]={}
        return node
    end
    for id,n in pairs(nav.stations) do
        local learned
        if known then learned=known[id]
        else
            learned=JNavFlights and JNavFlights[id]
            if learned==nil then learned=discovered[id] end
        end
        if (n[5]==team or n[5]==3) and (not n[6] or n[6]==class) and learned~=false then
            local node=add(n[2],n[3],n[4],names[id] or n[1],id)
            node.uncertain=learned==nil
            byID[id]=node
        end
    end
    for _,e in ipairs(nav.flights) do
        local a,b=byID[e[1]],byID[e[2]]
        if a and b then edges[a][b]={"flight",e[3]/32+6} end
    end
    for _,e in ipairs(nav.crossings) do
        if e[1]==team or e[1]==3 then
            local a,b=add(unpack(e[3])),add(unpack(e[4]))
            edges[a][b]={e[2],155}
            edges[b][a]=edges[a][b]
        end
    end
    local cost,prev,done,mode={[start]=0},{},{},{}
    while true do
        local a
        for _,v in ipairs(nodes) do
            if not done[v] and cost[v] and (not a or cost[v]<cost[a]) then a=v end
        end
        if not a or a==finish then break end
        done[a]=true
        for _,b in ipairs(nodes) do
            if not done[b] then
                local walk=a.continent==b.continent and distance(a,b)/10 or math.huge
                local edge=edges[a] and edges[a][b]
                local how,seconds="walk",walk
                if edge then
                    local t=edge[2]
                    if edge[1]=="flight" and mode[a]~="flight" then t=t+24 end
                    if t<walk then how,seconds=edge[1],t end
                end
                if cost[a]+seconds+.001 < (cost[b] or math.huge) then
                    cost[b],prev[b],mode[b]=cost[a]+seconds,a,how
                end
            end
        end
    end
    local path,b={},finish
    while b and b~=start do
        b.mode=mode[b] or "walk"
        table.insert(path,1,b)
        b=prev[b]
    end
    -- A connecting flight is selected by its final destination in the taxi window.
    for i=#path-1,1,-1 do
        if path[i].mode=="flight" and path[i+1].mode=="flight" then
            path[i+1].uncertain=path[i+1].uncertain or path[i].uncertain
            table.remove(path,i)
        end
    end
    -- Walking via an intermediate point cannot shorten a straight segment.
    for i=#path-1,1,-1 do
        if path[i].mode=="walk" and path[i+1].mode=="walk" then table.remove(path,i) end
    end
    return path
end
