-- Golden Hoof Derwen Farming integration provider.
-- Read contracts expose copied runtime facts; the transfer endpoint delegates
-- server-authoritative cluster mutations to Golden Hoof's existing herding
-- lifecycle and adds reversible staged exports for transaction clients.

local MOD_ID = "FS25_GoldenHoof"
local MOD_VERSION = tostring(DerwenFieldGrazing ~= nil and DerwenFieldGrazing.VERSION or "unknown")

local function asNumber(value, fallback)
    local result = tonumber(value)
    if result == nil then
        return fallback
    end
    return result
end

local function getManager()
    if DerwenFieldGrazing ~= nil then
        return DerwenFieldGrazing
    end
    if g_currentMission ~= nil then
        return g_currentMission.DerwenFieldGrazing
    end
    return nil
end

local function getAreaId(session)
    local farmId = math.max(0, math.floor(asNumber(session ~= nil and session.farmId, 0)))
    local fieldId = math.floor(asNumber(session ~= nil and session.fieldId, 0))
    return string.format("goldenHoof:%d:field:%d", farmId, fieldId)
end

local function buildAreaSnapshot(session)
    if type(session) ~= "table" then
        return nil
    end
    return {
        areaId = getAreaId(session),
        providerId = "GoldenHoof",
        locationType = "field",
        fieldId = math.floor(asNumber(session.fieldId, 0)),
        farmId = math.max(0, math.floor(asNumber(session.farmId, 0))),
        areaHa = math.max(0, asNumber(session.areaHa, 0)),
        originX = asNumber(session.originX, 0),
        originY = asNumber(session.originY, 0),
        originZ = asNumber(session.originZ, 0),
        searchRadius = math.max(0, asNumber(session.searchRadius, 25)),
        animalCount = math.max(0, math.floor(asNumber(session.sheepCount, 0))),
        fruitTypeIndex = asNumber(session.fruitTypeIndex, 0),
        fruitName = tostring(session.fruitName or "UNKNOWN"),
        growthState = asNumber(session.growthState, -1),
        active = true
    }
end

local function findSession(context)
    local manager = getManager()
    if manager == nil or type(manager.sessions) ~= "table" then
        return nil
    end
    context = context or {}

    if type(context.session) == "table" then
        return context.session
    end

    local requestedAreaId = context.areaId ~= nil and tostring(context.areaId) or nil
    local requestedFieldId = tonumber(context.fieldId)
    if requestedFieldId ~= nil and manager.sessions[requestedFieldId] ~= nil then
        return manager.sessions[requestedFieldId]
    end

    for _, session in pairs(manager.sessions) do
        if session ~= nil and requestedAreaId ~= nil and getAreaId(session) == requestedAreaId then
            return session
        end
    end

    local x = tonumber(context.worldX or context.x)
    local z = tonumber(context.worldZ or context.z)
    if x ~= nil and z ~= nil then
        if g_fieldManager ~= nil and type(g_fieldManager.getFieldIdAtWorldPosition) == "function" then
            local ok, fieldId = pcall(g_fieldManager.getFieldIdAtWorldPosition, g_fieldManager, x, z)
            if ok and fieldId ~= nil and manager.sessions[fieldId] ~= nil then
                return manager.sessions[fieldId]
            end
        end
        for _, session in pairs(manager.sessions) do
            local dx = x - asNumber(session.originX, 0)
            local dz = z - asNumber(session.originZ, 0)
            local radius = math.max(1, asNumber(session.searchRadius, 25))
            if dx * dx + dz * dz <= radius * radius then
                return session
            end
        end
    end

    return nil
end

local fieldProvider = {}

function fieldProvider:isAvailable(context)
    local manager = getManager()
    return manager ~= nil and manager.loaded == true
end

