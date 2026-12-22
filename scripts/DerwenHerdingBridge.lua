-- Shared compatibility bridge for Animal Herding Lite.
-- Loaded by Golden Hoof and Freeform Pastures; the singleton guard prevents duplicate hooks.

local globalRoot = _G
local globalMeta = getmetatable(_G)
if globalMeta ~= nil and type(globalMeta.__index) == "table" then
    globalRoot = globalMeta.__index
end
local Bridge = rawget(globalRoot, "DerwenHerdingBridge")

if Bridge == nil then
    Bridge = {
        VERSION = "0.5.0.0",
        providers = {},
        providerOrder = {},
        adapters = {},
        originAdapters = {},
        touchedAdapters = {},
        installed = false,
        loadMapSeen = false,
        installRetryTimer = 0,
        saveHookInstalled = false,
        inputEventRefreshed = false,
        sharedAreaContractLogged = false,
        sharedTransferContractLogged = false,
        activeStopTransaction = nil,
        transferSequence = 0
    }
    globalRoot.DerwenHerdingBridge = Bridge

    local function bridgeLog(text, ...)
        Logging.info("[DerwenHerdingBridge] " .. tostring(text), ...)
    end

    local function bridgeWarning(text, ...)
        Logging.warning("[DerwenHerdingBridge] " .. tostring(text), ...)
    end

    local function safeDeleteNode(node)
        if node ~= nil and node ~= 0 and node ~= getRootNode() then
            pcall(delete, node)
        end
    end

    local function copyArray(source)
        local result = {}
        for _, value in pairs(source or {}) do
            result[#result + 1] = value
        end
        return result
    end

    local function tableContainsIdentity(list, value)
        for _, entry in ipairs(list or {}) do
            if entry == value then return true end
        end
        return false
    end

    local function getLogicalAnimalCount(clusters)
        local count = 0
        for _, cluster in ipairs(clusters or {}) do
            count = count + math.max(1, math.floor(tonumber(cluster ~= nil and cluster.numAnimals or nil) or 1))
        end
        return count
    end


    function Bridge:getIntegrationAPI()
        return rawget(globalRoot, "g_derwenFarming") or rawget(globalRoot, "DerwenFarming")
    end

    function Bridge:getSharedAreaProviders()
        local api = self:getIntegrationAPI()
        if api == nil or type(api.getProviders) ~= "function" then
            return nil, {}
        end

        local providers = api:getProviders("grazing.area", false) or {}
        if #providers > 0 and self.sharedAreaContractLogged ~= true then
            self.sharedAreaContractLogged = true
            bridgeLog("Shared grazing-area contract active with %d provider(s)", #providers)
        end
        return api, providers
    end

    function Bridge:getAdapterFromSharedArea(area)
        if type(area) ~= "table" then return nil end
        local providerId = area.bridgeProviderId
        local descriptor = area.bridgeDescriptor
        if providerId == nil or type(descriptor) ~= "table" then return nil end

        local adapter = self:getOrCreateAdapter(providerId, descriptor)
        if adapter ~= nil then
            adapter.areaId = area.areaId or adapter.areaId
            adapter.sharedAreaProviderId = area.providerId or adapter.sharedAreaProviderId
            adapter.transferProviderId = area.transferProviderId or adapter.transferProviderId
        end
        return adapter
    end

    function Bridge:callSharedAreaProvider(api, entry, methodName, context)
        if api == nil or entry == nil then return false, nil end
        local ok, value = api:callProvider(
            "grazing.area",
            entry.providerId,
            methodName,
            nil,
            context or {}
        )
        return ok == true, value
    end

    function Bridge:getSharedAreaAdapters(methodName, context)
        local api, providers = self:getSharedAreaProviders()
        local result = {}
        local seen = {}
        local handledProviders = {}
        for _, entry in ipairs(providers or {}) do
            local ok, value = self:callSharedAreaProvider(api, entry, methodName, context)
            if ok then
                local bridgeProviderId = entry.metadata ~= nil and entry.metadata.bridgeProviderId or nil
                if bridgeProviderId ~= nil then
                    handledProviders[tostring(bridgeProviderId)] = true
                end
                local values = methodName == "getAreas" and (type(value) == "table" and value or {}) or {value}
                for _, area in ipairs(values) do
                    local adapter = self:getAdapterFromSharedArea(area)
                    if adapter ~= nil and not seen[adapter.id] then
                        seen[adapter.id] = true
                        result[#result + 1] = adapter
                    end
                end
            end
        end
        return result, #(providers or {}) > 0, handledProviders
    end

    function Bridge:registerProvider(providerId, provider)
        if providerId == nil or provider == nil then return end
        providerId = tostring(providerId)
        if self.providers[providerId] == nil then
            self.providerOrder[#self.providerOrder + 1] = providerId
        end
        self.providers[providerId] = provider
        provider.herdingBridgeProviderId = providerId
        provider.transferProviderId = provider.transferProviderId or (providerId .. ".transfer")
        bridgeLog("Registered provider %s version=%s", providerId, tostring(provider.VERSION or "unknown"))
    end

    function Bridge:getProvider(providerId)
        return self.providers[tostring(providerId or "")]
    end

    function Bridge:makeAdapterId(providerId, key)
        return string.format("DERWEN_HERDING:%s:%s", tostring(providerId), tostring(key))
    end

    function Bridge:createAdapterRoot(adapter)
        if adapter.rootNode ~= nil and adapter.rootNode ~= 0 then return end
        if createTransformGroup == nil then
            adapter.rootNode = getRootNode()
            return
        end

        local safeName = tostring(adapter.id):gsub("[^%w_]", "_")
        local node = createTransformGroup("DerwenHerdingAdapter_" .. safeName)
        if node ~= nil and node ~= 0 then
            link(getRootNode(), node)
            adapter.rootNode = node
        else
            adapter.rootNode = getRootNode()
        end
        self:updateAdapterRoot(adapter)
    end

    function Bridge:updateAdapterRoot(adapter)
        if adapter == nil or adapter.rootNode == nil or adapter.rootNode == 0 or adapter.rootNode == getRootNode() then return end
        local descriptor = adapter.descriptor or {}
        local session = adapter.session or adapter.template or descriptor.session
        local x = tonumber(descriptor.originX) or tonumber(session ~= nil and session.originX or nil) or 0
        local y = tonumber(descriptor.originY) or tonumber(session ~= nil and session.originY or nil) or 0
        local z = tonumber(descriptor.originZ) or tonumber(session ~= nil and session.originZ or nil) or 0
        setTranslation(adapter.rootNode, x, y, z)
    end

    function Bridge:getOrCreateAdapter(providerId, descriptor)
        local provider = self:getProvider(providerId)
        if provider == nil or descriptor == nil then return nil end

        local key = descriptor.key
        if key == nil and descriptor.session ~= nil then key = descriptor.session.fieldId end
        if key == nil then return nil end

        local id = self:makeAdapterId(providerId, key)
        local adapter = self.adapters[id]
        if adapter == nil then
            adapter = {
                __derwenHerdingAdapter = true,
                id = id,
                providerId = providerId,
                provider = provider,
                key = key,
                descriptor = descriptor,
                session = descriptor.session,
                template = descriptor.template,
                farmId = tonumber(descriptor.farmId) or tonumber(descriptor.session ~= nil and descriptor.session.farmId or nil) or 0,
                animalTypeIndex = tonumber(descriptor.animalTypeIndex),
                transferProviderId = descriptor.transferProviderId or provider.transferProviderId,
                touched = false,
                newSession = false
            }

            function adapter:getUniqueId()
                return self.id
            end

            function adapter:getOwnerFarmId()
                return tonumber(self.farmId) or 0
            end

            function adapter:getAnimalTypeIndex()
                if self.animalTypeIndex == nil and self.provider ~= nil and self.provider.getHerdingAnimalTypeIndex ~= nil then
                    self.animalTypeIndex = self.provider:getHerdingAnimalTypeIndex(self.session or self.template)
                end
                return tonumber(self.animalTypeIndex) or 0
            end

            function adapter:getNumOfFreeAnimalSlots()
                return 1000000
            end

            function adapter:getIsInAnimalDeliveryArea(x, z)
                if self.provider == nil or self.provider.isHerdingPointInAdapter == nil then return false end
                local ok, result = pcall(self.provider.isHerdingPointInAdapter, self.provider, self, x, z)
                return ok and result == true
            end

            function adapter:getClusterSystem()
                return nil
            end

            function adapter:addCluster(cluster)
                return Bridge:addClusterToAdapter(self, cluster)
            end

            function adapter:toggleHerding(animals)
                return Bridge:startFromAdapter(self, animals)
            end

            self.adapters[id] = adapter
            self:createAdapterRoot(adapter)
        else
            adapter.provider = provider
            adapter.descriptor = descriptor
            adapter.session = descriptor.session or adapter.session
            adapter.template = descriptor.template or adapter.template
            adapter.farmId = tonumber(descriptor.farmId) or tonumber(adapter.session ~= nil and adapter.session.farmId or nil) or adapter.farmId
            adapter.animalTypeIndex = tonumber(descriptor.animalTypeIndex) or adapter.animalTypeIndex
            adapter.transferProviderId = descriptor.transferProviderId or provider.transferProviderId or adapter.transferProviderId
            self:updateAdapterRoot(adapter)
        end

        return adapter
    end

    function Bridge:getSessionDescriptor(providerId, session)
        local provider = self:getProvider(providerId)
        if provider == nil or session == nil then return nil end
        local animalTypeIndex = nil
        if provider.getHerdingAnimalTypeIndex ~= nil then
            animalTypeIndex = provider:getHerdingAnimalTypeIndex(session)
        end
        return {
            key = session.fieldId,
            session = session,
            farmId = session.farmId,
            animalTypeIndex = animalTypeIndex,
            originX = session.originX,
            originY = session.originY,
            originZ = session.originZ,
            kind = session.isPaddock == true and "paddock" or "field",
            transferProviderId = provider.transferProviderId
        }
    end

    function Bridge:getAdapterForSession(providerId, session)
        return self:getOrCreateAdapter(providerId, self:getSessionDescriptor(providerId, session))
    end

    function Bridge:getAdapterBySessionKey(providerId, sessionKey, farmId)
        local provider = self:getProvider(providerId)
        if provider == nil or provider.getHerdingSessionByKey == nil then return nil end
        local session = provider:getHerdingSessionByKey(sessionKey, farmId)
        if session == nil then return nil end
        return self:getAdapterForSession(providerId, session)
    end

    function Bridge:getExistingAdapters(farmId, animalTypeIndex)
        local result = {}
        local seen = {}

        local sharedAdapters = self:getSharedAreaAdapters("getAreas", {
            farmId = farmId,
            animalTypeIndex = animalTypeIndex,
            consumer = "DerwenHerdingBridge"
        })
        for _, adapter in ipairs(sharedAdapters or {}) do
            if adapter ~= nil and not seen[adapter.id] then
                seen[adapter.id] = true
                result[#result + 1] = adapter
            end
        end

        -- Compatibility fallback and parity guard. Legacy provider discovery is
        -- retained until the later transfer-service phase, with identity
        -- deduplication preventing duplicate adapters.
        for _, providerId in ipairs(self.providerOrder) do
            local provider = self.providers[providerId]
            if provider ~= nil and provider.getHerdingSessions ~= nil then
                local ok, sessions = pcall(provider.getHerdingSessions, provider, farmId, animalTypeIndex)
                if ok and type(sessions) == "table" then
                    for _, session in ipairs(sessions) do
                        local adapter = self:getAdapterForSession(providerId, session)
                        if adapter ~= nil and not seen[adapter.id] then
                            seen[adapter.id] = true
                            result[#result + 1] = adapter
                        end
                    end
                end
            end
        end

        if farmId == nil then
            for _, origin in pairs(self.originAdapters) do
                if origin ~= nil and (animalTypeIndex == nil or tonumber(origin:getAnimalTypeIndex()) == tonumber(animalTypeIndex)) and not seen[origin.id] then
                    seen[origin.id] = true
                    result[#result + 1] = origin
                end
            end
        else
            local origin = self.originAdapters[tonumber(farmId) or 0]
            if origin ~= nil and (animalTypeIndex == nil or tonumber(origin:getAnimalTypeIndex()) == tonumber(animalTypeIndex)) and not seen[origin.id] then
                result[#result + 1] = origin
            end
        end

        return result
    end

    function Bridge:findSourceAdapter(node, animalTypeIndex, farmId)
        if farmId == nil and g_localPlayer ~= nil then farmId = g_localPlayer.farmId end
        if node == nil then
            if g_currentMission ~= nil and g_currentMission.controlledVehicle ~= nil then
                node = g_currentMission.controlledVehicle.rootNode
            elseif g_localPlayer ~= nil then
                node = g_localPlayer.rootNode
            end
        end
        if node == nil or node == 0 then return nil end

        local x, _, z = getWorldTranslation(node)

        local sharedAdapters = self:getSharedAreaAdapters("getAreaAtWorldPosition", {
            worldX = x,
            worldZ = z,
            farmId = farmId,
            animalTypeIndex = animalTypeIndex,
            consumer = "DerwenHerdingBridge"
        })
        if sharedAdapters ~= nil and sharedAdapters[1] ~= nil then
            return sharedAdapters[1]
        end

        for _, providerId in ipairs(self.providerOrder) do
            local provider = self.providers[providerId]
            if provider ~= nil and provider.getHerdingSessionAtPosition ~= nil then
                local ok, session = pcall(provider.getHerdingSessionAtPosition, provider, x, z, farmId, animalTypeIndex)
                if ok and session ~= nil then
                    return self:getAdapterForSession(providerId, session)
                end
            end
        end
        return nil
    end

    local function getRecordAnimalCount(cluster)
        if cluster == nil then return 0 end
        if type(cluster.getNumAnimals) == "function" then
            local ok, result = pcall(cluster.getNumAnimals, cluster)
            if ok and result ~= nil then return math.max(1, math.floor(tonumber(result) or 1)) end
        end
        if cluster.isIndividual == true then return 1 end
        return math.max(1, math.floor(tonumber(cluster.numAnimals) or 1))
    end

    local function cloneClusterWithCount(cluster, count)
        local result = {}
        for key, value in pairs(cluster or {}) do result[key] = value end
        setmetatable(result, getmetatable(cluster))
        result.numAnimals = math.max(1, math.floor(tonumber(count) or 1))
        return result
    end

    function Bridge:expandHerdingStartRecords(records)
        local expanded = {}
        local genericCount = 0
        local genericLogical = 0

        for _, record in ipairs(records or {}) do
            local cluster = record ~= nil and record.cluster or nil
            if cluster ~= nil and cluster.isIndividual ~= true then
                genericCount = genericCount + 1
                genericLogical = genericLogical + getRecordAnimalCount(cluster)
            end
        end

        -- Vanilla grouped clusters can represent many logical animals. Keep the
        -- moving flock readable without losing count: every cluster receives at
        -- least one visual and up to 25 generic visuals are shared across them.
        local genericBudget = math.max(genericCount, math.min(25, genericLogical))
        local genericRemaining = genericCount

        for _, record in ipairs(records or {}) do
            local cluster = record ~= nil and record.cluster or nil
            if cluster ~= nil then
                if cluster.isIndividual == true then
                    expanded[#expanded + 1] = record
                else
                    local logicalCount = getRecordAnimalCount(cluster)
                    local reserveForOthers = math.max(0, genericRemaining - 1)
                    local available = math.max(1, genericBudget - reserveForOthers)
                    local visualCount = math.max(1, math.min(logicalCount, available))
                    genericBudget = math.max(0, genericBudget - visualCount)
                    genericRemaining = math.max(0, genericRemaining - 1)

                    local baseCount = math.floor(logicalCount / visualCount)
                    local remainder = logicalCount - baseCount * visualCount

                    for visualIndex = 1, visualCount do
                        local share = baseCount + (visualIndex <= remainder and 1 or 0)
                        local expandedRecord = {}
                        for key, value in pairs(record) do expandedRecord[key] = value end
                        expandedRecord.cluster = visualCount == 1 and cluster or cloneClusterWithCount(cluster, share)

                        if visualCount > 1 then
                            local angle = ((visualIndex - 1) / visualCount) * math.pi * 2
                            local radius = 0.8 + math.floor((visualIndex - 1) / 8) * 0.55
                            expandedRecord.x = (tonumber(record.x) or 0) + math.sin(angle) * radius
                            expandedRecord.z = (tonumber(record.z) or 0) + math.cos(angle) * radius
                        end

                        expanded[#expanded + 1] = expandedRecord
                    end
                end
            end
        end

        return expanded
    end

    function Bridge:getVisualRecordData(record)
        local cluster = record ~= nil and record.cluster or nil
        if cluster == nil or g_currentMission == nil or g_currentMission.animalSystem == nil then return nil, nil end

        local animalTypeIndex = tonumber(record.animalTypeIndex)
        if animalTypeIndex == nil and cluster.subTypeIndex ~= nil and g_currentMission.animalSystem.getTypeIndexBySubTypeIndex ~= nil then
            local okType, result = pcall(g_currentMission.animalSystem.getTypeIndexBySubTypeIndex, g_currentMission.animalSystem, cluster.subTypeIndex)
            if okType then animalTypeIndex = tonumber(result) end
        end

        local visualAnimalIndex = tonumber(record.visualAnimalIndex)
        if visualAnimalIndex == nil and cluster.subTypeIndex ~= nil and g_currentMission.animalSystem.getVisualByAge ~= nil then
            local age = tonumber(cluster.age) or 0
            if type(cluster.getAge) == "function" then
                local okAge, result = pcall(cluster.getAge, cluster)
                if okAge and result ~= nil then age = tonumber(result) or age end
            end
            local okVisual, visual = pcall(g_currentMission.animalSystem.getVisualByAge, g_currentMission.animalSystem, cluster.subTypeIndex, age)
            if okVisual and visual ~= nil then visualAnimalIndex = tonumber(visual.visualAnimalIndex) end
        end

        return animalTypeIndex, visualAnimalIndex
    end

    function Bridge:createHerdableFromRecord(adapter, record)
        if HerdableAnimal == nil or g_animalManager == nil then return nil, "Animal Herding Lite is not ready" end
        local cluster = record ~= nil and record.cluster or nil
        if cluster == nil then return nil, "missing animal cluster" end

        local animalTypeIndex, visualAnimalIndex = self:getVisualRecordData(record)
        if animalTypeIndex == nil or visualAnimalIndex == nil then
            return nil, string.format("visual data unavailable for subtype %s", tostring(cluster.subTypeIndex))
        end

        local cache = g_animalManager:getVisualAnimalFromCache(animalTypeIndex, visualAnimalIndex)
        if cache == nil or cache.root == nil or cache.root == 0 then
            return nil, string.format("Animal Herding Lite cache unavailable for type=%s visual=%s", tostring(animalTypeIndex), tostring(visualAnimalIndex))
        end

        local node = clone(cache.root, false, false, false)
        if node == nil or node == 0 then return nil, "could not clone the animal model" end
        link(getRootNode(), node)
        setVisibility(node, true)

        local animal = nil
        local ok, err = pcall(function()
            local shaderNode = I3DUtil.indexToObject(node, cache.shader)
            local meshNode = I3DUtil.indexToObject(node, cache.mesh)
            local skeletonNode = I3DUtil.indexToObject(node, cache.skeleton)
            if meshNode == nil or meshNode == 0 or skeletonNode == nil or skeletonNode == 0 then
                error("the cached animal model has an invalid mesh or skeleton node")
            end

            local proxyNode = cache.proxy ~= nil and I3DUtil.indexToObject(node, cache.proxy) or nil
            local skinNode = getChildAt(skeletonNode, 0)
            local animationSet = getAnimCharacterSet(cache.animationUsesSkeleton and skeletonNode or skinNode)
            local tile = record.tile or record.textureTile or {}
            local tileX = tonumber(tile.x) or (cache.tiles ~= nil and tonumber(cache.tiles.x)) or 1
            local tileY = tonumber(tile.y) or (cache.tiles ~= nil and tonumber(cache.tiles.y)) or 1
            local tileZ = tonumber(tile.z) or 0
            local tileW = tonumber(tile.w) or 0

            I3DUtil.setShaderParameterRec(meshNode, "atlasInvSizeAndOffsetUV", tileX, tileY, tileZ, tileW, false)

            animal = HerdableAnimal.new(adapter.id, node, meshNode, shaderNode, skinNode, animationSet, cache.animation, proxyNode)
            animal:setCluster(cluster)
            animal:setPosition(tonumber(record.x) or 0, tonumber(record.y) or 0, tonumber(record.z) or 0)
            animal:setRotation(tonumber(record.rx) or 0, tonumber(record.ry) or 0, tonumber(record.rz) or 0)
            animal:setHotspotIcon(animalTypeIndex)
            animal:setHotspotFarmId(adapter:getOwnerFarmId())
            animal:validateSpeed(animalTypeIndex)
            animal:applyAnimationNames()
            animal:applyLocomotionSpeeds(cache)
            animal:createCollisionController(cache.navMeshAgent.height, cache.navMeshAgent.radius, animalTypeIndex)
            animal:setData(visualAnimalIndex, tileX, tileY, tileZ, tileW)
            animal:updatePosition()
            animal:updateRotation()

            -- Only full RLRM Animal objects can drive RLRM's ear-tag wrapper.
            -- Generic clusters restored by Golden Hoof/Freeform are intentionally
            -- skipped; RLRM converts them back to individual animals when they
            -- enter a real husbandry or trailer.
            local hasRLRMVisualContract = cluster.isIndividual == true
                and cluster.uniqueId ~= nil
                and type(cluster.getMarked) == "function"
                and type(cluster.getBirthday) == "function"

            if hasRLRMVisualContract and g_animalManager.applyRLVisuals ~= nil then
                cluster.monitor = type(cluster.monitor) == "table" and cluster.monitor or { active = false }
                cluster.monitor.active = cluster.monitor.active == true
                if cluster.marks == nil and type(cluster.getDefaultMarks) == "function" then
                    local okMarks, marks = pcall(cluster.getDefaultMarks, cluster)
                    if okMarks then cluster.marks = marks end
                end
                local okVisual, visualError = pcall(g_animalManager.applyRLVisuals, g_animalManager, animal)
                if not okVisual then
                    bridgeWarning("RLRM visual wrapper was skipped for subtype=%s: %s", tostring(cluster.subTypeIndex), tostring(visualError))
                end
            end
        end)

        if not ok then
            if animal ~= nil then
                pcall(animal.delete, animal)
            elseif node ~= nil and node ~= 0 then
                pcall(delete, node)
            end
            return nil, err
        end

        return animal, nil
    end

    function Bridge:startFromAdapter(adapter, animals)
        if g_server == nil or adapter == nil or adapter.provider == nil then return end
        animals = animals or {}
        local provider = adapter.provider
        local session = adapter.session or adapter.template
        if session == nil then
            bridgeWarning("Cannot start herding from %s because its grazing session is unavailable", tostring(adapter.id))
            return
        end

        if provider.prepareHerdingStart == nil then return end
        local okPrepare, recordsOrReason, prepareReason = pcall(provider.prepareHerdingStart, provider, session)
        if not okPrepare or type(recordsOrReason) ~= "table" or #recordsOrReason == 0 then
            bridgeWarning("Could not prepare animals for %s: %s", tostring(adapter.id), tostring(prepareReason or recordsOrReason))
            if g_currentMission ~= nil and g_currentMission.showBlinkingWarning ~= nil then
                g_currentMission:showBlinkingWarning("The grazing animals could not be prepared for manual herding", 3500)
            end
            return
        end

        local records = self:expandHerdingStartRecords(recordsOrReason)
        local created = {}
        local conversionError = nil

        for _, record in ipairs(records) do
            record.animalTypeIndex = tonumber(record.animalTypeIndex) or tonumber(adapter.animalTypeIndex)
            local animal, reason = self:createHerdableFromRecord(adapter, record)
            if animal == nil then
                conversionError = reason or "unknown conversion error"
                break
            end
            created[#created + 1] = animal
        end

        if conversionError ~= nil or #created == 0 then
            for _, animal in ipairs(created) do pcall(animal.delete, animal) end
            bridgeWarning("Direct Animal Herding Lite conversion failed for %s: %s; source session retained", tostring(adapter.id), tostring(conversionError or "no herdable animals were created"))
            if g_currentMission ~= nil and g_currentMission.showBlinkingWarning ~= nil then
                g_currentMission:showBlinkingWarning("Manual herding could not start; the pasture animals were left safely in place", 4000)
            end
            return
        end

        local expectedLogical = getLogicalAnimalCount(session.storedClusters)
        if expectedLogical <= 0 then expectedLogical = math.max(1, math.floor(tonumber(session.sheepCount) or 1)) end
        local createdClusters = {}
        for _, animal in ipairs(created) do createdClusters[#createdClusters + 1] = animal.cluster end
        local createdLogical = getLogicalAnimalCount(createdClusters)
        if createdLogical ~= expectedLogical then
            bridgeWarning("Herding conversion for %s represented %d of %d logical animals; source session retained to prevent animal loss", tostring(adapter.id), createdLogical, expectedLogical)
            for _, animal in ipairs(created) do pcall(animal.delete, animal) end
            if g_currentMission ~= nil and g_currentMission.showBlinkingWarning ~= nil then
                g_currentMission:showBlinkingWarning(string.format("Only %d of %d animals could be represented; herding was cancelled safely", createdLogical, expectedLogical), 4500)
            end
            return
        end

        local okDetach, detachResult = pcall(provider.detachHerdingSession, provider, session, adapter)
        if not okDetach or detachResult == false then
            bridgeWarning("Could not detach source grazing session %s; deleting herdable animals to prevent duplication", tostring(adapter.id))
            for _, animal in ipairs(created) do pcall(animal.delete, animal) end
            return
        end

        adapter.originTemplate = session
        adapter.template = session
        adapter.session = nil
        adapter.descriptor.session = nil
        adapter.descriptor.template = session
        adapter.farmId = tonumber(session.farmId) or adapter.farmId
        self.originAdapters[adapter.farmId] = adapter

        for _, animal in ipairs(created) do
            animal.placeable = adapter.id
            animals[#animals + 1] = animal
        end

        bridgeLog("Manual herding started directly from %s: farm=%s herdableVisuals=%d logicalAnimals=%d", tostring(adapter.id), tostring(adapter.farmId), #created, expectedLogical)
    end

    function Bridge:addClusterToAdapter(adapter, cluster)
        if adapter == nil or adapter.provider == nil or cluster == nil then return false end

        local activeTransaction = self.activeStopTransaction
        local activeOrigin = activeTransaction ~= nil and self.originAdapters[tonumber(activeTransaction.farmId) or 0] or nil
        if activeTransaction ~= nil and activeOrigin ~= nil and activeOrigin.transferProviderId ~= nil and adapter.transferProviderId ~= nil
            and g_derwenFarming ~= nil and type(g_derwenFarming.executeTransferTransaction) == "function" then
            local group = activeTransaction.groups[adapter.id]
            if group == nil then
                group = { adapter = adapter, clusters = {} }
                activeTransaction.groups[adapter.id] = group
            end
            group.clusters[#group.clusters + 1] = cluster
            return true
        end

        if adapter.provider.acceptHerdingCluster == nil then return false end

        local ok, sessionOrReason, detail = pcall(adapter.provider.acceptHerdingCluster, adapter.provider, adapter, cluster)
        if not ok or sessionOrReason == false or sessionOrReason == nil then
            bridgeWarning("Provider %s rejected a herded animal for %s: %s", tostring(adapter.providerId), tostring(adapter.id), tostring(detail or sessionOrReason))

            local origin = self.originAdapters[tonumber(adapter.farmId) or 0]
            if origin ~= nil and origin ~= adapter and origin.provider ~= nil and origin.provider.acceptHerdingCluster ~= nil then
                local okFallback, fallbackSession = pcall(origin.provider.acceptHerdingCluster, origin.provider, origin, cluster)
                if okFallback and type(fallbackSession) == "table" then
                    origin.session = fallbackSession
                    origin.template = nil
                    origin.descriptor.session = fallbackSession
                    origin.touched = true
                    self.touchedAdapters[origin] = true
                    bridgeWarning("The rejected animal was returned to its original Derwen pasture instead")
                    return true
                end
            end

            if g_currentMission ~= nil and g_currentMission.husbandrySystem ~= nil then
                local realPlaceables = g_currentMission.husbandrySystem:getPlaceablesByFarm(adapter.farmId, adapter:getAnimalTypeIndex())
                for _, placeable in pairs(realPlaceables or {}) do
                    if placeable ~= nil and placeable.__derwenHerdingAdapter ~= true and placeable.addCluster ~= nil and (placeable.getNumOfFreeAnimalSlots == nil
                        or placeable:getNumOfFreeAnimalSlots() > 0) then
                        local okReal = pcall(placeable.addCluster, placeable, cluster)
                        if okReal then
                            local clusterSystem = placeable.getClusterSystem ~= nil and placeable:getClusterSystem() or nil
                            if clusterSystem ~= nil and clusterSystem.updateNow ~= nil then pcall(clusterSystem.updateNow, clusterSystem) end
                            bridgeWarning("The rejected animal was returned to a conventional husbandry instead")
                            return true
                        end
                    end
                end
            end

            bridgeWarning("CRITICAL: no safe destination accepted a rejected herded cluster")
            return false
        end

        if type(sessionOrReason) == "table" then
            adapter.session = sessionOrReason
            adapter.template = nil
            adapter.descriptor.session = sessionOrReason
            adapter.farmId = tonumber(sessionOrReason.farmId) or adapter.farmId
            self:updateAdapterRoot(adapter)
        end

        adapter.touched = true
        self.touchedAdapters[adapter] = true
        return true
    end


    function Bridge:commitStagedTransferGroup(stopTransaction, group)
        if stopTransaction == nil or group == nil or group.adapter == nil or #group.clusters == 0 then return true end
        local destination = group.adapter
        local origin = self.originAdapters[tonumber(stopTransaction.farmId) or 0]
        local sourceProviderId = origin ~= nil and origin.transferProviderId or nil
        local destinationProviderId = destination.transferProviderId

        if g_derwenFarming == nil or type(g_derwenFarming.executeTransferTransaction) ~= "function" or destinationProviderId == nil then
            bridgeWarning("Shared transfer transaction unavailable for %s; using provider-specific compatibility fallback", tostring(destination.id))
            for _, cluster in ipairs(group.clusters) do
                if not self:addClusterToAdapter(destination, cluster) then return false end
            end
            self:flushTouchedAdapters()
            return true
        end

        self.transferSequence = (self.transferSequence or 0) + 1
        local transactionId = string.format("AHL:%s:%d", tostring(stopTransaction.farmId), self.transferSequence)
        local ok, result, reason = g_derwenFarming:executeTransferTransaction({
            transactionId = transactionId,
            lockKey = string.format("AHL:%s:%s", tostring(stopTransaction.farmId), tostring(destination.id)),
            consumer = "AnimalHerdingLite",
            farmId = stopTransaction.farmId,
            animalTypeIndex = stopTransaction.animalTypeIndex,
            sourceProviderId = sourceProviderId,
            destinationProviderId = destinationProviderId,
            sourceAreaId = origin ~= nil and origin.areaId or nil,
            destinationAreaId = destination.areaId,
            sourceAdapter = origin,
            destinationAdapter = destination,
            clusters = group.clusters,
            metadata = { bridgeVersion = self.VERSION }
        })

        if not ok then
            bridgeWarning("Transactional herding settlement failed for %s: %s", tostring(destination.id), tostring(reason))
            if g_currentMission ~= nil and g_currentMission.showBlinkingWarning ~= nil then
                g_currentMission:showBlinkingWarning("The flock could not enter that pasture and was returned safely", 4000)
            end
            return false
        end

        local commitToken = result ~= nil and result.destinationCommitToken or nil
        if commitToken ~= nil and type(commitToken) == "table" and type(commitToken.session) == "table" then
            destination.session = commitToken.session
            destination.template = nil
            destination.descriptor.session = commitToken.session
            destination.farmId = tonumber(commitToken.session.farmId) or destination.farmId
            self:updateAdapterRoot(destination)
        end

        if not self.sharedTransferContractLogged then
            self.sharedTransferContractLogged = true
            bridgeLog("Shared animal-transfer transaction contract active")
        end
        bridgeLog("Transactional herding settlement committed: destination=%s clusters=%d", tostring(destination.id), #group.clusters)
        return true
    end

    function Bridge:commitStagedTransfers(stopTransaction)
        if stopTransaction == nil then return true end
        local okAll = true
        for _, group in pairs(stopTransaction.groups or {}) do
            if not self:commitStagedTransferGroup(stopTransaction, group) then okAll = false end
        end
        return okAll
    end

    function Bridge:restoreStagedTransfersToOrigin(stopTransaction, reason)
        if stopTransaction == nil then return true end
        local origin = self.originAdapters[tonumber(stopTransaction.farmId) or 0]
        local clusters = {}
        for _, group in pairs(stopTransaction.groups or {}) do
            for _, cluster in ipairs(group.clusters or {}) do clusters[#clusters + 1] = cluster end
        end
        if #clusters == 0 then return true end

        if origin ~= nil and origin.transferProviderId ~= nil and g_derwenFarming ~= nil then
            local context = {
                transactionId = string.format("AHL_RECOVERY:%s", tostring(stopTransaction.farmId)),
                consumer = "AnimalHerdingLiteRecovery",
                farmId = stopTransaction.farmId,
                animalTypeIndex = stopTransaction.animalTypeIndex,
                sourceProviderId = origin.transferProviderId,
                sourceAreaId = origin.areaId,
                sourceAdapter = origin,
                clusters = clusters,
                clusterCount = #clusters,
                metadata = { bridgeVersion = self.VERSION }
            }
            local okPrepare, token, _, _, prepareReason = g_derwenFarming:callProvider(
                "animal.transfer.endpoint",
                origin.transferProviderId,
                "prepareExport",
                nil,
                context
            )
            if okPrepare and token ~= nil and token ~= false then
                local okRollback, restored, _, _, rollbackReason = g_derwenFarming:callProvider(
                    "animal.transfer.endpoint",
                    origin.transferProviderId,
                    "rollbackExport",
                    nil,
                    context,
                    token,
                    reason
                )
                if okRollback and restored ~= nil and restored ~= false then
                    if type(restored) == "table" and type(restored.session) == "table" then
                        origin.session = restored.session
                        origin.template = nil
                        origin.descriptor.session = restored.session
                    end
                    bridgeWarning("Recovered %d staged cluster(s) to the original grazing area after an interrupted stop", #clusters)
                    return true
                end
                bridgeWarning("Shared source recovery failed: %s", tostring(rollbackReason))
            else
                bridgeWarning("Shared source recovery could not prepare: %s", tostring(prepareReason))
            end
        end

        if origin ~= nil then
            local restored = true
            for _, cluster in ipairs(clusters) do
                if not self:addClusterToAdapter(origin, cluster) then restored = false end
            end
            self:flushTouchedAdapters()
            if restored then
                bridgeWarning("Recovered %d staged cluster(s) through the provider-specific fallback", #clusters)
                return true
            end
        end

        bridgeWarning("CRITICAL: %d staged cluster(s) could not be restored after an interrupted herding stop", #clusters)
        return false
    end

    function Bridge:flushTouchedAdapters()
        local touched = self.touchedAdapters
        self.touchedAdapters = {}
        for adapter, _ in pairs(touched) do
            if adapter ~= nil and adapter.provider ~= nil and adapter.provider.finalizeHerdingAdapter ~= nil then
                local ok, result = pcall(adapter.provider.finalizeHerdingAdapter, adapter.provider, adapter)
                if not ok or result == false then
                    bridgeWarning("Failed to finalise herding destination %s: %s", tostring(adapter.id), tostring(result))
                end
            end
            adapter.touched = false
        end
    end

    function Bridge:isInsideRealHusbandry(farmId, animalTypeIndex, x, z)
        if g_currentMission == nil or g_currentMission.husbandrySystem == nil then return false end
        local placeables = g_currentMission.husbandrySystem:getPlaceablesByFarm(farmId, animalTypeIndex)
        for _, placeable in pairs(placeables or {}) do
            if placeable ~= nil and placeable.__derwenHerdingAdapter ~= true and placeable.getIsInAnimalDeliveryArea ~= nil then
                local ok, inside = pcall(placeable.getIsInAnimalDeliveryArea, placeable, x, z)
                if ok and inside then return true end
            end
        end
        return false
    end

    function Bridge:collectStopAdapters(farmId)
        local farm = g_animalManager ~= nil and g_animalManager.farms ~= nil and g_animalManager.farms[farmId] or nil
        if farm == nil then return {} end

        local animalTypeIndex = farm.animalTypeIndex
        local result = self:getExistingAdapters(farmId, animalTypeIndex)
        local seen = {}
        for _, adapter in ipairs(result) do
            seen[adapter.id] = true
            adapter.stopDetectionPriority = 0
        end

        -- New Derwen destinations must not be discovered only from the exact
        -- animal positions. Field-boundary queries are deliberately strict and
        -- sheep bunching along a verge or headland can leave every animal a few
        -- centimetres outside the field even though the handler is clearly
        -- standing in the intended destination. Trailer unloading already uses
        -- the handler/vehicle position, so mirror that behaviour here and then
        -- use the animals themselves to measure how much of the flock is inside.
        local candidates = {}
        local candidateKeys = {}

        local function addCandidate(x, z, source)
            x = tonumber(x)
            z = tonumber(z)
            if x == nil or z == nil then return end
            local key = string.format("%.1f:%.1f", x, z)
            if candidateKeys[key] then return end
            candidateKeys[key] = true
            candidates[#candidates + 1] = { x = x, z = z, source = source or "unknown" }
        end

        -- Prefer the actual handler position. This is authoritative in single
        -- player and available for each connected farm on the server in MP.
        if g_currentMission ~= nil and g_currentMission.playerSystem ~= nil then
            for _, player in pairs(g_currentMission.playerSystem.players or {}) do
                if player ~= nil and tonumber(player.farmId) == tonumber(farmId) and player.getPosition ~= nil then
                    local ok, x, _, z = pcall(player.getPosition, player)
                    if ok then addCandidate(x, z, "handler") end
                end
            end
        end

        if g_localPlayer ~= nil and tonumber(g_localPlayer.farmId) == tonumber(farmId) and g_localPlayer.getPosition ~= nil then
            local ok, x, _, z = pcall(g_localPlayer.getPosition, g_localPlayer)
            if ok then addCandidate(x, z, "local handler") end
        end

        -- AHL keeps synchronised player/vehicle influencer positions on the
        -- active farm. These provide a reliable multiplayer fallback.
        for _, position in ipairs(farm.players or {}) do
            addCandidate(position.x or position[1], position.z or position[2], "farm handler")
        end

        -- Finally include every sheep position. These remain essential when the
        -- handler stands outside the destination after driving the flock in.
        for _, animal in ipairs(farm.animals or {}) do
            addCandidate(animal.position ~= nil and animal.position.x or nil,
                animal.position ~= nil and animal.position.z or nil, "animal")
        end

        local dynamicFound = {}
        for _, candidate in ipairs(candidates) do
            local x = candidate.x
            local z = candidate.z
            if x ~= nil and z ~= nil and not self:isInsideRealHusbandry(farmId, animalTypeIndex, x, z) then
                local sharedDestinations, _, sharedHandledProviders = self:getSharedAreaAdapters("getDestinationAtWorldPosition", {
                    worldX = x,
                    worldZ = z,
                    farmId = farmId,
                    animalTypeIndex = animalTypeIndex,
                    consumer = "DerwenHerdingBridge"
                })
                for _, adapter in ipairs(sharedDestinations or {}) do
                    if adapter ~= nil then
                        dynamicFound[adapter.providerId] = true
                        local priority = candidate.source == "animal" and 1 or 2
                        adapter.stopDetectionPriority = math.max(tonumber(adapter.stopDetectionPriority) or 0, priority)
                        bridgeLog("Stop destination detected via shared area contract from %s position: %s", tostring(candidate.source), tostring(adapter.id))
                        if not seen[adapter.id] then
                            seen[adapter.id] = true
                            result[#result + 1] = adapter
                        end
                    end
                end

                -- Existing provider-specific destination discovery remains as a
                -- fallback for any provider not represented by the shared contract.
                for _, providerId in ipairs(self.providerOrder) do
                    if dynamicFound[providerId] ~= true and (sharedHandledProviders == nil or sharedHandledProviders[providerId] ~= true) then
                        local provider = self.providers[providerId]
                        if provider ~= nil and provider.getHerdingDestinationDescriptor ~= nil then
                            local ok, descriptor = pcall(provider.getHerdingDestinationDescriptor, provider, x, z, farmId, animalTypeIndex)
                            if ok and descriptor ~= nil then
                                local adapter = self:getOrCreateAdapter(providerId, descriptor)
                                if adapter ~= nil then
                                    dynamicFound[providerId] = true
                                    local priority = candidate.source == "animal" and 1 or 2
                                    adapter.stopDetectionPriority = math.max(tonumber(adapter.stopDetectionPriority) or 0, priority)
                                    bridgeLog("Stop destination detected from %s position: %s", tostring(candidate.source), tostring(adapter.id))
                                    if not seen[adapter.id] then
                                        seen[adapter.id] = true
                                        result[#result + 1] = adapter
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        return result
    end

    function Bridge:getAdapterAnimalCount(adapter, farm)
        if adapter == nil or farm == nil then return 0 end
        local count = 0
        for _, animal in ipairs(farm.animals or {}) do
            local x = animal.position ~= nil and animal.position.x or nil
            local z = animal.position ~= nil and animal.position.z or nil
            if x ~= nil and z ~= nil and adapter:getIsInAnimalDeliveryArea(x, z) then
                count = count + 1
            end
        end
        return count
    end

    function Bridge:prepareGroupedDerwenStop(farmId, adapters)
        local farm = g_animalManager ~= nil and g_animalManager.farms ~= nil and g_animalManager.farms[farmId] or nil
        if farm == nil or #farm.animals == 0 then return true end

        local origin = self.originAdapters[tonumber(farmId) or 0]
        local bestDestination = nil
        local bestDestinationCount = 0
        local bestDestinationPriority = -1
        local originCount = 0

        for _, adapter in ipairs(adapters or {}) do
            local count = self:getAdapterAnimalCount(adapter, farm)
            if origin ~= nil and adapter == origin then
                originCount = count
            else
                local priority = tonumber(adapter.stopDetectionPriority) or 0
                if bestDestination == nil or count > bestDestinationCount or (count == bestDestinationCount and priority > bestDestinationPriority) then
                    bestDestination = adapter
                    bestDestinationCount = count
                    bestDestinationPriority = priority
                end
            end
        end

        local threshold = math.max(1, math.ceil(#farm.animals * 0.5))

        if bestDestination ~= nil and bestDestinationCount >= threshold then
            for _, animal in ipairs(farm.animals or {}) do
                local x = animal.position ~= nil and animal.position.x or nil
                local z = animal.position ~= nil and animal.position.z or nil
                if x == nil or z == nil or not self:isInsideRealHusbandry(farmId, farm.animalTypeIndex, x, z) then
                    animal.placeable = bestDestination.id
                end
            end
            bridgeLog("Grouped stop selected %s for %d remaining herdable animal(s); %d were already inside the destination", tostring(bestDestination.id), #farm.animals, bestDestinationCount)
            return true
        end

        if origin ~= nil and originCount >= threshold then
            for _, animal in ipairs(farm.animals or {}) do
                local x = animal.position ~= nil and animal.position.x or nil
                local z = animal.position ~= nil and animal.position.z or nil
                if x == nil or z == nil or not self:isInsideRealHusbandry(farmId, farm.animalTypeIndex, x, z) then
                    animal.placeable = origin.id
                end
            end
            return true
        end

        if self.forceStopForSave == true then
            return true
        end

        if bestDestination ~= nil then
            if g_currentMission ~= nil and g_currentMission.showBlinkingWarning ~= nil then
                g_currentMission:showBlinkingWarning(string.format("Bring at least half of the remaining flock into the pasture before stopping herding (%d/%d inside)",
                    bestDestinationCount, threshold), 4000)
            end
            return false
        end

        return true
    end

    function Bridge:withInjectedPlaceables(adapters, callback)
        if g_currentMission == nil or g_currentMission.husbandrySystem == nil then
            return callback()
        end

        local placeables = g_currentMission.husbandrySystem.placeables
        local inserted = {}
        for _, adapter in ipairs(adapters or {}) do
            if adapter ~= nil and not tableContainsIdentity(placeables, adapter) then
                placeables[#placeables + 1] = adapter
                inserted[adapter] = true
            end
        end

        local results = { pcall(callback) }
        local ok = table.remove(results, 1)

        for index = #placeables, 1, -1 do
            if inserted[placeables[index]] then
                table.remove(placeables, index)
            end
        end

        self:flushTouchedAdapters()
        self:cleanupEndedHerds()

        if not ok then error(results[1]) end
        return unpack(results)
    end

    function Bridge:withStopDestinations(farmId, callback)
        if g_currentMission == nil or g_currentMission.husbandrySystem == nil then
            return callback()
        end

        local system = g_currentMission.husbandrySystem
        local originalGet = system.getPlaceablesByFarm
        local farm = g_animalManager ~= nil and g_animalManager.farms ~= nil and g_animalManager.farms[farmId] or nil
        local animalTypeIndex = farm ~= nil and farm.animalTypeIndex or nil
        local adapters = self:collectStopAdapters(farmId)
        if not self:prepareGroupedDerwenStop(farmId, adapters) then
            -- A failed grouped stop deliberately leaves the herd active. Force
            -- AHL to restore the Stop Herding prompt immediately rather than
            -- waiting for its periodic action-event refresh.
            if g_animalManager ~= nil and g_animalManager.setHerdingInputData ~= nil then
                pcall(g_animalManager.setHerdingInputData, g_animalManager)
            end
            return nil
        end

        system.getPlaceablesByFarm = function(husbandrySystem, requestedFarmId, requestedAnimalTypeIndex)
            local base = originalGet(husbandrySystem, requestedFarmId, requestedAnimalTypeIndex)
            local result = copyArray(base)
            if tonumber(requestedFarmId) == tonumber(farmId) and (requestedAnimalTypeIndex == nil or tonumber(requestedAnimalTypeIndex) == tonumber(animalTypeIndex)) then
                for _, adapter in ipairs(adapters) do
                    if not tableContainsIdentity(result, adapter) then result[#result + 1] = adapter end
                end
            end
            return result
        end

        local stopTransaction = {
            farmId = farmId,
            animalTypeIndex = animalTypeIndex,
            groups = {}
        }
        self.activeStopTransaction = stopTransaction
        local results = { pcall(callback) }
        local ok = table.remove(results, 1)
        self.activeStopTransaction = nil
        system.getPlaceablesByFarm = originalGet
        if ok then
            self:commitStagedTransfers(stopTransaction)
        else
            self:restoreStagedTransfersToOrigin(stopTransaction, results[1])
        end
        self:flushTouchedAdapters()
        self:cleanupEndedHerds()
        if not ok then error(results[1]) end
        return unpack(results)
    end

    function Bridge:cleanupEndedHerds()
        if g_animalManager == nil or g_animalManager.farms == nil then return end
        for farmId, adapter in pairs(self.originAdapters) do
            if g_animalManager.farms[farmId] == nil then
                if adapter ~= nil and adapter.provider ~= nil and adapter.provider.finalizeHerdingOrigin ~= nil then
                    local okFinalize, finalizeResult = pcall(adapter.provider.finalizeHerdingOrigin, adapter.provider, adapter)
                    if not okFinalize or finalizeResult == false then
                        bridgeWarning("Failed to finalise herding origin %s: %s", tostring(adapter.id), tostring(finalizeResult))
                    end
                end
                self.originAdapters[farmId] = nil
                if adapter ~= nil and adapter.session == nil then
                    self.adapters[adapter.id] = nil
                    safeDeleteNode(adapter.rootNode)
                    adapter.rootNode = nil
                end
            end
        end
    end

    function Bridge:stopDerwenHerdsForSave()
        if g_server == nil or g_animalManager == nil or g_animalManager.farms == nil then return end
        local farms = {}
        for farmId, farm in pairs(g_animalManager.farms) do
            local hasDerwenOrigin = self.originAdapters[farmId] ~= nil
            if not hasDerwenOrigin then
                for _, animal in ipairs(farm.animals or {}) do
                    if type(animal.placeable) == "string" and string.find(animal.placeable, "DERWEN_HERDING", 1, true) == 1 then
                        hasDerwenOrigin = true
                        break
                    end
                end
            end
            if hasDerwenOrigin then farms[#farms + 1] = farmId end
        end

        self.forceStopForSave = true
        for _, farmId in ipairs(farms) do
            bridgeLog("Save safety is settling active Derwen herd for farm %s", tostring(farmId))
            g_animalManager:stopHerding(farmId)
        end
        self.forceStopForSave = false
    end

    function Bridge:installSaveHook()
        if self.saveHookInstalled or Utils == nil or Utils.prependedFunction == nil or FSBaseMission == nil or FSBaseMission.saveSavegame == nil then return end
        FSBaseMission.saveSavegame = Utils.prependedFunction(FSBaseMission.saveSavegame, function()
            local activeBridge = rawget(globalRoot, "DerwenHerdingBridge")
            if activeBridge ~= nil then activeBridge:stopDerwenHerdsForSave() end
        end)
        self.saveHookInstalled = true
    end

    function Bridge:resolveRequestFarmId(connection, requestedFarmId)
        if connection ~= nil and g_currentMission ~= nil and g_currentMission.userManager ~= nil and g_farmManager ~= nil then
            local okUser, userId = pcall(g_currentMission.userManager.getUserIdByConnection, g_currentMission.userManager, connection)
            if okUser and userId ~= nil then
                local okFarm, farm = pcall(g_farmManager.getFarmByUserId, g_farmManager, userId)
                if okFarm and farm ~= nil and farm.farmId ~= nil then return tonumber(farm.farmId) or 0 end
            end
        end
        if connection ~= nil then
            if type(connection.getFarmId) == "function" then
                local okFarmId, connectionFarmId = pcall(connection.getFarmId, connection)
                if okFarmId and connectionFarmId ~= nil then return tonumber(connectionFarmId) or 0 end
            end
            if connection.farmId ~= nil then return tonumber(connection.farmId) or 0 end
            return 0
        end
        return tonumber(requestedFarmId) or 0
    end

    function Bridge:handleStartRequest(providerId, sessionKey, requestedFarmId, connection)
        if g_server == nil or g_animalManager == nil then return end
        local farmId = self:resolveRequestFarmId(connection, requestedFarmId)
        if farmId == nil or farmId <= 0 then
            bridgeWarning("Server could not resolve the requesting farm for a Derwen herding request")
            return
        end
        local adapter = self:getAdapterBySessionKey(providerId, sessionKey, farmId)
        if adapter == nil then
            bridgeWarning("Server could not resolve herding source provider=%s key=%s farm=%s", tostring(providerId), tostring(sessionKey), tostring(farmId))
            return
        end
        if tonumber(adapter:getOwnerFarmId()) ~= tonumber(farmId) then
            bridgeWarning("Rejected herding source owned by another farm: provider=%s key=%s", tostring(providerId), tostring(sessionKey))
            return
        end
        g_animalManager:startHerding(adapter)
    end

    function Bridge:installAHLHooks()
        if self.installed then return true end
        if AnimalManager == nil or g_animalManager == nil or HerdingRequestEvent == nil or HerdingForceStopEvent == nil or PlaceableHusbandryAnimals == nil then
            return false
        end

        self.originalGetHusbandryInRange = AnimalManager.getHusbandryInRange
        self.originalOnToggleHerding = AnimalManager.onToggleHerding
        self.originalUpdate = AnimalManager.update
        self.originalStopHerding = AnimalManager.stopHerding

        local activeBridge = self

        AnimalManager.getHusbandryInRange = function(manager, node, animalTypeIndex, farmId, footRange)
            local real = activeBridge.originalGetHusbandryInRange(manager, node, animalTypeIndex, farmId, footRange)
            if real ~= nil then return real end
            return activeBridge:findSourceAdapter(node, animalTypeIndex, farmId)
        end

        AnimalManager.onToggleHerding = function()
            if g_localPlayer == nil or g_animalManager == nil then return end
            if g_animalManager.farms[g_localPlayer.farmId] ~= nil then
                g_client:getServerConnection():sendEvent(HerdingRequestEvent.new(false, nil, g_localPlayer.farmId))
                return
            end

            local husbandry = g_animalManager:getHusbandryInRange()
            if husbandry ~= nil and husbandry.__derwenHerdingAdapter == true then
                g_client:getServerConnection():sendEvent(DerwenHerdingStartRequestEvent.new(husbandry.providerId, husbandry.key, g_localPlayer.farmId))
            elseif husbandry ~= nil then
                g_client:getServerConnection():sendEvent(HerdingRequestEvent.new(true, husbandry))
            elseif g_currentMission ~= nil then
                g_currentMission:showBlinkingWarning("You are not inside a husbandry or active Derwen pasture", 2500)
            end
        end

        AnimalManager.update = function(manager, dt)
            -- Derwen pastures are presented only when the player explicitly stops herding.
            -- Keeping them out of the live detection loop prevents one-by-one absorption,
            -- repeated pasture rebuilds and rapid welfare save calls as a flock crosses a gate.
            return activeBridge.originalUpdate(manager, dt)
        end

        AnimalManager.stopHerding = function(manager, farmId)
            return activeBridge:withStopDestinations(farmId, function()
                return activeBridge.originalStopHerding(manager, farmId)
            end)
        end

        self.installed = true
        self:installSaveHook()
        bridgeLog("Animal Herding Lite hooks installed")

        if g_animalManager.refreshHerdingFootEvent ~= nil and g_localPlayer ~= nil then
            pcall(g_animalManager.refreshHerdingFootEvent, g_animalManager)
        end
        return true
    end

    function Bridge:loadMap()
        self.loadMapSeen = true
        self:installAHLHooks()
    end

    function Bridge:update(dt)
        if not self.installed then
            self.installRetryTimer = (self.installRetryTimer or 0) + (dt or 0)
            if self.installRetryTimer >= 500 then
                self.installRetryTimer = 0
                self:installAHLHooks()
            end
        elseif not self.inputEventRefreshed and g_localPlayer ~= nil and g_animalManager ~= nil and g_animalManager.refreshHerdingFootEvent ~= nil then
            self.inputEventRefreshed = true
            pcall(g_animalManager.refreshHerdingFootEvent, g_animalManager)
        end
    end

    function Bridge:deleteMap()
        for _, adapter in pairs(self.adapters) do
            safeDeleteNode(adapter.rootNode)
        end
        self.adapters = {}
        self.originAdapters = {}
        self.touchedAdapters = {}
        self.activeStopTransaction = nil
    end

    if rawget(globalRoot, "DerwenHerdingStartRequestEvent") == nil then
        DerwenHerdingStartRequestEvent = {}
        local DerwenHerdingStartRequestEvent_mt = Class(DerwenHerdingStartRequestEvent, Event)
        InitEventClass(DerwenHerdingStartRequestEvent, "DerwenHerdingStartRequestEvent")

        function DerwenHerdingStartRequestEvent.emptyNew()
            return Event.new(DerwenHerdingStartRequestEvent_mt)
        end

        function DerwenHerdingStartRequestEvent.new(providerId, sessionKey, farmId)
            local self = DerwenHerdingStartRequestEvent.emptyNew()
            self.providerId = tostring(providerId or "")
            self.sessionKey = tostring(sessionKey or "")
            self.farmId = tonumber(farmId) or 0
            return self
        end

        function DerwenHerdingStartRequestEvent:readStream(streamId, connection)
            self.providerId = streamReadString(streamId)
            self.sessionKey = streamReadString(streamId)
            self.farmId = streamReadUIntN(streamId, FarmManager.FARM_ID_SEND_NUM_BITS)
            self:run(connection)
        end

        function DerwenHerdingStartRequestEvent:writeStream(streamId, connection)
            streamWriteString(streamId, self.providerId or "")
            streamWriteString(streamId, self.sessionKey or "")
            streamWriteUIntN(streamId, self.farmId or 0, FarmManager.FARM_ID_SEND_NUM_BITS)
        end

        function DerwenHerdingStartRequestEvent:run(connection)
            if connection:getIsServer() then return end
            local activeBridge = rawget(globalRoot, "DerwenHerdingBridge")
            if activeBridge ~= nil then
                activeBridge:handleStartRequest(self.providerId, self.sessionKey, self.farmId, connection)
            end
        end

        globalRoot.DerwenHerdingStartRequestEvent = DerwenHerdingStartRequestEvent
    end

    addModEventListener(Bridge)
end

local sharedBridge = rawget(globalRoot, "DerwenHerdingBridge")
local goldenHoofProvider = DerwenFieldGrazing
if goldenHoofProvider == nil and g_currentMission ~= nil then
    goldenHoofProvider = g_currentMission.DerwenFieldGrazing
end

if sharedBridge ~= nil and goldenHoofProvider ~= nil then
    sharedBridge:registerProvider("GoldenHoof", goldenHoofProvider)
elseif Logging ~= nil then
    Logging.warning("[DerwenHerdingBridge] Golden Hoof provider was unavailable during bridge registration")
end
