-- Native hand-tool input lifecycle; no global player input hooks.
GHFencePostTool = {}
local T=GHFencePostTool
function T.prerequisitesPresent() return true end
function T.registerEventListeners(toolType)
    for _,event in ipairs({"onRegisterActionEvents","onUpdate","onDraw","onHeldEnd","onDelete"}) do
        SpecializationUtil.registerEventListener(toolType,event,T)
    end
end
function T:onRegisterActionEvents()
    if not self:getIsActiveForInput(true) then return end
    local _,primary=self:addActionEvent(InputAction.ACTIVATE_HANDTOOL,self,T.onPrimary,false,true,false,true)
    local _,secondary=self:addActionEvent(InputAction.ACTIVATE_HANDTOOL_SECONDARY,self,T.onSecondary,false,true,false,true)
    self.ghFencePrimary,self.ghFenceSecondary=primary,secondary
    for _,id in ipairs({primary,secondary}) do
        g_inputBinding:setActionEventTextPriority(id,GS_PRIO_VERY_HIGH)
        g_inputBinding:setActionEventTextVisibility(id,true)
    end
    if primary~=nil then g_inputBinding:setActionEventText(primary,"Fence: start / finish") end
    if secondary~=nil then g_inputBinding:setActionEventText(secondary,"Fence: cancel / remove") end
end

-- Terrain-only picking is intentional: crop/animal collisions must not block
-- a fence endpoint. Bound the camera ray to 8m and refine its ground crossing.
function T.aim(self)
    local player=self:getCarryingPlayer()
    if player==nil or not player.isOwner or not self:getIsActiveForInput(true) then return nil end
    local node=player.camera:getCurrentCameraNode()
    local x,y,z=getWorldTranslation(node)
    local dx,dy,dz=localDirectionToWorld(node,0,0,-1)
    local terrain=DerwenFieldGrazing.stripContext.terrainY
    for step=1,32 do
        local distance=step*0.25
        local px,py,pz=x+dx*distance,y+dy*distance,z+dz*distance
        if py<=terrain(px,pz,0) then
            local lo,hi=distance-0.25,distance
            for _=1,8 do
                local mid=(lo+hi)/2
                if y+dy*mid>terrain(x+dx*mid,z+dz*mid,0) then lo=mid else hi=mid end
            end
            return {x=x+dx*hi,z=z+dz*hi}
        end
    end