function fieldProvider:getAreas(context)
    local manager = getManager()
    local result = {}
    if manager ~= nil and type(manager.sessions) == "table" then
        for _, session in pairs(manager.sessions) do
            local snapshot = buildAreaSnapshot(session)
            if snapshot ~= nil then
                result[#result + 1] = snapshot
            end
        end
        table.sort(result, function(left, right)
            return (left.fieldId or 0) < (right.fieldId or 0)
        end)
    end
    return result
end

function fieldProvider:getAreaById(context)
    return buildAreaSnapshot(findSession(context))
end

function fieldProvider:getAreaAtWorldPosition(context)
    return buildAreaSnapshot(findSession(context))
end

function fieldProvider:getGrazingState(context)
    local session = findSession(context)
    if session == nil then
        return nil
    end
    local total = math.max(0, asNumber(session.totalFeedLitres, 0))
    local remaining = math.max(0, asNumber(session.remainingFeedLitres, 0))
    return {
        areaId = getAreaId(session),
        active = true,
        depleted = remaining <= 0,
        animalCount = math.max(0, math.floor(asNumber(session.sheepCount, 0))),
        totalFoodLitres = total,
        remainingFoodLitres = remaining,
        residualSwardRatio = total > 0 and math.max(0, math.min(1, remaining / total)) or 0
    }
end

function fieldProvider:getEntryPosition(context)
    local session = findSession(context)
    if session == nil then
        return nil
    end
    return {x = asNumber(session.originX, 0), y = asNumber(session.originY, 0), z = asNumber(session.originZ, 0)}
end

local swardProvider = {}

function swardProvider:isAvailable(context)
    return fieldProvider:isAvailable(context)
end

function swardProvider:getSwardState(context)
    local session = findSession(context)
    if session == nil then
        return nil
    end
    local total = math.max(0, asNumber(session.totalFeedLitres, 0))
    local remaining = math.max(0, asNumber(session.remainingFeedLitres, 0))
    return {
        areaId = getAreaId(session),
        providerId = "GoldenHoof",
        fruitTypeIndex = asNumber(session.fruitTypeIndex, 0),
        fruitName = tostring(session.fruitName or "UNKNOWN"),
        growthState = asNumber(session.growthState, -1),
        totalFoodLitres = total,
        remainingFoodLitres = remaining,
        residualSwardRatio = total > 0 and math.max(0, math.min(1, remaining / total)) or 0,
        animalCount = math.max(0, math.floor(asNumber(session.sheepCount, 0))),
        weedPatches = math.max(0, math.floor(asNumber(session.weedPatches, 0))),
        cropDamagePatches = math.max(0, math.floor(asNumber(session.damagePatches, 0)))
    }
end

function swardProvider:getAvailableFood(context)
    local state = self:getSwardState(context)
    return state ~= nil and state.remainingFoodLitres or nil
end


-- Common grazing-area/destination contract. Public fields are stable and
-- read-only; bridgeDescriptor is an opaque runtime token consumed only by the
-- existing compatibility bridge, which still owns all transfer mutations.

local transferProvider = {}

local function transferClusterCount(cluster)
    if cluster == nil then return 0 end
    if type(cluster.getNumAnimals) == "function" then
        local ok, value = pcall(cluster.getNumAnimals, cluster)
        if ok and value ~= nil then return math.max(0, math.floor(tonumber(value) or 0)) end
    end
    return math.max(0, math.floor(tonumber(cluster.numAnimals) or (cluster.isIndividual == true and 1 or 0)))
end

local function setTransferClusterCount(cluster, targetCount)
    if cluster == nil then return false end
    targetCount = math.max(0, math.floor(tonumber(targetCount) or 0))
    local currentCount = transferClusterCount(cluster)
    if type(cluster.changeNumAnimals) == "function" then
        cluster:changeNumAnimals(targetCount - currentCount)
        return transferClusterCount(cluster) == targetCount
    end
    cluster.numAnimals = targetCount
    return true
end

local function copyTransferClusterList(source)
    local result = {}
    for _, cluster in ipairs(source or {}) do result[#result + 1] = cluster end
    return result
end

local function buildTransferAdapter(manager, area)
    if manager == nil or type(area) ~= "table" then return nil end
    local descriptor = area.bridgeDescriptor or area.descriptor
    if type(descriptor) ~= "table" then return nil end
    local session = descriptor.session
    local key = descriptor.key or (session ~= nil and session.fieldId) or area.sourceId
    if key == nil then return nil end
    descriptor.transferProviderId = descriptor.transferProviderId or area.transferProviderId or "GoldenHoof.transfer"
    return {
        __derwenHerdingAdapter = true,
        id = tostring(area.areaId or string.format("GoldenHoof:%s", tostring(key))),
        areaId = area.areaId,
        providerId = "GoldenHoof",
        provider = manager,
        key = key,
        descriptor = descriptor,
        session = descriptor.session,
        template = descriptor.template,
        farmId = tonumber(descriptor.farmId or area.farmId or (session ~= nil and session.farmId)) or 0,
        animalTypeIndex = tonumber(descriptor.animalTypeIndex or area.animalTypeIndex),
        transferProviderId = "GoldenHoof.transfer",
        touched = false,
        newSession = false
    }
end

local function snapshotTransferSession(manager, adapter, session)
    local counts = {}
    for _, cluster in ipairs(session.storedClusters or {}) do
        counts[#counts + 1] = {cluster = cluster, count = transferClusterCount(cluster)}
    end
    return {
        manager = manager,
        adapter = adapter,
        session = session,
        storedClusters = copyTransferClusterList(session.storedClusters),
        counts = counts,
        storedAnimalType = session.storedAnimalType,
        clusterCount = session.clusterCount,
        sheepCount = session.sheepCount,
        stockingDensity = session.stockingDensity,
        containsRLRMAnimals = session.containsRLRMAnimals,
        lastGrazingGameTime = session.lastGrazingGameTime,
        lastGrazingMissionTime = session.lastGrazingMissionTime,
        managerHadSession = manager.sessions ~= nil and manager.sessions[session.fieldId] == session,
        welfareDeferred = session.herdingBridgeWelfareDeferred,
        adapterSession = adapter.session,
        adapterTemplate = adapter.template,
        adapterKey = adapter.key,
        adapterNewSession = adapter.newSession,
        descriptorSession = adapter.descriptor ~= nil and adapter.descriptor.session or nil,
        descriptorTemplate = adapter.descriptor ~= nil and adapter.descriptor.template or nil
    }
end

local function restoreStagedTransferExport(token)
    if type(token) ~= "table" or token.stageExport ~= true or type(token.snapshot) ~= "table" then
        return false, "staged export token is invalid"
    end
    local snapshot = token.snapshot
    local manager = snapshot.manager
    local adapter = snapshot.adapter
    local session = snapshot.session
    if manager == nil or adapter == nil or session == nil then return false, "staged export snapshot is incomplete" end

    for _, countState in ipairs(snapshot.counts or {}) do
        setTransferClusterCount(countState.cluster, countState.count)
    end
    session.storedClusters = copyTransferClusterList(snapshot.storedClusters)
    session.storedAnimalType = snapshot.storedAnimalType
    session.clusterCount = snapshot.clusterCount
    session.sheepCount = snapshot.sheepCount
    session.stockingDensity = snapshot.stockingDensity
    session.containsRLRMAnimals = snapshot.containsRLRMAnimals
    session.lastGrazingGameTime = snapshot.lastGrazingGameTime
    session.lastGrazingMissionTime = snapshot.lastGrazingMissionTime
    session.herdingBridgeWelfareDeferred = snapshot.welfareDeferred

    if manager.sessions ~= nil then
        if snapshot.managerHadSession then manager.sessions[session.fieldId] = session else manager.sessions[session.fieldId] = nil end
    end

    adapter.session = session
    adapter.template = nil
    adapter.key = snapshot.adapterKey
    adapter.newSession = snapshot.adapterNewSession
    if adapter.descriptor ~= nil then
        adapter.descriptor.session = session
        adapter.descriptor.template = nil
    end

    if type(manager.finalizeHerdingAdapter) == "function" then
        local ok, result = pcall(manager.finalizeHerdingAdapter, manager, adapter)
        if not ok or result == false then return false, tostring(result or "source restoration finalisation failed") end
    end
    return {session = session, adapter = adapter, restored = true}
end

function transferProvider:isAvailable(context)
    local manager = getManager()
    return manager ~= nil and manager.loaded == true
end

function transferProvider:supports(context)
    if context ~= nil and context.diagnostic == true then return true end
    local animalTypeIndex = context ~= nil and tonumber(context.animalTypeIndex) or nil
    if animalTypeIndex == nil or AnimalType == nil or AnimalType.SHEEP == nil then return true end
    return animalTypeIndex == tonumber(AnimalType.SHEEP), "Golden Hoof transfer endpoint accepts sheep/goat clusters only"
end

function transferProvider:getAreaClusters(context)
    context = context or {}
    local area = context.sourceArea or context.destinationArea or (context.metadata ~= nil and (context.metadata.sourceArea or context.metadata.destinationArea))
    local descriptor = type(area) == "table" and (area.bridgeDescriptor or area.descriptor) or nil
    local session = descriptor ~= nil and descriptor.session or nil
    return copyTransferClusterList(session ~= nil and session.storedClusters or {})
end

function transferProvider:stageExport(context)
    local manager = getManager()
    if g_server == nil then return false, "only the server may stage pasture exports" end
    if manager == nil then return false, "export endpoint unavailable" end
    context = context or {}

    local area = context.sourceArea or (context.metadata ~= nil and context.metadata.sourceArea)
    local adapter = context.sourceAdapter or buildTransferAdapter(manager, area)
    local session = adapter ~= nil and (adapter.session or (adapter.descriptor ~= nil and adapter.descriptor.session)) or nil
    local requests = context.requests or context.clusterRequests
    if adapter == nil or adapter.provider ~= manager then return false, "source grazing-area adapter is unavailable" end
    if session == nil or type(session.storedClusters) ~= "table" or #session.storedClusters == 0 then return false, "source grazing area has no stored clusters" end
    if type(requests) ~= "table" or #requests == 0 then return false, "source export contains no cluster requests" end
    if context.farmId ~= nil and tonumber(session.farmId) ~= tonumber(context.farmId) then return false, "source grazing area belongs to another farm" end

    local byId = {}
    for _, cluster in ipairs(session.storedClusters) do byId[tonumber(cluster.id)] = cluster end
    local aggregated = {}
    local order = {}
    for _, request in ipairs(requests) do
        local clusterId = tonumber(request.clusterId or request.id)
        local amount = math.max(0, math.floor(tonumber(request.numAnimals or request.count) or 0))
        if clusterId == nil or amount <= 0 then return false, "cluster request is invalid" end
        if aggregated[clusterId] == nil then order[#order + 1] = clusterId; aggregated[clusterId] = 0 end
        aggregated[clusterId] = aggregated[clusterId] + amount
    end
    for _, clusterId in ipairs(order) do
        local cluster = byId[clusterId]
        if cluster == nil then return false, string.format("cluster %s is no longer present in the source area", tostring(clusterId)) end
        if transferClusterCount(cluster) < aggregated[clusterId] then return false, string.format("cluster %s does not contain enough animals", tostring(clusterId)) end
    end

    local token = {
        stageExport = true,
        adapter = adapter,
        snapshot = snapshotTransferSession(manager, adapter, session),
        clusters = {},
        context = context,
        fullRemoval = false
    }

    local removeSet = {}
    for _, clusterId in ipairs(order) do
        local cluster = byId[clusterId]
        local amount = aggregated[clusterId]
        local currentCount = transferClusterCount(cluster)
        if amount == currentCount then
            removeSet[cluster] = true
            token.clusters[#token.clusters + 1] = cluster
        else
            if type(cluster.clone) ~= "function" then
                restoreStagedTransferExport(token)
                return false, string.format("cluster %s cannot be split safely", tostring(clusterId))
            end
            local staged = cluster:clone()
            if not setTransferClusterCount(staged, amount) or not setTransferClusterCount(cluster, currentCount - amount) then
                restoreStagedTransferExport(token)
                return false, string.format("cluster %s could not be staged safely", tostring(clusterId))
            end
            token.clusters[#token.clusters + 1] = staged
        end
    end

    local remaining = {}
    for _, cluster in ipairs(session.storedClusters) do
        if not removeSet[cluster] and transferClusterCount(cluster) > 0 then remaining[#remaining + 1] = cluster end
    end
    session.storedClusters = remaining
    token.fullRemoval = #remaining == 0

    if token.fullRemoval then
        if type(manager.detachHerdingSession) ~= "function" then
            restoreStagedTransferExport(token)
            return false, "source detach endpoint unavailable"
        end
        local ok, result = pcall(manager.detachHerdingSession, manager, session, adapter)
        if not ok or result == false then
            restoreStagedTransferExport(token)
            return false, tostring(result or "source grazing area could not be detached")
        end
        adapter.originTemplate = session
        adapter.template = session
        adapter.session = nil
        if adapter.descriptor ~= nil then
            adapter.descriptor.session = nil
            adapter.descriptor.template = session
        end
    else
        adapter.session = session
        if adapter.descriptor ~= nil then adapter.descriptor.session = session end
        local ok, result = pcall(manager.finalizeHerdingAdapter, manager, adapter)
        if not ok or result == false then
            restoreStagedTransferExport(token)
            return false, tostring(result or "source grazing area could not be updated")
        end
    end

    return token
end

function transferProvider:prepareExport(context)
    local manager = getManager()
    if manager == nil or type(manager.prepareHerdingTransferExport) ~= "function" then return false, "export endpoint unavailable" end
    if context ~= nil and type(context.sourcePreparedToken) == "table" then return context.sourcePreparedToken end
    return manager:prepareHerdingTransferExport(context ~= nil and context.sourceAdapter or nil, context ~= nil and context.clusters or nil, context)
end

function transferProvider:commitExport(context, token, destinationCommitToken)
    local manager = getManager()
    if manager == nil then return false, "export commit endpoint unavailable" end
    if type(token) == "table" and token.stageExport == true then
        if token.fullRemoval and type(manager.finalizeHerdingOrigin) == "function" then
            local ok, result = pcall(manager.finalizeHerdingOrigin, manager, token.adapter)
            if not ok or result == false then return false, tostring(result or "source finalisation failed") end
        end
        return {committed = true, adapter = token.adapter, staged = true}
    end
    if type(manager.commitHerdingTransferExport) ~= "function" then return false, "export commit endpoint unavailable" end
    return manager:commitHerdingTransferExport(token, context, destinationCommitToken)
end

function transferProvider:rollbackExport(context, token, reason)
    local manager = getManager()
    if manager == nil then return false, "export rollback endpoint unavailable" end
    if type(token) == "table" and token.stageExport == true then return restoreStagedTransferExport(token) end
    if type(manager.rollbackHerdingTransferExport) ~= "function" then return false, "export rollback endpoint unavailable" end
    return manager:rollbackHerdingTransferExport(token, context, reason)
end

function transferProvider:prepareImport(context)
    local manager = getManager()
    if manager == nil or type(manager.prepareHerdingTransferImport) ~= "function" then return false, "import endpoint unavailable" end
    context = context or {}
    local area = context.destinationArea or (context.metadata ~= nil and context.metadata.destinationArea)
    local adapter = context.destinationAdapter or buildTransferAdapter(manager, area)
    return manager:prepareHerdingTransferImport(adapter, context.clusters, context)
end

function transferProvider:commitImport(context, token)
    local manager = getManager()
    if manager == nil or type(manager.commitHerdingTransferImport) ~= "function" then return false, "import commit endpoint unavailable" end
    return manager:commitHerdingTransferImport(token, context)
end

function transferProvider:rollbackImport(context, token, commitToken, reason)
    local manager = getManager()
    if manager == nil or type(manager.rollbackHerdingTransferImport) ~= "function" then return false, "import rollback endpoint unavailable" end
    return manager:rollbackHerdingTransferImport(token, context, commitToken, reason)
end

local grazingAreaProvider = {}


local function buildHerdingDescriptorForSession(manager, session)
    if manager == nil or session == nil then
        return nil
    end

    local animalTypeIndex = nil
    if type(manager.getHerdingAnimalTypeIndex) == "function" then
        animalTypeIndex = manager:getHerdingAnimalTypeIndex(session)
    end

    return {
        key = session.fieldId,
        session = session,
        farmId = session.farmId,
        animalTypeIndex = animalTypeIndex,
        originX = session.originX,
        originY = session.originY,
        originZ = session.originZ,
        kind = "field"
    }
end

local function buildCommonAreaSnapshot(descriptor)
    if type(descriptor) ~= "table" then
        return nil
    end

    local session = descriptor.session
    local farmId = math.max(0, math.floor(asNumber(descriptor.farmId or (session ~= nil and session.farmId), 0)))
    local fieldId = math.floor(asNumber(descriptor.fieldId or descriptor.key or (session ~= nil and session.fieldId), 0))
    local animalCount = math.max(0, math.floor(asNumber(session ~= nil and session.sheepCount, 0)))

    return {
        areaId = string.format("goldenHoof:%d:field:%d", farmId, fieldId),
        providerId = "GoldenHoof.area",
        sourceType = "GOLDEN_HOOF_FIELD",
        sourceId = fieldId,
        farmId = farmId,
        locationType = "field",
        active = session ~= nil,
        destinationState = session ~= nil and "active" or "available",
        hasAnimals = animalCount > 0,
        animalCount = animalCount,
        animalTypeIndex = asNumber(descriptor.animalTypeIndex, nil),
        originX = asNumber(descriptor.originX or (session ~= nil and session.originX), 0),
        originY = asNumber(descriptor.originY or (session ~= nil and session.originY), 0),
        originZ = asNumber(descriptor.originZ or (session ~= nil and session.originZ), 0),
        canAcceptAnimals = true,
        bridgeProviderId = "GoldenHoof",
        transferProviderId = "GoldenHoof.transfer",
        bridgeDescriptor = descriptor
    }
end

function grazingAreaProvider:isAvailable(context)
    local manager = getManager()
    return manager ~= nil and manager.loaded == true
end

function grazingAreaProvider:supports(context)
    local animalTypeIndex = context ~= nil and tonumber(context.animalTypeIndex) or nil
    if animalTypeIndex == nil or AnimalType == nil or AnimalType.SHEEP == nil then
        return true
    end
    return animalTypeIndex == tonumber(AnimalType.SHEEP), "Golden Hoof accepts sheep/goat clusters only"
end

function grazingAreaProvider:getAreas(context)
    local manager = getManager()
    local result = {}
    if manager == nil or type(manager.getHerdingSessions) ~= "function" then
        return result
    end

    local farmId = context ~= nil and tonumber(context.farmId) or nil
    local animalTypeIndex = context ~= nil and tonumber(context.animalTypeIndex) or nil
    local sessions = manager:getHerdingSessions(farmId, animalTypeIndex) or {}
    for _, session in ipairs(sessions) do
        local snapshot = buildCommonAreaSnapshot(buildHerdingDescriptorForSession(manager, session))
        if snapshot ~= nil then
            result[#result + 1] = snapshot
        end
    end
    table.sort(result, function(left, right)
        return tostring(left.areaId) < tostring(right.areaId)
    end)
    return result
end

function grazingAreaProvider:getAreaAtWorldPosition(context)
    local manager = getManager()
    if manager == nil or type(manager.getHerdingSessionAtPosition) ~= "function" then
        return nil
    end

    context = context or {}
    local session = manager:getHerdingSessionAtPosition(
        tonumber(context.worldX or context.x),
        tonumber(context.worldZ or context.z),
        tonumber(context.farmId),
        tonumber(context.animalTypeIndex)
    )
    return buildCommonAreaSnapshot(buildHerdingDescriptorForSession(manager, session))
end

function grazingAreaProvider:getDestinationAtWorldPosition(context)
    local manager = getManager()
    if manager == nil or type(manager.getHerdingDestinationDescriptor) ~= "function" then
        return nil
    end

    context = context or {}
    local descriptor = manager:getHerdingDestinationDescriptor(
        tonumber(context.worldX or context.x),
        tonumber(context.worldZ or context.z),
        tonumber(context.farmId),
        tonumber(context.animalTypeIndex)
    )
    return buildCommonAreaSnapshot(descriptor)
end

function grazingAreaProvider:containsWorldPosition(context)
    return self:getAreaAtWorldPosition(context) ~= nil
end

if g_derwenFarming ~= nil then
    g_derwenFarming:registerMod(MOD_ID, MOD_VERSION, {
        displayName = "Golden Hoof",
        integrationStage = "transferTransactionV2"
    })
    g_derwenFarming:registerCapabilityOwner("grazing.field", MOD_ID, 1, {
        description = "Read-only Golden Hoof grazing-field state and entry facts"
    })
    g_derwenFarming:registerCapabilityOwner("sward.field", MOD_ID, 1, {
        description = "Read-only Golden Hoof crop-cover and forage state"
    })
    g_derwenFarming:registerCapabilityOwner("grazing.area", "DerwenFarming", 1, {
        description = "Common read-only grazing-area and destination discovery contract", multiProvider = true
    })
    g_derwenFarming:registerCapabilityOwner("animal.transfer.endpoint", "DerwenFarming", 2, {
        description = "Server-authoritative transactional animal-cluster transfer endpoints", multiProvider = true
    })
    g_derwenFarming:registerProvider({
        capability = "grazing.field",
        providerId = "GoldenHoof.field",
        ownerMod = MOD_ID,
        providerVersion = MOD_VERSION,
        contractVersion = 1,
        priority = 100,
        implementation = fieldProvider,
        metadata = {readOnly = true, serverMutation = false}
    })
    g_derwenFarming:registerProvider({
        capability = "sward.field",
        providerId = "GoldenHoof.sward",
        ownerMod = MOD_ID,
        providerVersion = MOD_VERSION,
        contractVersion = 1,
        priority = 100,
        implementation = swardProvider,
        metadata = {readOnly = true, serverMutation = false}
    })
    g_derwenFarming:registerProvider({
        capability = "animal.transfer.endpoint",
        providerId = "GoldenHoof.transfer",
        ownerMod = MOD_ID,
        providerVersion = MOD_VERSION,
        contractVersion = 2,
        priority = 100,
        implementation = transferProvider,
        metadata = {serverMutation = true, transactional = true, stagedExport = true, bridgeProviderId = "GoldenHoof"}
    })
    g_derwenFarming:registerProvider({
        capability = "grazing.area",
        providerId = "GoldenHoof.area",
        ownerMod = MOD_ID,
        providerVersion = MOD_VERSION,
        contractVersion = 1,
        priority = 100,
        implementation = grazingAreaProvider,
        metadata = {readOnly = true, serverMutation = false, bridgeDiscovery = true, bridgeProviderId = "GoldenHoof"}
    })
end
