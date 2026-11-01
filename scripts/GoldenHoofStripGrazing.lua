-- GH adapter for the reusable boundary geometry. The established GH session
-- remains the only owner of real animal clusters and forage accounting.
GoldenHoofStripGrazing = {boundaries={}, pending=nil}
local S = GoldenHoofStripGrazing
local B = DerwenGrazingBoundary
local GH = DerwenFieldGrazing
S.CELL_SIZE = 4

function S.isRadish(name) return string.upper(tostring(name)) == "OILSEEDRADISH" end

function S.validRadishState(index,state)
    local desc=g_fruitTypeManager:getFruitTypeByIndex(index)
    -- GIANTS' oilseedRadish.xml calls its only visible state greenSmall (2),
    -- also flagged isWithered; a generic not-withered check would reject it.
    return desc ~= nil and desc.growthStateToName ~= nil and desc.growthStateToName[tonumber(state)] == "greenSmall"
end

function S.fieldPolygon(field)
    if field == nil or field.getPolygonPoints == nil then return nil end
    local out={}
    for _,node in ipairs(field:getPolygonPoints() or {}) do
        local x,_,z=getWorldTranslation(node)
        out[#out+1]={x=x,z=z}
    end
    if B.validate(out) then return out end
    return nil
end

function S.allowed(session,x,z,clearance)
    if S.isRadish(session.fruitName) and session.compartment==nil then return false end
    return session.compartment == nil or B.contains(session.compartment,x,z,clearance or 0.6)
end

function S.movementAllowed(session,x,z,nx,nz)
    if not S.allowed(session,nx,nz) then return false end
    if session.compartment~=nil then
        for i,a in ipairs(session.compartment) do
            if B.intersects({x=x,z=z},{x=nx,z=nz},a,session.compartment[i % #session.compartment+1]) then return false end
        end
    end
    return true
end

function S.randomPoint(session,clearance)
    local p=session.compartment
    if not B.validate(p) then return nil end
    local x1,z1,x2,z2=B.bounds(p)
    for _=1,150 do
        local x,z=x1+math.random()*(x2-x1),z1+math.random()*(z2-z1)
        if B.contains(p,x,z,clearance or 0.6) and GH.stripContext.sameField(x,z,session.fieldId) then return x,z end
    end
    return nil
end

function S.authorisedPolygon(p,farmId)
    -- Use the same GIANTS permission route as GH/RFF. Sampling is conservative
    -- at placement; unload and every density write recheck current authority.
    for i,a in ipairs(p) do
        local b=p[i % #p+1]
        local steps=math.max(1,math.ceil(B.distance(a,b)/2))
        for k=0,steps do
            local t=k/steps
            if not GH.stripContext.authority(a.x+(b.x-a.x)*t,a.z+(b.z-a.z)*t,farmId) then return false end
        end
    end
    return true
end

function S.resolve(fieldId,x,z,fruitName,farmId,preview)
    local active=GH.sessions[fieldId]
    if active ~= nil and active.compartment ~= nil then
        if not B.contains(active.compartment,x,z,1) then return nil,"Trailer is outside the occupied compartment." end
        if not preview and not S.authorisedPolygon(active.compartment,farmId) then return nil,"Your farm no longer has access to this compartment." end
        return active.compartment,nil,active.fenceLine
    end
    local boundary=S.boundaries[fieldId]
    if boundary == nil then
        if S.isRadish(fruitName) then return nil,"Place a temporary fence before unloading sheep onto oilseed radish." end
        return false
    end
    if active ~= nil then return nil,"Reload the existing flock before using a temporary fence." end
    if boundary.farmId ~= farmId then return nil,"This fence belongs to another farm." end
    local p,reason=B.select(boundary,x,z)
    if p == nil then return nil,reason end
    if not preview then
        local field=g_fieldManager:getFieldById(fieldId)
        local current=S.fieldPolygon(field)
        if current==nil or B.encode(current)~=B.encode(boundary.outer) then return nil,"The field polygon changed; clear and replace the fence before unloading." end
        if not S.authorisedPolygon(p,farmId) then return nil,"Your farm no longer has access to this compartment." end
    end
    return p,nil,boundary.line
end

function S.checkAnimals(clusters,fruitName)
    if not S.isRadish(fruitName) then return true end
    for _,cluster in ipairs(clusters or {}) do
        local sub=g_currentMission.animalSystem:getSubTypeByIndex(cluster.subTypeIndex)
        if sub==nil or sub.typeIndex~=AnimalType.SHEEP then return false end
        -- Goats share the sheep type in some animal systems; exclude known goats.
        local label=string.lower(tostring(sub ~= nil and (sub.name or sub.type) or ""))
        if label:find("goat",1,true) then return false end
    end
    return true
end

function S.contour(session)
    if not B.validate(session.compartment) then return nil end
    local contour={}
    for _,p in ipairs(session.compartment) do
        contour[#contour+1]=p.x
        contour[#contour+1]=GH.stripContext.terrainY(p.x,p.z,session.originY or 0)
        contour[#contour+1]=p.z
    end
    return contour
end

function S.patchAllowed(session,x,z,half)
    if not S.allowed(session,x,z,half*math.sqrt(2)+0.75) then return false end
    for _,p in ipairs({{x,z},{x-half,z-half},{x+half,z-half},{x-half,z+half},{x+half,z+half}}) do
        if not GH.stripContext.sameField(p[1],p[2],session.fieldId) or not GH.stripContext.authority(p[1],p[2],session.farmId) then return false end
    end
    return true
end

function S.consumeRadish(session,requested)
    if g_server==nil or requested<=0 or not B.validate(session.compartment) then return 0 end
    if session.originX~=nil and not GH.stripContext.authority(session.originX,session.originZ,session.farmId) then return 0 end
    local desc=g_fruitTypeManager:getFruitTypeByIndex(session.fruitTypeIndex)
    if desc==nil or desc.terrainDataPlaneId==nil then return 0 end
    local x1,z1,x2,z2=B.bounds(session.compartment)
    local step=S.CELL_SIZE
    local nx,nz=math.floor((x2-x1)/step),math.floor((z2-z1)/step)
    if nx<1 or nz<1 or nx*nz>100000 then return 0 end
    local modifier=DensityMapModifier.new(desc.terrainDataPlaneId,desc.startStateChannel,desc.numStateChannels,g_terrainNode)
    local filter=DensityMapFilter.new(modifier)
    local state=desc.nameToGrowthState ~= nil and desc.nameToGrowthState.GREENSMALL or 2
    if not S.validRadishState(session.fruitTypeIndex,state) then return 0 end
    filter:setValueCompareParams(DensityValueCompareType.EQUAL,state)
    local cursor=math.max(0,math.floor(tonumber(session.radishCursor) or 0))
    local feedPerHa=tonumber(session.feedLitresPerHa) or GH.ALLOWED_CROPS.OILSEEDRADISH.feedLitresPerHa
    local credit=math.max(0,math.min(step*step*feedPerHa/10000,tonumber(session.radishCredit) or 0))
    local mapSize=getDensityMapSize~=nil and getDensityMapSize(desc.terrainDataPlaneId) or 0
    local terrainSize=g_currentMission~=nil and g_currentMission.terrainSize or 0
    local pixelMargin=(mapSize or 0)>0 and (terrainSize or 0)/mapSize*math.sqrt(2) or 0.75
    local scans=0
    while credit<requested and cursor<nx*nz and scans<1000 do
        local x=x1+(cursor % nx+0.5)*step
        local z=z1+(math.floor(cursor/nx)+0.5)*step
        cursor,scans=cursor+1,scans+1
        if S.patchAllowed(session,x,z,step/2) and B.contains(session.compartment,x,z,step/2*math.sqrt(2)+pixelMargin) then
            modifier:setParallelogramWorldCoords(x-step/2,z-step/2,x+step/2,z-step/2,x-step/2,z+step/2,DensityCoordType.POINT_POINT_POINT)
            -- Only this fruit's state channels are written. No cultivator,
            -- spray, ground-type, farmland, or field-boundary channels change.
            local _,changed,total=modifier:executeSetWithStats(0,filter)
            if (tonumber(total) or 0)>0 then
                credit=credit+step*step*math.max(0,math.min(1,(tonumber(changed) or 0)/total))*feedPerHa/10000
            end
        end
    end
    local consumed=math.min(requested,credit)
    session.radishCursor,session.radishCredit=cursor,credit-consumed
    if cursor>=nx*nz then session.remainingFeedLitres=math.min(session.remainingFeedLitres,credit) end
    return consumed
end

function S.lines(boundary)
    return boundary.lines or (boundary.line~=nil and {boundary.line} or {})
end

function S.nearest(boundary,x,z)
    local best,index=8,nil
    for i,line in ipairs(S.lines(boundary)) do
        for j=1,#line-1 do
            local distance=B.distance({x=x,z=z},B.project({x=x,z=z},line[j],line[j+1]))
            if distance<=best then best,index=distance,i end
        end
    end
    return index
end

-- Expand the established session without transferring or replacing clusters.
-- Forage already consumed and today's intake/health accounting are retained.
function S.commit(id,boundary)
    local session=GH.sessions[id]
    local newPolygon=nil
    if session~=nil then
        if session.farmId~=boundary.farmId then return false,"This grazing flock belongs to another farm." end
        if session.compartment==nil then return false,"Reload this unfenced flock before converting its field." end
        if #S.lines(boundary)==0 then return false,"Keep an outer break while animals are grazing; place the next fence before removing this one." end
        for _,p in ipairs(boundary.compartments) do
            if B.covers(p,session.compartment) then newPolygon=p;break end
        end
        if newPolygon==nil then return false,"This fence would cut through the occupied area. Place it ahead of the flock, or reload the animals first." end
        local x1,z1,x2,z2=B.bounds(newPolygon)
        if math.floor((x2-x1)/4)*math.floor((z2-z1)/4)>100000 then return false,"Compartment exceeds the forage scan limit." end
        if not S.authorisedPolygon(newPolygon,session.farmId) then return false,"Your farm cannot access the expanded grazing area." end
        local extraArea=math.max(0,(B.area(newPolygon)-B.area(session.compartment))/10000)
        if extraArea>0.000001 then
            local old={}
            local keys={"compartment","areaHa","baseTotalFeedLitres","totalFeedLitres","remainingFeedLitres","feedPercent","stockingDensity","radishCursor","fenceLine"}
            for _,k in ipairs(keys) do old[k]=session[k] end
            local rule=GH.ALLOWED_CROPS[string.upper(tostring(session.fruitName))]
            local rate=tonumber(session.feedLitresPerHa) or (rule~=nil and rule.feedLitresPerHa) or 0
            local rawExtra=extraArea*rate
            local extra=rawExtra*(tonumber(session.spwCapacityFactor) or 1)
            session.compartment=newPolygon
            session.areaHa=B.area(newPolygon)/10000
            session.baseTotalFeedLitres=(old.baseTotalFeedLitres or old.totalFeedLitres or 0)+rawExtra
            session.totalFeedLitres=(old.totalFeedLitres or 0)+extra
            session.remainingFeedLitres=(old.remainingFeedLitres or 0)+extra
            session.feedPercent=session.remainingFeedLitres/math.max(1,session.totalFeedLitres)*100
            session.stockingDensity=(session.sheepCount or 0)/math.max(0.01,session.areaHa)
            -- Restart the spatial scan because its bounding rectangle changed.
            -- Already removed radish produces zero feed; fractional credit stays.
            session.radishCursor=0
            session.fenceLine=boundary.line
            local ok,result=pcall(GH.stripContext.refreshVisuals,session)
            if not ok or not result then
                for _,k in ipairs(keys) do session[k]=old[k] end
                local restored,visible=pcall(GH.stripContext.refreshVisuals,session)
                if not restored or not visible then session.needsVisualRestore=true;session.visualRestoreDelayMs=1000 end
                return false,"Animal visuals could not rebuild; the original fence and compartment have been retained."
            end
        else
            session.fenceLine=boundary.line
        end
    end
    S.boundaries[id]=#S.lines(boundary)>0 and boundary or nil
    S.broadcast(id)
    if session~=nil then GH:broadcastSessionStart(session) end
    return true
end

-- Match the endpoint snap tolerance when editing at the field margin.
function S.editField(x,z)
    local field=GH.stripContext.field(x,z)
    if field~=nil then return field end
    if S.pending~=nil then
        local outer=S.pending.outer
        if outer~=nil then
            local snapped=B.snap(outer,{x=x,z=z},4)
            if B.contains(outer,x,z) or snapped~=nil then
                return g_fieldManager:getFieldById(S.pending.fieldId)
            end
        end
    end
    for _,offset in ipairs({{4,0},{-4,0},{0,4},{0,-4},{2.8,2.8},{-2.8,2.8},{2.8,-2.8},{-2.8,-2.8}}) do
        field=GH.stripContext.field(x+offset[1],z+offset[2])
        if field~=nil then return field end
    end
    return nil
end

function S:consoleFence(action,fieldId,aimPoint)
    if g_server==nil or g_localPlayer==nil then return "Fence editing is available to the local host." end
    local x,_,z=GH.stripContext.position()
    if aimPoint~=nil then x,z=aimPoint.x,aimPoint.z end
    if x==nil then return "Player position unavailable." end
    local farmId=GH.stripContext.farmId()
    if action=="cancel" then self.pending=nil;return "Fence preview cancelled; the existing fence is unchanged." end
    if action=="clear" and self.pending~=nil then return self:consoleFence("cancel") end
    local field=fieldId~=nil and g_fieldManager:getFieldById(tonumber(fieldId)) or S.editField(x,z)
    local id=field~=nil and field:getId() or nil
    if action=="start" or action=="clear" or action=="move" then
        if id==nil then return "Stand inside a field or supply its GH field id." end
        local existing=self.boundaries[id]
        local session=GH.sessions[id]
        if (existing~=nil and existing.farmId~=farmId) or (session~=nil and session.farmId~=farmId) then return "This field's fence or flock belongs to another farm." end
        local outer=self.fieldPolygon(field)
        if not outer or not self.authorisedPolygon(outer,farmId) then return "A valid field polygon and agricultural access are required." end
        if existing~=nil and B.encode(existing.outer)~=B.encode(outer) then return "Field polygon changed; reload animals and remove old fencing before continuing." end
        if action=="clear" or action=="move" then
            if not existing then return "No temporary fence here." end
            local index=self.nearest(existing,x,z)
            if not index then return "Stand within 8m of the fence you want to remove or move." end
            if action=="move" then
                self.pending={fieldId=id,farmId=farmId,outer=outer,line={},moveIndex=index,original=existing}
                return "Fence selected. Walk to the new first endpoint and press Ctrl+F, then to the far endpoint and press Ctrl+F again. Alt+F cancels."
            end
            local lines={}
            for i,line in ipairs(self.lines(existing)) do if i~=index then lines[#lines+1]=line end end
            local boundary,reason=B.build(outer,lines)
            if not boundary then return reason end
            boundary.farmId=farmId
            local ok,message=self.commit(id,boundary)
            if not ok then return message end
            return "Nearest fence removed; the flock now has the connected grazing area."
        end
        local moving=self.pending~=nil and self.pending.moveIndex~=nil
        if moving and (self.pending.fieldId~=id or self.pending.original~=existing) then return "Return to the selected field or cancel the move with Alt+F." end
        if not moving and existing~=nil and #self.lines(existing)>=8 then return "Maximum eight fences per field; remove one first." end
        local point=B.snap(outer,{x=x,z=z},4)
        if not point then return "Stand within 4m of the field edge for the first endpoint." end
        local moveIndex=moving and self.pending.moveIndex or nil
        self.pending={fieldId=id,farmId=farmId,outer=outer,line={point},moveIndex=moveIndex,original=existing}
        return "First endpoint snapped. Aim at the other edge and use the fence tool again to finish. Secondary action cancels."
    elseif action=="add" or action=="finish" then
        local pending=self.pending
        if not pending or #pending.line==0 then return "Use the fence tool to mark the first endpoint." end
        if pending.farmId~=farmId or pending.original~=self.boundaries[pending.fieldId] then return "Fence state or farm changed; cancel and start again." end
        if #pending.line>=32 then return "Maximum 32 points per fence." end
        if action=="add" then
            if not B.contains(pending.outer,x,z,1) then return "Bends must be inside the field." end
            pending.line[#pending.line+1]={x=x,z=z};return "Fence bend added."
        end
        local points={}
        for i,p in ipairs(pending.line) do points[i]=p end
        points[#points+1]={x=x,z=z}
        local lines={}
        if pending.original~=nil then
            for i,line in ipairs(self.lines(pending.original)) do lines[i]=line end
        end
        lines[pending.moveIndex or (#lines+1)]=points
        local boundary,reason=B.build(pending.outer,lines)
        if not boundary then return reason end
        local current=self.fieldPolygon(g_fieldManager:getFieldById(pending.fieldId))
        if not current or B.encode(current)~=B.encode(pending.outer) or not self.authorisedPolygon(current,farmId) then return "Field boundary or access changed; cancel this preview." end
        boundary.farmId=farmId
        local ok,message=self.commit(pending.fieldId,boundary)
        if not ok then return message end
        self.pending=nil
        return string.format("Fence ready: %d fences, %d compartments. Save the game to keep the change.",#boundary.lines,#boundary.compartments)
    end
    return "drGHFence start [fieldId] | add | finish | cancel | clear [fieldId] | move [fieldId]. Clear/move selects the nearest fence within 8m."
end

-- Client-only reusable post model. The attachment's full transform hierarchy
-- determines wire position; no guessed height and no collision/rigid bodies.
local postModelFilename = g_currentModDirectory .. "pigTailFence.i3d"
local wireModelFilename = g_currentModDirectory .. "wire.i3d"
function S.drawWire(x,y,z,ex,ey,ez)
    local dx,dy,dz=ex-x,ey-y,ez-z
    local length=math.sqrt(dx*dx+dy*dy+dz*dz)
    if length<0.0001 or S.wireLoadFailed then return end
    if S.wireTemplate==nil then
        local ok,node=pcall(loadI3DFile,wireModelFilename,false,false,false)
        if not ok or node==nil or node==0 then
            S.wireLoadFailed=true
            Logging.warning("[Golden Hoof] Could not load fence wire: %s",wireModelFilename)
            return
        end
        link(getRootNode(),node)
        setVisibility(node,false)
        S.wireTemplate=node
    end
    S.wireNodes=S.wireNodes or {}
    local key=string.format("%.6f:%.6f:%.6f:%.6f:%.6f:%.6f",x,y,z,ex,ey,ez)
    local wire=S.wireNodes[key]
    if wire==nil then
        local node=clone(S.wireTemplate,false,false,false)
        if node==nil or node==0 then return end
        link(getRootNode(),node)
        setTranslation(node,x,y,z)
        setDirection(node,dx/length,dy/length,dz/length,0,1,0)
        -- The supplied tape is one metre along local +Z. Preserve its width.
        setScale(node,1,1,length)
        setVisibility(node,true)
        wire={node=node}; S.wireNodes[key]=wire
    end
    wire.used=true
end
function S.findAttachment(node)
    if getName(node)=="wireAttachment" then return node end
    for i=0,getNumOfChildren(node)-1 do
        local found=S.findAttachment(getChildAt(node,i))
        if found~=nil then return found end
    end
end
function S.clearPostVisuals()
    for _,wire in pairs(S.wireNodes or {}) do delete(wire.node) end
    if S.wireTemplate~=nil then delete(S.wireTemplate) end
    S.wireNodes={}; S.wireTemplate=nil; S.wireLoadFailed=nil
    for _,post in pairs(S.postNodes or {}) do delete(post.node) end
    if S.postTemplate~=nil then delete(S.postTemplate) end
    S.postNodes={}; S.postTemplate=nil; S.postLoadFailed=nil
end
function S.ensurePostTemplate()
    if S.postTemplate~=nil then return S.postTemplate end
    if S.postLoadFailed then return nil end
    local ok,node=pcall(loadI3DFile,postModelFilename,false,false,false)
    if not ok or node==nil or node==0 then
        S.postLoadFailed=true
        Logging.warning("[Golden Hoof] Could not load fence post: %s",postModelFilename)
        return nil
    end
    link(getRootNode(),node)
    if S.findAttachment(node)==nil then
        delete(node); S.postLoadFailed=true
        Logging.warning("[Golden Hoof] Fence post has no wireAttachment node")
        return nil
    end
    setVisibility(node,false)
    S.postTemplate=node
    return node
end
function S.drawPost(x,z,angle)
    if S.viewerX~=nil and (x-S.viewerX)^2+(z-S.viewerZ)^2>206^2 then return nil end
    local template=S.ensurePostTemplate()
    if template==nil then return nil end
    S.postNodes=S.postNodes or {}
    local key=string.format("%.6f:%.6f:%.6f",x,z,angle or 0)
    local post=S.postNodes[key]
    if post==nil then
        local node=clone(template,false,false,false)
        if node==nil or node==0 then return nil end
        link(getRootNode(),node)
        setRotation(node,0,angle or 0,0)
        setTranslation(node,x,GH.stripContext.terrainY(x,z,0),z)
        setVisibility(node,true)
        post={node=node,attachment=S.findAttachment(node)}
        S.postNodes[key]=post
    end
    post.used=true
    local px,py,pz=getWorldTranslation(post.attachment)
    return {x=px,y=py,z=pz}
end
function S.drawLine(line,r,g,b)
    local points={}
    for i=1,#line-1 do
        local a,c=line[i],line[i+1]
        local length=B.distance(a,c)
        local count=math.max(1,math.ceil(length/6))
        local angle=math.atan2(c.x-a.x,c.z-a.z)
        for j=0,count-1 do
            points[#points+1]={x=a.x+(c.x-a.x)*j/count,z=a.z+(c.z-a.z)*j/count,angle=angle}
        end
        if i==#line-1 then points[#points+1]={x=c.x,z=c.z,angle=angle} end
    end
    if #line==1 then points[1]={x=line[1].x,z=line[1].z,angle=0} end
    local previous=nil
    for _,point in ipairs(points) do
        local current=S.drawPost(point.x,point.z,point.angle)
        if previous~=nil and current~=nil then
            local sag=math.min(0.035,B.distance(previous,current)*0.006)
            local function wirePoint(f)
                return previous.x+(current.x-previous.x)*f,
                    previous.y+(current.y-previous.y)*f-4*sag*f*(1-f),
                    previous.z+(current.z-previous.z)*f
            end
            for k=0,3 do
                local x,y,z=wirePoint(k/4)
                local ex,ey,ez=wirePoint((k+1)/4)
                S.drawWire(x,y,z,ex,ey,ez)
            end
        end
        previous=current
    end
end

function S.draw()
    if g_client==nil then return end
    local x,_,z=GH.stripContext.position()
    S.viewerX,S.viewerZ=x,z
    for _,post in pairs(S.postNodes or {}) do post.used=false end
    for _,wire in pairs(S.wireNodes or {}) do wire.used=false end
    local function nearby(line)
        if not x then return true end
        for i=1,#line-1 do if B.distance({x=x,z=z},B.project({x=x,z=z},line[i],line[i+1]))<200 then return true end end
        return false
    end
    for _,boundary in pairs(S.boundaries) do
        for _,line in ipairs(S.lines(boundary)) do if nearby(line) then S.drawLine(line,0.38,0.40,0.39) end end
    end
    for id,session in pairs(GH.sessions) do
        if S.boundaries[id]==nil and session.fenceLine~=nil and nearby(session.fenceLine) then S.drawLine(session.fenceLine,0.38,0.40,0.39) end
    end
    if S.pending~=nil and #S.pending.line>0 then
        local line={}
        for i,p in ipairs(S.pending.line) do line[i]=p end
        if S.previewPoint~=nil then line[#line+1]=S.previewPoint
        elseif x~=nil then line[#line+1]={x=x,z=z} end
        S.drawLine(line,0.1,0.8,1)
    end
    -- Reconcile every draw: removal, movement, preview cancellation and network
    -- updates all discard stale clones without touching saved fence geometry.
    for key,post in pairs(S.postNodes or {}) do
        if not post.used then delete(post.node); S.postNodes[key]=nil end
    end
    for key,wire in pairs(S.wireNodes or {}) do
        if not wire.used then delete(wire.node); S.wireNodes[key]=nil end
    end
end

function S.notify(result)
    if g_currentMission~=nil and g_currentMission.addIngameNotification~=nil then
        g_currentMission:addIngameNotification(FSBaseMission.INGAME_NOTIFICATION_INFO,result)
    end
end
function S:onFenceAction()
    S.notify(self:consoleFence(self.pending~=nil and #self.pending.line>0 and "finish" or "start"))
end
function S:onClearAction() S.notify(self:consoleFence("clear")) end
function S:onMoveAction() S.notify(self:consoleFence("move")) end
-- UI hints are advisory; consoleFence still checks full geometry and authority.
-- A pending preview keeps cancellation available even outside a field.
function S.updateActionHints(dt)
    if g_inputBinding==nil or # (S.actionIds or {})==0 then return end
    S.hintTimer=(S.hintTimer or 250)+(dt or 0)
    if S.hintTimer<250 then return end
    S.hintTimer=0
    local start,clear,move=false,false,false
    if g_server~=nil and g_localPlayer~=nil then
        local x,_,z=GH.stripContext.position()
        local farm=GH.stripContext.farmId()
        local field=x~=nil and z~=nil and S.editField(x,z) or nil
        local id=field~=nil and field:getId() or nil
        local boundary=id~=nil and S.boundaries[id] or nil
        local session=id~=nil and GH.sessions[id] or nil
        local accessible=id~=nil and GH.stripContext.authority(x,z,farm)
            and (boundary==nil or boundary.farmId==farm) and (session==nil or session.farmId==farm)
        if accessible then
            start=true -- Fence preparation is allowed on accessible fields, just like consoleFence.
            clear=boundary~=nil and S.nearest(boundary,x,z)~=nil
            move=clear
        end
        if S.pending~=nil then
            clear=true; move=false
            start=accessible and id==S.pending.fieldId and farm==S.pending.farmId
        end
    end
    local states={GoldenHoofFenceAction=start,GoldenHoofFenceClear=clear,GoldenHoofFenceMove=move}
    for _,id in ipairs(S.actionIds or {}) do
        local visible=states[(S.actionNames or {})[id]]==true
        if (S.hintStates or {})[id]~=visible then
            g_inputBinding:setActionEventTextVisibility(id,visible)
            g_inputBinding:setActionEventActive(id,visible)
            S.hintStates=S.hintStates or {}; S.hintStates[id]=visible
        end
    end
end

function S.clearActionEvents()
    if g_inputBinding~=nil then for _,id in ipairs(S.actionIds or {}) do g_inputBinding:removeActionEvent(id) end end
    S.actionIds={}; S.actionNames={}; S.hintStates={}; S.actionContexts={}; S.hintTimer=nil
end

-- Fence mouse actions are registered only by the equipped native hand tool.

function S.save(xml,key,set)
    local i=0
    for id,b in pairs(S.boundaries) do
        local k=string.format("%s.stripFence(%d)",key,i)
        set(xml,k.."#fieldId",id); set(xml,k.."#farmId",b.farmId)
        set(xml,k.."#outer",B.encode(b.outer)); set(xml,k.."#lines",B.encodeLines(S.lines(b)))
        i=i+1
    end
    set(xml,key.."#stripFenceCount",i)
end

function S.load(xml,key,get)
    S.boundaries={}
    for i=0,math.min(2048,tonumber(get(xml,key.."#stripFenceCount",0)) or 0)-1 do
        local k=string.format("%s.stripFence(%d)",key,i)
        local outer=B.decode(get(xml,k.."#outer",""))
        local lines=B.decodeLines(get(xml,k.."#lines",get(xml,k.."#line","")))
        if outer~=nil and lines~=nil and #lines>0 then
            local b=B.build(outer,lines)
            if b~=nil then b.farmId=tonumber(get(xml,k.."#farmId",0)); S.boundaries[tonumber(get(xml,k.."#fieldId",0))]=b end
        end
    end
end

GoldenHoofFenceEvent = {}
local GoldenHoofFenceEvent_mt=Class(GoldenHoofFenceEvent,Event)
InitEventClass(GoldenHoofFenceEvent,"GoldenHoofFenceEvent")
function GoldenHoofFenceEvent.emptyNew() return Event.new(GoldenHoofFenceEvent_mt) end
function GoldenHoofFenceEvent.new(id,b)
    local self=GoldenHoofFenceEvent.emptyNew()
    self.id,self.farmId=id,b ~= nil and b.farmId or 0
    self.outer,self.line=B.encode(b ~= nil and b.outer),B.encodeLines(b ~= nil and S.lines(b) or {})
    return self
end
function GoldenHoofFenceEvent:writeStream(streamId,connection)
    streamWriteInt32(streamId,self.id); streamWriteInt32(streamId,self.farmId)
    streamWriteString(streamId,self.outer); streamWriteString(streamId,self.line)
end
function GoldenHoofFenceEvent:readStream(streamId,connection)
    self.id,self.farmId=streamReadInt32(streamId),streamReadInt32(streamId)
    self.outer,self.line=streamReadString(streamId),streamReadString(streamId)
    if not connection:getIsServer() then return end
    local outer,lines=B.decode(self.outer),B.decodeLines(self.line)
    local b=outer ~= nil and lines ~= nil and #lines>0 and B.build(outer,lines) or nil
    if b~=nil then b.farmId=self.farmId end
    S.boundaries[self.id]=b
end
function S.broadcast(id)
    if g_server~=nil then g_server:broadcastEvent(GoldenHoofFenceEvent.new(id,S.boundaries[id])) end
end
function S.sync(connection)
    for id,b in pairs(S.boundaries) do connection:sendEvent(GoldenHoofFenceEvent.new(id,b)) end
end