end
function T.evaluate(self)
    local S=GoldenHoofStripGrazing
    local B=DerwenGrazingBoundary
    local point=T.aim(self)
    if point==nil then return nil,nil,false,"Aim at the ground within 8m" end
    local field=S.editField(point.x,point.z)
    local id=field~=nil and field:getId() or nil
    if id==nil then return point,nil,false,"Aim near an accessible field edge" end
    local farm=DerwenFieldGrazing.stripContext.farmId()
    local boundary=S.boundaries[id]
    local session=DerwenFieldGrazing.sessions[id]
    if not DerwenFieldGrazing.stripContext.authority(point.x,point.z,farm)
        or (boundary~=nil and boundary.farmId~=farm) or (session~=nil and session.farmId~=farm) then
        return point,id,false,"No agricultural access here"
    end
    local outer=S.fieldPolygon(field)
    if outer==nil then return point,id,false,"No valid field boundary" end
    local snapped=B.snap(outer,point,4)
    if snapped==nil then return point,id,false,"Aim within 4m of the field edge" end
    if S.pending~=nil then
        if S.pending.fieldId~=id or S.pending.farmId~=farm then return point,id,false,"Return to the first endpoint's field" end
        local lines={}
        for i,line in ipairs(S.lines(boundary or {})) do lines[i]=line end
        local line={}
        for i,p in ipairs(S.pending.line) do line[i]=p end
        line[#line+1]=snapped
        lines[S.pending.moveIndex or (#lines+1)]=line
        local candidate,reason=B.build(outer,lines)
        if candidate==nil then return snapped,id,false,reason end
        if session~=nil and session.compartment~=nil then
            local covers=false
            for _,p in ipairs(candidate.compartments) do if B.covers(p,session.compartment) then covers=true;break end end
            if not covers then return snapped,id,false,"Fence would reduce the occupied area" end
        end
    elseif boundary~=nil and #S.lines(boundary)>=8 then return snapped,id,false,"Maximum eight fences per field" end
    return snapped,id,true,S.pending~=nil and "Finish fence" or "Start fence"
end
function T:onPrimary()
    if not self:getIsActiveForInput(true) then return end
    local S=GoldenHoofStripGrazing
    if g_server==nil then S.notify("Fence editing is currently available to the local host only.");return end
    local point,id,valid,reason=T.evaluate(self)
    if not valid then S.notify(reason);return end
    S.notify(S:consoleFence(S.pending~=nil and "finish" or "start",id,point))
    self.ghFencePending=S.pending
    self.ghFenceTimer=100
end
function T:onSecondary()
    if not self:getIsActiveForInput(true) then return end
    local S=GoldenHoofStripGrazing
    if g_server==nil then S.notify("Fence editing is currently available to the local host only.");return end
    if S.pending~=nil then
        S.notify(S:consoleFence("cancel"));self.ghFencePending=nil
    else
        local point=T.aim(self)
        local field=point~=nil and S.editField(point.x,point.z) or nil
        local id=field~=nil and field:getId() or nil
        local boundary=id~=nil and S.boundaries[id] or nil
        local index,distance
        if boundary~=nil then
            for i,line in ipairs(S.lines(boundary)) do
                for j=1,#line-1 do
                    local d=DerwenGrazingBoundary.distance(point,DerwenGrazingBoundary.project(point,line[j],line[j+1]))
                    if distance==nil or d<distance then index,distance=i,d end
                end
            end
        end
        if index==nil or distance>1 then S.notify("Aim at the ground beneath the fence you want to remove (within 1m).");return end
        S.notify(S:consoleFence("clear",id,point))
    end
    self.ghFenceTimer=100
end
function T:onUpdate(dt)
    if not self:getIsActiveForInput(true) then return end
    self.ghFenceTimer=(self.ghFenceTimer or 100)+(dt or 0)
    if self.ghFenceTimer<100 then return end
    self.ghFenceTimer=0
    local S=GoldenHoofStripGrazing
    S.activeFenceTool=self
    local point,_,valid,reason=T.evaluate(self)
    self.ghFenceTarget,self.ghFenceValid=point,valid and g_server~=nil
    S.previewPoint=point
    if self.ghFencePrimary~=nil then
        g_inputBinding:setActionEventText(self.ghFencePrimary,g_server==nil and "Fence editing: local host only" or reason)
    end
    if self.ghFenceSecondary~=nil then
        g_inputBinding:setActionEventText(self.ghFenceSecondary,S.pending~=nil and "Cancel fence preview" or "Remove targeted fence")
    end
end
function T:onDraw()
    if not self:getIsActiveForInput(true) or self.ghFenceTarget==nil then return end
    local p=self.ghFenceTarget
    local y=DerwenFieldGrazing.stripContext.terrainY(p.x,p.z,0)+0.08
    local r,g=self.ghFenceValid and 0.1 or 1,self.ghFenceValid and 1 or 0.1
    drawDebugLine(p.x-0.2,y,p.z,r,g,0.1,p.x+0.2,y,p.z,r,g,0.1,true)
    drawDebugLine(p.x,y,p.z-0.2,r,g,0.1,p.x,y,p.z+0.2,r,g,0.1,true)
end
function T:onHeldEnd()
    local S=GoldenHoofStripGrazing
    if self.ghFencePending~=nil and S.pending==self.ghFencePending then S.pending=nil end
    self.ghFencePending=nil; self.ghFenceTarget=nil
    if S.activeFenceTool==self then S.activeFenceTool=nil; S.previewPoint=nil end
end
function T:onDelete() T.onHeldEnd(self) end
