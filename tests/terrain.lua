function runTerrain(ns,run,way,tick,frames,fonts,lines,move,open)
    local queue={}
    C_Timer={After=function(sec,fn) if sec==0 then queue[#queue+1]=fn end end}
    function geterrorhandler() return error end
    local function drain()
        local n=0
        while #queue>0 do
            table.remove(queue,1)()
            n=n+1
            assert(n<10000)
        end
        return n
    end
    assert(ns.Path and ns.Path.HasData(1) and ns.Path.HasData(0))
    assert(not ShortestPathForeverPathData)
    C_Map.GetWorldPosFromMapPos=function(map,p)
        return 1,CreateVector2D(8000-p.y*8000,-p.x*8000)
    end
    local player
    C_Map.GetPlayerMapPosition=function()
        local p=player
        return CreateVector2D(-p.y/8000,1-p.x/8000)
    end
    local function go(x,y) player={x=x,y=y} end
    go(1677.6,-4315.7)
    move(1452,.5,.5)
    run("everlook")
    tick()
    assert(#queue>0,"no asynchronous terrain request")
    local slices=drain()
    tick()
    local walk=assert(ns.walk.active)
    assert(walk.length>11500 and walk.length<12100 and #walk.points>700)
    assert(walk.points[#walk.points].x==6813.1)
    print("Everlook",walk.length,#walk.points,slices,fonts[2].text)
    assert(lines[1].shown and lines[8].shown)
    if exportRoute then exportRoute(walk.points) end
    for i,p in ipairs(walk.points) do
        local a=walk.points[math.max(1,i-1)]
        local steps=math.max(1,math.ceil(math.sqrt((p.x-a.x)^2+(p.y-a.y)^2)/5))
        for k=1,steps do
            go(a.x+(p.x-a.x)*k/steps,a.y+(p.y-a.y)*k/steps)
            tick()
        end
        assert(#queue==0,"unexpected replan at "..i)
        if i<#walk.points-3 then assert(frames[1].shown and walk.cursor>=i-2,("point %d cursor %d pos %.1f %.1f"):format(i,walk.cursor,p.x,p.y)) end
    end
    assert(not frames[1].shown,"did not arrive")
    go(1677.6,-4315.7)
    run("settings")
    local roads=JNavRoads
    assert(roads:GetChecked())
    roads:SetChecked(false)
    roads.scripts.OnClick(roads)
    run("everlook")
    tick()
    drain()
    tick()
    local short=ns.walk.active
    print("Terrain only",short.length)
    assert(short.length>11000 and short.length<11400)
    go(6205.9,-1949.6)
    GetTime=function() return 20 end
    tick()
    assert(ns.walk.active~=short and #queue>0)
    drain()
    tick()
    assert(ns.walk.active.length<4000 and ns.walk.active.length>3400)
    print("Rerouted",ns.walk.active.length)
    roads:SetChecked(true)
    roads.scripts.OnClick(roads)
    run("stop")
    go(1677.6,-4315.7)
    run("everlook")
    tick()
    run("stop")
    drain()
    assert(not frames[1].shown and not ns.walk.active)
    way("#1452 57.63875 14.83625 Everlook")
    tick()
    print("Transport:",fonts[1].text,fonts[3].text)
    assert(fonts[1].text:find("飞往") and fonts[1].text:find("Everlook"))
    run("stop")
    drain()
    -- GearInsight: Zannok, Silithus. The crater rim separates Freewind from this vendor.
    local convert=C_Map.GetWorldPosFromMapPos
    C_Map.GetWorldPosFromMapPos=function(map,p)
        if map==1451 then return 1,CreateVector2D(-5958.33-2322.22*p.y,2537.5-3483.33*p.x) end
        return convert(map,p)
    end
    local function silithus()
        go(-1197.2,29.7)
        way("#1451 82.0 17.7 重型蝎壳头盔")
        tick()
        local framesUsed=drain()
        tick()
        print("Silithus",fonts[1].text,framesUsed)
    end
    JNavFlights={[22]=true,[30]=true,[40]=true,[79]=true,[72]=false}
    silithus()
    assert(fonts[1].text:find("Marshal"))
    JNavFlights[79]=false
    silithus()
    assert(fonts[1].text:find("Gadgetzan"))
    JNavFlights[79],JNavFlights[72],JNavFlights[42]=true,true,true
    silithus()
    assert(fonts[1].text:find("Marshal"))
    JNavFlights=nil
    silithus()
    assert(fonts[1].text:find("Marshal") and fonts[3].text:find("确认"))
    way("#1451 82.0 17.7 重型蝎壳头盔")
    tick()
    assert(#queue>0)
    open()["暂停导航"].click()
    drain()
    tick()
    assert(fonts[1].text=="导航已暂停" and #queue==0)
    open()["恢复导航"].click()
    tick()
    assert(#queue>0)
    open()["停止导航"].click()
    drain()
    assert(not frames[1].shown)
    way("#1451 82.0 17.7 重型蝎壳头盔")
    tick()
    assert(#queue>0)
    run("everlook")
    drain()
    assert(fonts[1].text=="永望镇飞行点")
    run("stop")
    print("TERRAIN PASS")
end
