local _, nav = ...
local Path = nav.Path
local walk = {}
nav.walk = walk

-- Penalize off-road travel without forbidding short approaches to a destination.
local roads = {
    key="JNav-roads", roads=true, roadFactor=1.5,
    Point=function() return 1 end,
    Charged=function() return false end,
    Near=function() return false end,
}

function walk.preferences()
    return JNavDB.preferRoads~=false and roads or nil
end

local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end

function walk.clear()
    if walk.active and walk.active.job then Path.Cancel(walk.active.job) end
    walk.active=nil
end

local function request(origin,target)
    walk.clear()
    local w={points=nil, cursor=2, started=GetTime()}
    walk.active=w
    local a,b=origin.world,target.world
    w.job=Path.Find(origin.continent,{x=a.x,y=a.y},{x=b.x,y=b.y},function(points,reason)
        if walk.active~=w then return end
        w.job=nil
        if not points or #points<2 or distance(points[#points],b)>12 then
            w.failed=true
            print("JNav 未找到可通行路线，仅显示直线方向。")
            return
        end
        local left={[#points]=0}
        for i=#points-1,1,-1 do
            left[i]=left[i+1]+distance(points[i],points[i+1])
        end
        w.points,w.left,w.length=points,left,left[1]
    end,false,walk.preferences())
    return w
end

-- Project onto the nearby part of the path, not a later bend on the other side of a ridge.
local function locate(w,p)
    local pts,left=w.points,w.left
    local best,remaining,index=math.huge
    local horizon=w.located and 65 or 300
    for i=w.cursor,#pts do
        local a,b=pts[i-1],pts[i]
        local dx,dy=b.x-a.x,b.y-a.y
        local l2=dx*dx+dy*dy
        local t=l2==0 and 1 or math.max(0,math.min(1,((p.x-a.x)*dx+(p.y-a.y)*dy)/l2))
        local d=math.sqrt((p.x-a.x-t*dx)^2+(p.y-a.y-t*dy)^2)
        if d<best then
            best,remaining,index=d,left[i]+(1-t)*math.sqrt(l2),i
        end
        if left[w.cursor]-left[i]>horizon then break end
    end
    w.cursor=index
    w.located=true
    return best,remaining
end

-- Keep the full path for guidance. Only thin nearly straight stretches for the map.
local function trail(w,origin,path)
    local pts=w.points
    local out={}
    local anchor=origin.world
    for i=w.cursor,#pts-1 do
        local p,q=pts[i],pts[i+1]
        local dx,dy=q.x-anchor.x,q.y-anchor.y
        local x,y=p.x-anchor.x,p.y-anchor.y
        if (dx*y-dy*x)^2>9*(dx*dx+dy*dy) or x*x+y*y>6400 or x*dx+y*dy<0 then
            out[#out+1]={world=p,continent=origin.continent,mode="walk"}
            anchor=p
        end
    end
    for _,leg in ipairs(path) do out[#out+1]=leg end
    return out
end

function walk.guide(origin,target,path)
    if not Path or not Path.HasData(origin.continent) then return nil,nil,nil,"直线指引" end
    local w=walk.active or request(origin,target)
    if w.failed then return nil,nil,nil,"直线指引" end
    if w.job then return nil,nil,nil,"正在计算步行路线" end
    local p=origin.world
    local offset,left=locate(w,p)
    if offset>35 then
        if GetTime()-w.started>3 then request(origin,target) end
        return nil,nil,nil,"偏离路线，重新计算"
    end
    local i=w.cursor
    while i<#w.points and left-w.left[i]<12 do i=i+1 end
    if WorldMapFrame and WorldMapFrame:IsShown() and (not w.trail or w.trailIndex~=w.cursor) then
        w.trail,w.trailIndex=trail(w,origin,path),w.cursor
    end
    return w.points[i],left+offset,w.trail
end
