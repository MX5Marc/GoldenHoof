-- Stateless geometry contract v2. Coordinates are world-space {x=x,z=z}.
-- No animals, farms, tenancy, crop state or globally registered service lives here.
DerwenGrazingBoundary = {}
local B = DerwenGrazingBoundary
B.VERSION = 2
B.EPS = 0.001
B.MAX_POINTS = 512

function B.distance(a, b)
    return math.sqrt((a.x-b.x)^2 + (a.z-b.z)^2)
end

function B.project(p, a, b)
    local dx, dz = b.x-a.x, b.z-a.z
    local length2 = dx*dx+dz*dz
    local t = length2 > 0 and math.max(0, math.min(1, ((p.x-a.x)*dx+(p.z-a.z)*dz)/length2)) or 0
    return {x=a.x+t*dx, z=a.z+t*dz}, t
end

function B.area(p)
    local sum = 0
    for i, a in ipairs(p) do
        local b = p[i % #p+1]
        sum = sum + a.x*b.z-b.x*a.z
    end
    return math.abs(sum)*0.5
end

function B.cross(a,b,c)
    return (b.x-a.x)*(c.z-a.z)-(b.z-a.z)*(c.x-a.x)
end

function B.intersects(a,b,c,d)
    local abC,abD,cdA,cdB = B.cross(a,b,c),B.cross(a,b,d),B.cross(c,d,a),B.cross(c,d,b)
    if abC*abD < 0 and cdA*cdB < 0 then return true end
    for _,v in ipairs({{a,c,d},{b,c,d},{c,a,b},{d,a,b}}) do
        if B.distance(v[1],B.project(v[1],v[2],v[3])) <= B.EPS then return true end
    end
    return false
end

function B.contains(p, x, z, clearance)
    if p == nil or #p < 3 then return false end
    local point, inside = {x=x,z=z}, false
    for i,a in ipairs(p) do
        local b = p[i % #p+1]
        if B.distance(point,B.project(point,a,b)) <= (clearance or B.EPS) then return false end
        if (a.z > z) ~= (b.z > z) and x < (b.x-a.x)*(z-a.z)/(b.z-a.z)+a.x then inside = not inside end
    end
    return inside
end

function B.validate(p)
    if type(p) ~= "table" or #p < 3 or #p > B.MAX_POINTS then return false end
    for i,a in ipairs(p) do
        if type(a.x) ~= "number" or type(a.z) ~= "number" or a.x ~= a.x or a.z ~= a.z or math.abs(a.x)>100000 or math.abs(a.z)>100000 then return false end
        if B.distance(a,p[i % #p+1]) <= B.EPS then return false end
        for j=i+1,#p do
            if j ~= i+1 and not (i == 1 and j == #p) and B.intersects(a,p[i % #p+1],p[j],p[j % #p+1]) then return false end
        end
    end
    return B.area(p) >= 1
end

function B.snap(p, point, tolerance)
    local best, edge, fraction, distance
    for i,a in ipairs(p) do
        local q,t = B.project(point,a,p[i % #p+1])
        local d = B.distance(q,point)
        if distance == nil or d < distance then best,edge,fraction,distance=q,i,t,d end
    end
    if distance == nil or distance > tolerance then return nil end
    return best,edge,fraction
end

function B.split(outer, points, tolerance, minArea)
    if not B.validate(outer) then return nil,"Field polygon is missing, too complex or not simple." end
    if #points < 2 or #points > 32 then return nil,"Use 2 to 32 fence points." end
    local line = {}
    for i,p in ipairs(points) do line[i] = {x=p.x,z=p.z} end
    local a,ae,at = B.snap(outer,line[1],tolerance or 4)
    local b,be,bt = B.snap(outer,line[#line],tolerance or 4)
    if a == nil or b == nil then return nil,"Both endpoints must be within 4m of the field boundary." end
    if B.distance(a,b)<2 then return nil,"Fence endpoints are too close." end
    line[1],line[#line] = a,b
    for i=1,#line-1 do
        local u,v = line[i],line[i+1]
        if B.distance(u,v)<0.05 then return nil,"Repeated fence point." end
        -- Only the two final endpoints may meet the outer ring. Trim them very
        -- slightly before the intersection test so snapping to a vertex works.
        local length=B.distance(u,v)
        local t=math.min(0.01/length,0.1)
        local s=i==1 and {x=u.x+(v.x-u.x)*t,z=u.z+(v.z-u.z)*t} or u
        local e=i==#line-1 and {x=v.x+(u.x-v.x)*t,z=v.z+(u.z-v.z)*t} or v
        if not B.contains(outer,s.x,s.z) or not B.contains(outer,e.x,e.z) then return nil,"Fence leaves or follows the field boundary." end
        for j,c in ipairs(outer) do
            if B.intersects(s,e,c,outer[j % #outer+1]) then return nil,"Fence crosses the field boundary more than twice." end
        end
        for j=i+2,#line-1 do
            if B.intersects(u,v,line[j],line[j+1]) then return nil,"Fence crosses itself." end
        end
    end
    local ring,ai,bi = {},nil,nil
    local function append(p,tag)
        if #ring==0 or B.distance(ring[#ring],p)>B.EPS then ring[#ring+1]=p end
        if tag=="a" then ai=#ring elseif tag=="b" then bi=#ring end
    end
    for i,p in ipairs(outer) do
        append(p)
        local inserts={}
        if i==ae then inserts[#inserts+1]={p=a,t=at,tag="a"} end
        if i==be then inserts[#inserts+1]={p=b,t=bt,tag="b"} end
        table.sort(inserts,function(l,r) return l.t<r.t end)
        for _,v in ipairs(inserts) do append(v.p,v.tag) end
    end
    if B.distance(ring[1],ring[#ring])<=B.EPS then
        if ai==#ring then ai=1 end
        if bi==#ring then bi=1 end
        table.remove(ring)
    end
    local function arc(first,last,reverseLine)
        local result,i={},first
        while true do
            result[#result+1]=ring[i]
            if i==last then break end
            i=i % #ring+1
        end
        if reverseLine then for k=#line-1,2,-1 do result[#result+1]=line[k] end
        else for k=2,#line-1 do result[#result+1]=line[k] end end
        return result
    end
    local p1,p2=arc(ai,bi,true),arc(bi,ai,false)
    if not B.validate(p1) or not B.validate(p2) or math.min(B.area(p1),B.area(p2))<(minArea or 100) then return nil,"Fence creates an invalid or smaller than 100 square metre compartment." end
    if math.abs(B.area(p1)+B.area(p2)-B.area(outer))>0.1 then return nil,"Compartment area mismatch." end
    return {version=1,outer=outer,line=line,compartments={p1,p2}}
end

function B.select(boundary,x,z)
    for i,p in ipairs(boundary.compartments) do
        if B.contains(p,x,z,1) then return p,i end
    end
    return nil,"Move the trailer at least 1m inside a compartment, away from the wire."
end

function B.encode(points)
    local out={}
    for _,p in ipairs(points or {}) do out[#out+1]=string.format("%.6f,%.6f",p.x,p.z) end
    return table.concat(out,";")
end

function B.decode(text)
    local p={}
    if text==nil or text=="" then return nil end
    if #text>32768 then return {} end
    for token in text:gmatch("[^;]+") do
        local x,z=token:match("^([%d%.%-]+),([%d%.%-]+)$")
        x,z=tonumber(x),tonumber(z)
        if not x or not z or #p>=B.MAX_POINTS then return {} end
        p[#p+1]={x=x,z=z}
    end
    return p
end

function B.bounds(p)
    local minX,minZ,maxX,maxZ=math.huge,math.huge,-math.huge,-math.huge
    for _,v in ipairs(p) do minX,minZ,maxX,maxZ=math.min(minX,v.x),math.min(minZ,v.z),math.max(maxX,v.x),math.max(maxZ,v.z) end
    return minX,minZ,maxX,maxZ
end

-- Multiple non-crossing, outer-boundary-to-outer-boundary fences. The result
-- is rebuilt from the original field so removing any fence merges its sides.
function B.build(outer,lines)
    if not B.validate(outer) or #lines>8 then return nil,"Use a simple field and no more than eight fences." end
    local result={version=2,outer=outer,lines={},compartments={outer}}
    for _,line in ipairs(lines) do
        local verified,reason=B.split(outer,line,4,100)
        if not verified then return nil,reason end
        line=verified.line
        for _,previous in ipairs(result.lines) do
            for i=1,#line-1 do for j=1,#previous-1 do
                if B.intersects(line[i],line[i+1],previous[j],previous[j+1]) then return nil,"Fences cannot cross, overlap or share endpoints." end
            end end
        end
        local found=false
        for i,p in ipairs(result.compartments) do
            local split=B.split(p,line,0.01,100)
            if split then
                result.compartments[i]=split.compartments[1]
                table.insert(result.compartments,split.compartments[2])
                found=true;break
            end
        end
        if not found then return nil,"Fence cannot divide one existing compartment." end
        result.lines[#result.lines+1]=line
    end
    result.line=result.lines[1]
    return result
end

function B.encodeLines(lines)
    local out={}
    for _,line in ipairs(lines or {}) do out[#out+1]=B.encode(line) end
    return table.concat(out,"|")
end

function B.decodeLines(text)
    local lines={}
    if text==nil or text=="" then return lines end
    if #text>32768 then return nil end
    for part in text:gmatch("[^|]+") do
        if #lines>=8 then return nil end
        local line=B.decode(part)
        if not line or #line<2 or #line>32 then return nil end
        lines[#lines+1]=line
    end
    return lines
end

function B.onOrInside(p,point)
    if B.contains(p,point.x,point.z) then return true end
    for i,a in ipairs(p) do
        if B.distance(point,B.project(point,a,p[i % #p+1]))<0.01 then return true end
    end
    return false
end

function B.covers(outer,inner)
    if not B.validate(outer) or not B.validate(inner) or B.area(outer)+0.01<B.area(inner) then return false end
    for i,a in ipairs(inner) do
        local b=inner[i % #inner+1]
        if not B.onOrInside(outer,a) then return false end
        -- Split the inner edge at every outer vertex projected onto it. These
        -- intervals also cover collinear shared boundary edges without sampling.
        local ts={0,1}
        for j,c in ipairs(outer) do
            local d=outer[j % #outer+1]
            local denominator=(b.x-a.x)*(d.z-c.z)-(b.z-a.z)*(d.x-c.x)
            if math.abs(denominator)>0.000001 then
                local t=((c.x-a.x)*(d.z-c.z)-(c.z-a.z)*(d.x-c.x))/denominator
                local u=((c.x-a.x)*(b.z-a.z)-(c.z-a.z)*(b.x-a.x))/denominator
                if t>0 and t<1 and u>=0 and u<=1 then ts[#ts+1]=t end
            end
            local q,t=B.project(c,a,b)
            if B.distance(q,c)<0.01 then ts[#ts+1]=t end
        end
        table.sort(ts)
        for j=1,#ts-1 do
            local t=(ts[j]+ts[j+1])/2
            if not B.onOrInside(outer,{x=a.x+(b.x-a.x)*t,z=a.z+(b.z-a.z)*t}) then return false end
        end
    end
    -- An indentation cannot enter the interior of the old compartment.
    for i,a in ipairs(outer) do
        local b=outer[i % #outer+1]
        if B.contains(inner,a.x,a.z,0.01) or B.contains(inner,(a.x+b.x)/2,(a.z+b.z)/2,0.01) then return false end
    end
    return true
end
