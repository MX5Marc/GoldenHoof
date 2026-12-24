DerwenFieldGrazing = DerwenFieldGrazing or {}

DerwenFieldGrazing.MOD_NAME = "FS25_GoldenHoof"
DerwenFieldGrazing.VERSION = "1.0.0.1"
DerwenFieldGrazing.transferProviderId = "GoldenHoof.transfer"
DerwenFieldGrazing.DEBUG = false
DerwenFieldGrazing.GRAZE_INTERVAL_MS = 10000
DerwenFieldGrazing.STATUS_INTERVAL_MS = 60000
DerwenFieldGrazing.BASE_FEED_L_PER_HA = 4500
DerwenFieldGrazing.SHEEP_FEED_L_PER_HOUR = 2.0
DerwenFieldGrazing.SHEEP_DAILY_INTAKE_L = 144
DerwenFieldGrazing.DEFAULT_SHEEP_COUNT = 12
DerwenFieldGrazing.DAMAGE_SHEEP_PER_POINT = 6
DerwenFieldGrazing.SEARCH_ATTEMPTS = 40
DerwenFieldGrazing.SEARCH_RADIUS = 75
DerwenFieldGrazing.DAMAGE_HALF_SIZE = 0.65
DerwenFieldGrazing.VISUAL_SHEEP_PER_GROUP = 1
DerwenFieldGrazing.MAX_VISUAL_SHEEP = 25
DerwenFieldGrazing.SHEEP_VISUAL_SCALE = 1.0
DerwenFieldGrazing.SHEEP_VISUAL_MOVE_SPEED = 0.42
DerwenFieldGrazing.SHEEP_VISUAL_TARGET_REACHED_DISTANCE = 0.35
DerwenFieldGrazing.SHEEP_VISUAL_MIN_PAUSE_MS = 7000
DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS = 18000
DerwenFieldGrazing.SHEEP_VISUAL_MIN_WALK_DISTANCE = 2.0
DerwenFieldGrazing.SHEEP_VISUAL_MAX_WALK_DISTANCE = 8.0
DerwenFieldGrazing.SHEEP_VISUAL_WALK_CHANCE = 0.38
DerwenFieldGrazing.visualTemplateNode = nil
DerwenFieldGrazing.visualTemplateSource = nil
DerwenFieldGrazing.visualTemplateInfo = nil
DerwenFieldGrazing.visualAnimationDebug = false
DerwenFieldGrazing.visualTemplateCache = {}
DerwenFieldGrazing.ENABLE_ANIMATED_VISUAL_SHEEP = true
DerwenFieldGrazing.NATIVE_VISUAL_ANIMAL_CAP = 25
DerwenFieldGrazing.actionEventIds = {}
DerwenFieldGrazing.lastActionMode = nil
DerwenFieldGrazing.ACTION_TEXT_UNLOAD = "Unload sheep to graze field"
DerwenFieldGrazing.ACTION_TEXT_LOAD = "Load sheep from field"

DerwenFieldGrazing.ALLOWED_CROPS = {
    OILSEEDRADISH = { mode = "brassica", feedLitresPerHa = 3500, minimumFeedLitres = 0, label = "leafy oilseed radish (strip grazing)", visualDamageMode = "forage", allowWeeding = false },
    WHEAT = { mode = "cereal", feedLitresPerHa = 4500, months = { [9]=true, [10]=true, [11]=true, [12]=true, [1]=true }, label = "winter wheat", visualDamageMode = "wheel", allowWeeding = true },
    BARLEY = { mode = "cereal", feedLitresPerHa = 4200, months = { [9]=true, [10]=true, [11]=true, [12]=true, [1]=true }, label = "winter barley", visualDamageMode = "wheel", allowWeeding = true },
    OAT = { mode = "cereal", feedLitresPerHa = 4800, months = { [9]=true, [10]=true, [11]=true, [12]=true, [1]=true }, label = "winter oats", visualDamageMode = "wheel", allowWeeding = true },
    MAIZE = { mode = "cutOnly", feedLitresPerHa = 1800, minimumFeedLitres = 100, label = "harvested maize stubble", visualDamageMode = "none", allowWeeding = false }
}
DerwenFieldGrazing.MIN_GRAZING_GROWTH_STATE = 1
DerwenFieldGrazing.MAX_GRAZING_GROWTH_STATE = 5
DerwenFieldGrazing.FERTILITY_PATCH_REQUIREMENT = 12
DerwenFieldGrazing.FERTILITY_APPLICATION_POINTS = 36
DerwenFieldGrazing.FERTILITY_APPLICATION_HALF_SIZE = 1.25
DerwenFieldGrazing.FERTILITY_REPEAT_PATCH_INTERVAL = 36
DerwenFieldGrazing.WEEDING_HALF_SIZE = 1.4
DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER = 1
DerwenFieldGrazing.BENEFIT_SETTING_VALUES = { 1, 2, 4 }
DerwenFieldGrazing.benefitMultiplier = DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER
DerwenFieldGrazing.benefitSettingState = 1
DerwenFieldGrazing.settingsElement = nil
DerwenFieldGrazing.settingsHeader = nil
DerwenFieldGrazing.settingsHooksInstalled = false
DerwenFieldGrazing.settingsInitialised = false
DerwenFieldGrazing.MS_PER_GAME_DAY = 86400000

DerwenFieldGrazing.sessions = {}
DerwenFieldGrazing.loaded = false
DerwenFieldGrazing.statusTimer = 0
DerwenFieldGrazing.persistenceLoadPending = false
DerwenFieldGrazing.persistenceLoadRetryTimer = 0
DerwenFieldGrazing.transferRequestPending = false
DerwenFieldGrazing.transferRequestTimer = 0
DerwenFieldGrazing.nextTransferRequestId = 0
DerwenFieldGrazing.serverTransferLocks = {}
DerwenFieldGrazing.networkSyncPending = false
DerwenFieldGrazing.networkSyncTimer = 0
DerwenFieldGrazing.infoHudBox = nil
DerwenFieldGrazing.infoHudProviders = DerwenFieldGrazing.infoHudProviders or {}


local sessionContainsRLRMAnimals
local function logInfo(text, ...)
    Logging.info("[DerwenFieldGrazing] " .. tostring(text), ...)
end

local function logWarning(text, ...)
    Logging.warning("[DerwenFieldGrazing] " .. tostring(text), ...)
end

local function showPlayerMessage(text, kind)
    local message = tostring(text or "")
    if message == "" then
        return
    end

    if g_currentMission ~= nil and g_currentMission.addIngameNotification ~= nil then
        local notificationType = kind
        if notificationType == nil and FSBaseMission ~= nil then
            notificationType = FSBaseMission.INGAME_NOTIFICATION_INFO or FSBaseMission.INGAME_NOTIFICATION_OK
        end
        if notificationType == nil then
            notificationType = 0
        end

        local ok = pcall(g_currentMission.addIngameNotification, g_currentMission, notificationType, message)
        if ok then
            return
        end
    end

    logInfo("%s", message)
end

local function showInfoMessage(text)
    local notificationType = nil
    if FSBaseMission ~= nil then
        notificationType = FSBaseMission.INGAME_NOTIFICATION_INFO or FSBaseMission.INGAME_NOTIFICATION_OK
    end
    showPlayerMessage(text, notificationType)
end

local function showWarningMessage(text)
    local notificationType = nil
    if FSBaseMission ~= nil then
        notificationType = FSBaseMission.INGAME_NOTIFICATION_WARNING or FSBaseMission.INGAME_NOTIFICATION_INFO or FSBaseMission.INGAME_NOTIFICATION_OK
    end
    showPlayerMessage(text, notificationType)
end

local FEED_STATUS_THRESHOLDS = { 75, 50, 25, 10 }

local function showFeedStatusIfNeeded(session)
    if session == nil or session.fieldId == nil or session.feedPercent == nil then
        return
    end

    session.feedStatusMessages = session.feedStatusMessages or {}
    local pct = tonumber(session.feedPercent) or 0

    for _, threshold in ipairs(FEED_STATUS_THRESHOLDS) do
        if pct <= threshold and session.feedStatusMessages[threshold] ~= true then
            session.feedStatusMessages[threshold] = true
            showInfoMessage(string.format("Golden Hoof: grazing feed on field %s is below %d%%.", tostring(session.fieldId), threshold))
            return
        end
    end
end

local function dbg(text, ...)
    if DerwenFieldGrazing.DEBUG then
        Logging.info("[DerwenFieldGrazing DEBUG] " .. tostring(text), ...)
    end
end

local function setActionEventVisible(eventId, active, text)
    if g_inputBinding == nil or eventId == nil then
        return
    end

    g_inputBinding:setActionEventActive(eventId, active == true)
    g_inputBinding:setActionEventTextVisibility(eventId, active == true)

    if active and text ~= nil then
        g_inputBinding:setActionEventText(eventId, text)
        g_inputBinding:setActionEventTextPriority(eventId, GS_PRIO_VERY_HIGH)
    end
end

local function registerFieldGrazingActionEvent(listener, callback)
    if g_inputBinding == nil or InputAction == nil or InputAction.DerwenFieldGrazingAction == nil then
        return nil
    end

    local _, eventId = g_inputBinding:registerActionEvent(InputAction.DerwenFieldGrazingAction, listener, callback, false, true, false, true, nil, false)

    if eventId ~= nil then
        setActionEventVisible(eventId, false, DerwenFieldGrazing.ACTION_TEXT_UNLOAD)
        table.insert(DerwenFieldGrazing.actionEventIds, eventId)
    end

    return eventId
end

local function parseNumber(value, fallback)
    local n = tonumber(value)
    if n == nil then
        return fallback
    end
    return n
end

local function toNumber(value, fallback)
    local n = tonumber(value)
    if n == nil then
        return fallback
    end
    return n
end

local function normaliseBenefitMultiplier(value)
    local n = tonumber(value) or DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER or 1
    if n >= 4 then
        return 4
    elseif n >= 2 then
        return 2
    end
    return 1
end

local function getBenefitMultiplier()
    DerwenFieldGrazing.benefitMultiplier = normaliseBenefitMultiplier(DerwenFieldGrazing.benefitMultiplier)
    return DerwenFieldGrazing.benefitMultiplier
end

local function getBenefitStateFromMultiplier(value)
    local n = normaliseBenefitMultiplier(value)
    if n >= 4 then
        return 3
    elseif n >= 2 then
        return 2
    end
    return 1
end

local function getBenefitSettingText()
    local state = getBenefitStateFromMultiplier(getBenefitMultiplier())
    if state == 3 then
        return "Quadruple"
    elseif state == 2 then
        return "Double"
    end
    return "Normal"
end

local function setBenefitSettingState(state)
    local index = math.floor(tonumber(state) or 1)
    index = math.max(1, math.min(3, index))
    DerwenFieldGrazing.benefitSettingState = index
    DerwenFieldGrazing.benefitMultiplier = DerwenFieldGrazing.BENEFIT_SETTING_VALUES[index] or DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER
    return DerwenFieldGrazing.benefitMultiplier
end

local function setBenefitMultiplier(value)
    DerwenFieldGrazing.benefitMultiplier = normaliseBenefitMultiplier(value)
    DerwenFieldGrazing.benefitSettingState = getBenefitStateFromMultiplier(DerwenFieldGrazing.benefitMultiplier)
    return DerwenFieldGrazing.benefitMultiplier
end


local function getSavegameDirectory()
    if g_currentMission == nil or g_currentMission.missionInfo == nil then
        return nil
    end
    return g_currentMission.missionInfo.savegameDirectory
end

local function getSettingsFilename()
    local savegameDirectory = getSavegameDirectory()
    if savegameDirectory == nil or savegameDirectory == "" then
        return nil
    end
    return savegameDirectory .. "/goldenHoofSettings.xml"
end

local function saveGoldenHoofSettings()
    if g_server == nil then
        return false
    end

    local filename = getSettingsFilename()
    if filename == nil then
        return false
    end

    local xmlFile = XMLFile.create("goldenHoofSettings", filename, "goldenHoofSettings")
    if xmlFile == nil then
        return false
    end

    xmlFile:setInt("goldenHoofSettings#version", 1)
    xmlFile:setInt("goldenHoofSettings.fieldBenefit#state", getBenefitStateFromMultiplier(getBenefitMultiplier()))
    xmlFile:setFloat("goldenHoofSettings.fieldBenefit#multiplier", getBenefitMultiplier())
    local saved = xmlFile:save(false, true)
    xmlFile:delete()
    return saved == true
end

local function loadGoldenHoofSettings()
    local filename = getSettingsFilename()
    if filename == nil then
        setBenefitMultiplier(DerwenFieldGrazing.benefitMultiplier or DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER)
        return false
    end

    local xmlFile = XMLFile.loadIfExists("goldenHoofSettings", filename)
    if xmlFile == nil then
        setBenefitMultiplier(DerwenFieldGrazing.benefitMultiplier or DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER)
        return false
    end

    local state = xmlFile:getInt("goldenHoofSettings.fieldBenefit#state")
    local multiplier = xmlFile:getFloat("goldenHoofSettings.fieldBenefit#multiplier")
    xmlFile:delete()

    if state ~= nil then
        setBenefitSettingState(state)
    else
        setBenefitMultiplier(multiplier or DerwenFieldGrazing.DEFAULT_BENEFIT_MULTIPLIER)
    end

    return true
end

local function onGoldenHoofSettingChanged(_, state, button)
    if button == nil then
        button = state
    end

    if button == nil or button.id ~= "ghs_fieldBenefit" then
        return
    end

    setBenefitSettingState(state)
    saveGoldenHoofSettings()
end

local function initialiseGoldenHoofSettingsMenu()
    if DerwenFieldGrazing.settingsInitialised then
        return
    end

    if g_inGameMenu == nil or g_inGameMenu.pageSettings == nil then
        return
    end

    local settingsPage = g_inGameMenu.pageSettings
    local scrollPanel = settingsPage.gameSettingsLayout
    if scrollPanel == nil or scrollPanel.elements == nil then
        return
    end

    local sectionHeader = nil
    local multiOptionElement = nil

    for _, element in pairs(scrollPanel.elements) do
        if element.name == "sectionHeader" and sectionHeader == nil then
            sectionHeader = element
        end

        if element.typeName == "Bitmap" and element.elements ~= nil and element.elements[1] ~= nil and element.elements[1].typeName == "MultiTextOption" and multiOptionElement == nil then
            multiOptionElement = element
        end

        if sectionHeader ~= nil and multiOptionElement ~= nil then
            break
        end
    end

    if sectionHeader == nil or multiOptionElement == nil then
        return
    end

    local header = sectionHeader:clone(scrollPanel)
    header.id = nil
    header:setText(g_i18n:getText("gh_settings_header"))

    local option = multiOptionElement:clone(scrollPanel)
    option.id = nil

    for _, element in pairs(option.elements) do
        if element.typeName == "Text" then
            element.id = nil
            element:setText(g_i18n:getText("gh_settings_fieldBenefit_label"))
        elseif element.typeName == "MultiTextOption" then
            element.id = "ghs_fieldBenefit"
            element:setTexts({
                g_i18n:getText("gh_settings_fieldBenefit_normal"),
                g_i18n:getText("gh_settings_fieldBenefit_double"),
                g_i18n:getText("gh_settings_fieldBenefit_quadruple")
            })
            element:setState(getBenefitStateFromMultiplier(getBenefitMultiplier()))
            if element.elements ~= nil and element.elements[1] ~= nil then
                element.elements[1]:setText(g_i18n:getText("gh_settings_fieldBenefit_tooltip"))
            end
            element.onClickCallback = onGoldenHoofSettingChanged
            DerwenFieldGrazing.settingsElement = element
        end
    end

    DerwenFieldGrazing.settingsHeader = header
    DerwenFieldGrazing.settingsInitialised = DerwenFieldGrazing.settingsElement ~= nil
end

local function updateGoldenHoofSettingsMenuState()
    initialiseGoldenHoofSettingsMenu()

    if DerwenFieldGrazing.settingsElement ~= nil then
        DerwenFieldGrazing.settingsElement:setState(getBenefitStateFromMultiplier(getBenefitMultiplier()), false)
        local isAdmin = g_currentMission == nil or g_currentMission.isMasterUser or g_server ~= nil
        DerwenFieldGrazing.settingsElement:setDisabled(not isAdmin)
    end
end

local function installGoldenHoofSettingsHooks()
    if DerwenFieldGrazing.settingsHooksInstalled or InGameMenuSettingsFrame == nil then
        return
    end

    local function onFrameOpen()
        updateGoldenHoofSettingsMenuState()
    end

    local function onFrameClose()
        saveGoldenHoofSettings()
    end

    InGameMenuSettingsFrame.onFrameOpen = Utils.appendedFunction(InGameMenuSettingsFrame.onFrameOpen, onFrameOpen)
    InGameMenuSettingsFrame.onFrameClose = Utils.appendedFunction(InGameMenuSettingsFrame.onFrameClose, onFrameClose)
    DerwenFieldGrazing.settingsHooksInstalled = true
end

local function randomFloat(minValue, maxValue)
    minValue = tonumber(minValue) or 0
    maxValue = tonumber(maxValue) or minValue
    return minValue + math.random() * (maxValue - minValue)
end

local function shallowCopy(source)
    local copy = {}
    if source ~= nil then
        for key, value in pairs(source) do
            copy[key] = value
        end
    end
    return copy
end

local function isMapReadyForFieldQueries()
    if g_currentMission == nil then
        return false
    end

    if g_currentMission.terrainRootNode == nil or g_currentMission.terrainRootNode == 0 then
        return false
    end

    return g_fieldManager ~= nil and g_farmlandManager ~= nil
end

local function getPlayerOrVehiclePosition()
    local vehicleCandidates = {}
    local seenVehicles = {}

    local function addVehicleCandidate(vehicle, source)
        if vehicle ~= nil and not seenVehicles[vehicle] then
            seenVehicles[vehicle] = true
            vehicleCandidates[#vehicleCandidates + 1] = { vehicle = vehicle, source = source }
        end
    end

    if g_currentMission ~= nil then
        addVehicleCandidate(g_currentMission.controlledVehicle, "g_currentMission.controlledVehicle")

        local missionPlayer = g_currentMission.player
        if missionPlayer ~= nil then
            if missionPlayer.getCurrentVehicle ~= nil then
                local ok, vehicle = pcall(missionPlayer.getCurrentVehicle, missionPlayer)
                if ok then
                    addVehicleCandidate(vehicle, "g_currentMission.player:getCurrentVehicle")
                end
            end
            addVehicleCandidate(missionPlayer.currentVehicle, "g_currentMission.player.currentVehicle")
            addVehicleCandidate(missionPlayer.controlledVehicle, "g_currentMission.player.controlledVehicle")
        end
    end

    if g_localPlayer ~= nil then
        if g_localPlayer.getCurrentVehicle ~= nil then
            local ok, vehicle = pcall(g_localPlayer.getCurrentVehicle, g_localPlayer)
            if ok then
                addVehicleCandidate(vehicle, "g_localPlayer:getCurrentVehicle")
            end
        end
        addVehicleCandidate(g_localPlayer.currentVehicle, "g_localPlayer.currentVehicle")
        addVehicleCandidate(g_localPlayer.controlledVehicle, "g_localPlayer.controlledVehicle")
    end

    for _, candidate in ipairs(vehicleCandidates) do
        local vehicle = candidate.vehicle
        if vehicle.rootNode ~= nil and vehicle.rootNode ~= 0 then
            local ok, x, y, z = pcall(getWorldTranslation, vehicle.rootNode)
            if ok and x ~= nil and z ~= nil then
                return x, y, z, candidate.source
            end
        end
    end

    -- getPosition is more reliable than the hidden character root while seated in a vehicle.
    if g_localPlayer ~= nil and g_localPlayer.getPosition ~= nil then
        local ok, x, y, z = pcall(g_localPlayer.getPosition, g_localPlayer)
        if ok and x ~= nil and z ~= nil then
            return x, y, z, "g_localPlayer:getPosition"
        end
    end

    if g_localPlayer ~= nil then
        local nodes = {
            { node = g_localPlayer.rootNode, source = "g_localPlayer.rootNode" },
            { node = g_localPlayer.playerNode, source = "g_localPlayer.playerNode" },
            { node = g_localPlayer.graphicsRootNode, source = "g_localPlayer.graphicsRootNode" }
        }
        for _, candidate in ipairs(nodes) do
            if candidate.node ~= nil and candidate.node ~= 0 then
                local ok, x, y, z = pcall(getWorldTranslation, candidate.node)
                if ok and x ~= nil and z ~= nil then
                    return x, y, z, candidate.source
                end
            end
        end
    end

    return nil, nil, nil, "unknown"
end

local function getCurrentFarmId()
    if g_localPlayer ~= nil and g_localPlayer.farmId ~= nil then
        return g_localPlayer.farmId
    end

    if g_currentMission ~= nil then
        if g_currentMission.getFarmId ~= nil then
            local ok, farmId = pcall(g_currentMission.getFarmId, g_currentMission)
            if ok and farmId ~= nil then
                return farmId
            end
        end

        if g_currentMission.player ~= nil and g_currentMission.player.farmId ~= nil then
            return g_currentMission.player.farmId
        end

        if g_currentMission.missionInfo ~= nil and g_currentMission.missionInfo.farmId ~= nil then
            return g_currentMission.missionInfo.farmId
        end

        if g_currentMission.missionDynamicInfo ~= nil and g_currentMission.missionDynamicInfo.isMultiplayer == false and FarmManager ~= nil then
            return FarmManager.SINGLEPLAYER_FARM_ID
        end
    end

    return nil
end

local function getOwnerFarmIdAtWorldPosition(x, z)
    if g_farmlandManager == nil then
        return nil
    end

    if g_farmlandManager.getOwnerIdAtWorldPosition ~= nil then
        return g_farmlandManager:getOwnerIdAtWorldPosition(x, z)
    end

    if g_farmlandManager.getFarmlandIdAtWorldPosition ~= nil and g_farmlandManager.getFarmlandOwner ~= nil then
        local farmlandId = g_farmlandManager:getFarmlandIdAtWorldPosition(x, z)
        if farmlandId ~= nil then
            return g_farmlandManager:getFarmlandOwner(farmlandId)
        end
    end

    if g_farmlandManager.getFarmlandAtWorldPosition ~= nil then
        local farmland = g_farmlandManager:getFarmlandAtWorldPosition(x, z)
        if farmland ~= nil then
            return farmland.farmId
        end
    end

    return nil
end

-- Use the GIANTS farmland-access route as the single authority for whether a
-- farm may agriculturally use this position. Compatibility mods such as RFF
-- can extend this native permission without Freeform Pastures / Golden Hoof
-- needing to know about or duplicate their tenancy state.
local function hasFarmAgriculturalAuthority(x, z, farmId)
    farmId = tonumber(farmId)
    if farmId == nil or farmId <= 0 or x == nil or z == nil then
        return false, nil
    end

    local ownerFarmId = getOwnerFarmIdAtWorldPosition(x, z)
    if ownerFarmId ~= nil and FarmlandManager ~= nil and ownerFarmId == FarmlandManager.NO_OWNER_FARM_ID then
        ownerFarmId = nil
    end

    if tonumber(ownerFarmId) == farmId then
        return true, ownerFarmId
    end

    if g_farmlandManager ~= nil and g_farmlandManager.getCanAccessLandAtWorldPosition ~= nil then
        local ok, allowed = pcall(g_farmlandManager.getCanAccessLandAtWorldPosition, g_farmlandManager, farmId, x, z)
        if ok and allowed == true then
            return true, ownerFarmId
        end
    end

    return false, ownerFarmId
end

local function getFieldObjectAtWorldPosition(x, z)
    if x == nil or z == nil or not isMapReadyForFieldQueries() then
        return nil
    end

    if FSDensityMapUtil ~= nil and FSDensityMapUtil.getIsFieldAtWorldPos ~= nil then
        local ok, isField = pcall(FSDensityMapUtil.getIsFieldAtWorldPos, x, z)
        if not ok then
            return nil
        end
        if not isField then
            return nil
        end
    end

    local farmland = nil
    if g_farmlandManager.getFarmlandAtWorldPosition ~= nil then
        local ok, result = pcall(g_farmlandManager.getFarmlandAtWorldPosition, g_farmlandManager, x, z)
        if ok then
            farmland = result
        else
            return nil
        end
    end

    if farmland ~= nil and farmland.getId ~= nil and g_fieldManager.getFieldById ~= nil then
        local okId, farmlandId = pcall(farmland.getId, farmland)
        if okId and farmlandId ~= nil then
            local okField, field = pcall(g_fieldManager.getFieldById, g_fieldManager, farmlandId)
            if okField then
                return field
            end
        end
    end

    return nil
end

local function getFieldId(field)
    if field == nil then return nil end
    if field.getId ~= nil then return field:getId() end
    return field.id
end

local function getAreaHa(field)
    if field == nil then return nil end
    if field.getAreaHa ~= nil then return field:getAreaHa() end
    return field.areaHa
end

local function getFruitInfoAtWorldPosition(x, z)
    local fruitTypeIndex = nil
    local growthState = nil
    local fruitName = "UNKNOWN"

    if FSDensityMapUtil ~= nil and FSDensityMapUtil.getFruitTypeIndexAtWorldPos ~= nil then
        local ok, index, state = pcall(FSDensityMapUtil.getFruitTypeIndexAtWorldPos, x, z)
        if ok then
            fruitTypeIndex = index
            growthState = state
        end
    end

    if fruitTypeIndex ~= nil and g_fruitTypeManager ~= nil and g_fruitTypeManager.getFruitTypeByIndex ~= nil then
        local ft = g_fruitTypeManager:getFruitTypeByIndex(fruitTypeIndex)
        if ft ~= nil then
            fruitName = ft.name or ft.fillTypeName or fruitName
        end
    end

    fruitName = string.upper(tostring(fruitName or "UNKNOWN"))
    return fruitTypeIndex, fruitName, growthState
end

local function getCurrentSeasonPeriod()
    if g_currentMission ~= nil and g_currentMission.environment ~= nil then
        local env = g_currentMission.environment
        if env.currentPeriod ~= nil then return tonumber(env.currentPeriod) end
        if env.getCurrentPeriod ~= nil then
            local ok, period = pcall(env.getCurrentPeriod, env)
            if ok then return tonumber(period) end
        end
    end
    return nil
end

local function getGrazingRuleForFruit(fruitName)
    fruitName = string.upper(tostring(fruitName or ""))
    return DerwenFieldGrazing.ALLOWED_CROPS[fruitName]
end

local function getFruitTypeDesc(fruitTypeIndex)
    if fruitTypeIndex == nil or g_fruitTypeManager == nil or g_fruitTypeManager.getFruitTypeByIndex == nil then
        return nil
    end

    local ok, fruitTypeDesc = pcall(g_fruitTypeManager.getFruitTypeByIndex, g_fruitTypeManager, fruitTypeIndex)
    if ok then
        return fruitTypeDesc
    end
    return nil
end

local function getGrowthStateName(fruitTypeIndex, growthState)
    local fruitTypeDesc = getFruitTypeDesc(fruitTypeIndex)
    local state = tonumber(growthState)
    if fruitTypeDesc ~= nil and state ~= nil and fruitTypeDesc.growthStateToName ~= nil then
        return fruitTypeDesc.growthStateToName[state] or tostring(state)
    end
    return tostring(growthState)
end

local function getIsCutFruitState(fruitTypeIndex, growthState)
    local fruitTypeDesc = getFruitTypeDesc(fruitTypeIndex)
    local state = tonumber(growthState)
    if fruitTypeDesc == nil or state == nil then
        return false
    end

    if fruitTypeDesc.getIsCut ~= nil then
        local ok, result = pcall(fruitTypeDesc.getIsCut, fruitTypeDesc, state)
        if ok then
            return result == true
        end
    end

    if fruitTypeDesc.cutStates ~= nil and fruitTypeDesc.cutStates[state] == true then
        return true
    end

    return tonumber(fruitTypeDesc.cutState) == state
end

local function isCropAllowedForGrazing(fruitName)
    return getGrazingRuleForFruit(fruitName) ~= nil
end

local function getGrazingCropFeedPerHa(fruitName)
    local rule = getGrazingRuleForFruit(fruitName)
    if rule ~= nil and rule.feedLitresPerHa ~= nil then
        return rule.feedLitresPerHa
    end
    return DerwenFieldGrazing.BASE_FEED_L_PER_HA
end

local function validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
    local rule = getGrazingRuleForFruit(fruitName)
    if rule == nil then
        return false, string.format(("%s is not suitable for Golden Hoof grazing. Supported covers are winter wheat, barley and oats in their grazing window, plus "
            .. "harvested maize stubble and fenced leafy oilseed radish."), tostring(fruitName or "This crop"))
    end

    if rule.mode == "brassica" then
        if GoldenHoofStripGrazing.validRadishState(fruitTypeIndex, growthState) then return true end
        return false, "Oilseed radish requires the established leafy greenSmall stage; newly sown or removed cover cannot be grazed."
    end

    if rule.mode == "cutOnly" then
        if getIsCutFruitState(fruitTypeIndex, growthState) then
            return true, nil
        end

        return false, string.format("%s can only be grazed after harvest, while the maize is in its cut/stubble state. Current state is %s.",
            tostring(rule.label or fruitName), getGrowthStateName(fruitTypeIndex, growthState))
    end

    local period = getCurrentSeasonPeriod()
    -- GIANTS periods start at March (1), while rule.months uses January (1).
    -- September is period 7, not 9; preserve the intended Sep-Jan window.
    local month = period ~= nil and ((period + 1) % 12) + 1 or nil
    if month ~= nil and rule.months ~= nil and not rule.months[month] then
        return false, string.format("%s should only be grazed from September through January before spring stem extension. Current calendar month is %s (season period %s).",
            tostring(rule.label or fruitName), tostring(month), tostring(period))
    end

    if growthState ~= nil then
        local state = tonumber(growthState)
        if state ~= nil then
            if state < DerwenFieldGrazing.MIN_GRAZING_GROWTH_STATE then
                return false, string.format("%s is too young to graze safely yet.", tostring(rule.label or fruitName))
            end
            if state > DerwenFieldGrazing.MAX_GRAZING_GROWTH_STATE then
                return false, string.format("%s is too far advanced for grazing. Golden Hoof grazing should finish before stem extension.", tostring(rule.label or fruitName))
            end
        end
    end

    return true, nil
end

local function getCurrentGrazingWindowText(fruitName, growthState, fruitTypeIndex)
    local allowed, reason = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
    if allowed then
        return "valid", nil
    end
    return "not valid now", reason
end

local function getFieldAtPlayer()
    local x, y, z, source = getPlayerOrVehiclePosition()
    if x == nil then
        return nil, nil, nil, nil, source
    end

    local field = getFieldObjectAtWorldPosition(x, z)
    return field, x, y, z, source
end

local function getFieldIdAtPosition(x, z)
    return getFieldId(getFieldObjectAtWorldPosition(x, z))
end

local function ghInfoHudText(key, fallback)
    if g_i18n ~= nil and g_i18n.getText ~= nil then
        local ok, value = pcall(g_i18n.getText, g_i18n, key)
        if ok and type(value) == "string" and value ~= "" and value ~= key then
            return value
        end
    end
    return fallback
end

local function ghInfoHudFormatInteger(value)
    local rounded = math.max(0, math.floor((tonumber(value) or 0) + 0.5))
    if g_i18n ~= nil and g_i18n.formatNumber ~= nil then
        local ok, formatted = pcall(g_i18n.formatNumber, g_i18n, rounded, 0, true)
        if ok and type(formatted) == "string" and formatted ~= "" then
            return formatted
        end
    end

    local digits = tostring(rounded)
    local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if grouped:sub(1, 1) == "," then
        grouped = grouped:sub(2)
    end
    return grouped
end

local function ghInfoHudFormatVolume(litres)
    return string.format("%s %s", ghInfoHudFormatInteger(litres), ghInfoHudText("gh_hud_unit_litre", "l"))
end

local function ghInfoHudSessionMatchesFarm(session)
    if session == nil then
        return false
    end
    local sessionFarmId = tonumber(session.farmId) or 0
    local localFarmId = tonumber(getCurrentFarmId()) or 0
    return sessionFarmId <= 0 or localFarmId <= 0 or sessionFarmId == localFarmId
end

local function ghInfoHudFindSessionAtPlayer(manager)
    local x, _, z = getPlayerOrVehiclePosition()
    if x == nil or z == nil then
        return nil
    end

    local fieldId = getFieldIdAtPosition(x, z)
    local session = fieldId ~= nil and manager.sessions[fieldId] or nil
    if session ~= nil and ghInfoHudSessionMatchesFarm(session) then
        return session
    end
    return nil
end

local function ghInfoHudCapitalise(value)
    local textValue = tostring(value or "")
    if textValue == "" then
        return textValue
    end
    return textValue:sub(1, 1):upper() .. textValue:sub(2)
end

local function ghInfoHudGetCropText(session)
    local fruitName = string.upper(tostring(session.fruitName or ""))
    local rule = getGrazingRuleForFruit(fruitName)
    if rule ~= nil and rule.label ~= nil then
        return ghInfoHudCapitalise(rule.label)
    end
    if fruitName == "" then
        return ghInfoHudText("gh_hud_crop_unknown", "Unknown")
    end
    return ghInfoHudCapitalise(fruitName:lower())
end

local function ghInfoHudGetStatus(session)
    local remainingFeed = math.max(0, tonumber(session.remainingFeedLitres) or 0)
    local feedPercent = math.max(0, math.min(100, tonumber(session.feedPercent) or 0))
    if remainingFeed <= 0.01 or feedPercent <= 0.01 then
        return ghInfoHudText("gh_hud_status_depleted", "Food depleted"), true
    end

    if not GoldenHoofStripGrazing.isRadish(session.fruitName) and session.originX ~= nil and session.originZ ~= nil and isMapReadyForFieldQueries() then
        local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(session.originX, session.originZ)
        local allowed = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
        if not allowed then
            return ghInfoHudText("gh_hud_status_return", "Return animals"), true
        end
    end

    return ghInfoHudText("gh_hud_status_grazing", "Grazing"), false
end

local function ghInfoHudAppendProviderLines(manager, session, lines)
    local providerIds = {}
    local pastureWelfareAdded = false

    local function appendLines(extraLines)
        local added = 0
        if type(extraLines) == "table" and extraLines ~= lines then
            for _, line in ipairs(extraLines) do
                if type(line) == "table" and line.title ~= nil then
                    lines[#lines + 1] = line
                    added = added + 1
                end
            end
        end
        return added
    end

    for providerId, callback in pairs(manager.infoHudProviders or {}) do
        if type(callback) == "function" then
            providerIds[#providerIds + 1] = tostring(providerId)
        end
    end
    table.sort(providerIds)

    for _, providerId in ipairs(providerIds) do
        local callback = manager.infoHudProviders[providerId]
        local ok, extraLines = pcall(callback, session, lines)
        if not ok then
            logWarning("Info HUD provider '%s' failed: %s", tostring(providerId), tostring(extraLines))
        else
            local added = appendLines(extraLines)
            if providerId == "SheepPastureWelfare" and added > 0 then
                pastureWelfareAdded = true
            end
        end
    end

    -- GIANTS loads each mod in its own Lua environment, so a soft-dependency
    -- provider may not be visible through another mod's global namespace.
    -- Sheep Pasture Welfare publishes its live manager on the mission object;
    -- use that shared reference as a reliable cross-mod fallback.
    if not pastureWelfareAdded and g_currentMission ~= nil then
        local welfareManager = g_currentMission.SheepPastureWelfare
        if welfareManager ~= nil and type(welfareManager.buildGrazingInfoHudLines) == "function" then
            local ok, extraLines = pcall(welfareManager.buildGrazingInfoHudLines, welfareManager, "GoldenHoof", session)
            if not ok then
                if manager.spwInfoHudWarningShown ~= true then
                    manager.spwInfoHudWarningShown = true
                    logWarning("Sheep Pasture Welfare HUD bridge failed: %s", tostring(extraLines))
                end
            else
                appendLines(extraLines)
            end
        end
    end
end

local function ghInfoHudBuildLines(manager, session)
    local sheepCount = math.max(0, math.floor(tonumber(session.sheepCount) or 0))
    local sheepLabel = sheepCount == 1 and ghInfoHudText("gh_hud_sheep_single", "sheep") or ghInfoHudText("gh_hud_sheep_plural", "sheep")
    local remainingFeed = math.max(0, tonumber(session.remainingFeedLitres) or 0)
    local feedPercent = math.max(0, math.min(100, tonumber(session.feedPercent) or 0))
    local statusText, accentuateStatus = ghInfoHudGetStatus(session)

    local lines = {
        {
            title = ghInfoHudText("gh_hud_animals", "Animals"),
            text = string.format("%d %s", sheepCount, sheepLabel),
            accentuate = false
        },
        {
            title = ghInfoHudText("gh_hud_available_food", "Available food"),
            text = ghInfoHudFormatVolume(remainingFeed),
            accentuate = false
        },
        {
            title = ghInfoHudText("gh_hud_food_remaining", "Food remaining"),
            text = string.format("%.0f%%", feedPercent),
            accentuate = false
        },
        {
            title = ghInfoHudText("gh_hud_crop", "Grazing cover"),
            text = ghInfoHudGetCropText(session),
            accentuate = false
        },
        {
            title = ghInfoHudText("gh_hud_status", "Status"),
            text = statusText,
            accentuate = accentuateStatus
        }
    }

    ghInfoHudAppendProviderLines(manager, session, lines)
    return lines
end

local function ghInfoHudEnsureBox(manager)
    if manager.infoHudBox ~= nil then
        return manager.infoHudBox
    end
    if g_client == nil or g_currentMission == nil or g_currentMission.hud == nil or g_currentMission.hud.infoDisplay == nil then
        return nil
    end
    if Platform ~= nil and Platform.playerInfo ~= nil and Platform.playerInfo.showPlaceableInfo == false then
        return nil
    end
    if InfoDisplayKeyValueBox == nil or g_currentMission.hud.infoDisplay.createBox == nil then
        return nil
    end

    local ok, box = pcall(g_currentMission.hud.infoDisplay.createBox, g_currentMission.hud.infoDisplay, InfoDisplayKeyValueBox)
    if ok then
        manager.infoHudBox = box
    else
        logWarning("Could not create the Golden Hoof info HUD: %s", tostring(box))
    end
    return manager.infoHudBox
end

local function ghInfoHudDestroyBox(manager)
    local box = manager.infoHudBox
    manager.infoHudBox = nil
    if box ~= nil and g_currentMission ~= nil and g_currentMission.hud ~= nil and g_currentMission.hud.infoDisplay ~= nil and g_currentMission.hud.infoDisplay.destroyBox ~= nil then
        pcall(g_currentMission.hud.infoDisplay.destroyBox, g_currentMission.hud.infoDisplay, box)
    end
end

function DerwenFieldGrazing.registerInfoHudProvider(providerId, callback)
    if type(providerId) ~= "string" or providerId == "" or type(callback) ~= "function" then
        return false
    end
    DerwenFieldGrazing.infoHudProviders[providerId] = callback
    return true
end

function DerwenFieldGrazing.unregisterInfoHudProvider(providerId)
    if providerId == nil then
        return false
    end
    DerwenFieldGrazing.infoHudProviders[tostring(providerId)] = nil
    return true
end

local function ghGetPastureWelfareManager()
    if SheepPastureWelfare ~= nil then
        return SheepPastureWelfare
    end
    if g_currentMission ~= nil and g_currentMission.SheepPastureWelfare ~= nil then
        return g_currentMission.SheepPastureWelfare
    end
    return nil
end

local function ghApplyPastureWelfareSnapshot(session, snapshot)
    if session == nil or type(snapshot) ~= "table" then
        return false
    end
    session.spwProfileId = tostring(snapshot.profileId or session.spwProfileId or "")
    session.spwCondition = tonumber(snapshot.condition) or session.spwCondition
    session.spwWetness = tonumber(snapshot.wetness) or session.spwWetness
    session.spwPoaching = tonumber(snapshot.poaching) or session.spwPoaching
    session.spwWelfare = tonumber(snapshot.welfare) or session.spwWelfare
    session.spwCapacityFactor = tonumber(snapshot.capacityFactor) or session.spwCapacityFactor or 1
    return true
end

local function ghBuildPastureWelfareSourceReference(session)
    if session == nil then return nil end
    return {
        sourceType = "GOLDEN_HOOF_FIELD",
        sourceId = tonumber(session.fieldId) or 0,
        farmId = math.max(0, math.floor(tonumber(session.farmId) or 0)),
        locationType = "field"
    }
end

local function ghBuildPastureWelfareFacts(session)
    if session == nil then return nil end
    return {
        farmId = session.farmId,
        fieldId = session.fieldId,
        isPaddock = false,
        locationType = "field",
        areaHa = session.areaHa,
        forageAreaSqm = session.forageAreaSqm,
        originX = session.originX,
        originY = session.originY,
        originZ = session.originZ,
        sheepCount = session.sheepCount,
        baseOutdoorCapacity = session.baseOutdoorCapacity,
        storedClusters = session.storedClusters,
        dailyFoodDemandLitres = session.dailyFoodDemandLitres,
        dailyFoodDemandSource = session.dailyFoodDemandSource,
        sustainableForageRemainingLitres = session.sustainableForageRemainingLitres,
        sustainableForageBudgetLitres = session.sustainableForageBudgetLitres,
        remainingFeedLitres = session.remainingFeedLitres,
        totalFeedLitres = session.totalFeedLitres,
        baseTotalFeedLitres = session.baseTotalFeedLitres,
        physicalForageRemainingLitres = session.physicalForageRemainingLitres,
        physicalForageCapacityLitres = session.physicalForageCapacityLitres,
        gateSecure = true,
        grazingPausedByGate = false
    }
end

local function ghSyncPastureWelfareThroughIntegration(session)
    if g_derwenFarming == nil
        or type(g_derwenFarming.resolveProvider) ~= "function"
        or type(g_derwenFarming.callProvider) ~= "function" then
        return false, nil, nil, "shared API unavailable", false
    end
    local source = ghBuildPastureWelfareSourceReference(session)
    local context = {
        source = source,
        sourceType = source ~= nil and source.sourceType or nil,
        sourceId = source ~= nil and source.sourceId or nil,
        farmId = source ~= nil and source.farmId or nil,
        providerId = "GoldenHoof",
        facts = ghBuildPastureWelfareFacts(session)
    }
    local entry = g_derwenFarming:resolveProvider("pasture.condition", context, 2)
    if entry == nil then
        return false, nil, nil, "no pasture.condition contract v2 provider", false
    end
    local ok, snapshot, providerId, errorText = g_derwenFarming:callProvider(
        "pasture.condition",
        entry.providerId,
        "syncPastureState",
        nil,
        context
    )
    if ok and type(snapshot) == "table" then
        return true, snapshot, providerId, nil, true
    end
    return false, nil, providerId, errorText or "provider returned no snapshot", true
end

local function ghSyncPastureWelfareSession(session, applyCapacity)
    if g_server == nil or session == nil then
        return nil
    end

    session.baseTotalFeedLitres = math.max(0, tonumber(session.baseTotalFeedLitres) or tonumber(session.totalFeedLitres) or 0)
    session.physicalForageRemainingLitres = math.max(0, tonumber(session.remainingFeedLitres) or 0)
    session.physicalForageCapacityLitres = math.max(session.physicalForageRemainingLitres, tonumber(session.totalFeedLitres) or 0)

    local sharedOk, snapshot, providerId, sharedError, sharedAttempted = ghSyncPastureWelfareThroughIntegration(session)
    if sharedOk then
        session.spwIntegrationSource = "shared:" .. tostring(providerId or "pasture.condition")
    else
        if sharedAttempted and session.spwSharedFallbackWarningShown ~= true then
            session.spwSharedFallbackWarningShown = true
            logWarning("Shared pasture condition contract failed on field %s; using direct Sheep Pasture Welfare fallback: %s", tostring(session.fieldId), tostring(sharedError))
        end
        local manager = ghGetPastureWelfareManager()
        if manager == nil or type(manager.registerOrUpdateGrazingSession) ~= "function" then
            return nil
        end
        local ok
        ok, snapshot = pcall(manager.registerOrUpdateGrazingSession, manager, "GoldenHoof", session)
        if not ok then
            if session.spwIntegrationWarningShown ~= true then
                session.spwIntegrationWarningShown = true
                logWarning("Sheep Pasture Welfare session update failed on field %s: %s", tostring(session.fieldId), tostring(snapshot))
            end
            return nil
        end
        session.spwIntegrationSource = "direct:SheepPastureWelfare"
    end

    ghApplyPastureWelfareSnapshot(session, snapshot)

    if applyCapacity == true and session.spwCapacityApplied ~= true and type(snapshot) == "table" then
        local factor = math.max(0.10, math.min(1, tonumber(snapshot.capacityFactor) or 1))
        local baseFeed = math.max(0, tonumber(session.baseTotalFeedLitres) or 0)
        local consumed = math.max(0, tonumber(session.totalConsumedLitres) or 0)
        local allowedTotal = math.max(1, baseFeed * factor)
        session.totalFeedLitres = allowedTotal
        session.remainingFeedLitres = math.min(math.max(0, tonumber(session.remainingFeedLitres) or 0), math.max(0, allowedTotal - consumed))
        session.feedPercent = (session.remainingFeedLitres / math.max(1, allowedTotal)) * 100
        session.spwCapacityApplied = true
        local routeText = string.sub(tostring(session.spwIntegrationSource or ""), 1, 7) == "shared:" and "shared contract" or "direct fallback"
        logInfo("Sheep Pasture Welfare forage capacity applied via %s: field=%s condition=%.0f%% factor=%.0f%% feed=%.0f/%.0fL", routeText,
            tostring(session.fieldId), (tonumber(session.spwCondition) or 0) * 100, factor * 100, session.remainingFeedLitres or 0, allowedTotal)
    end

    return snapshot
end

local function ghAdjustPastureWelfareFoodFactor(session, originalFoodFactor)
    local manager = ghGetPastureWelfareManager()
    if g_server == nil or manager == nil or type(manager.getAdjustedGrazingFoodFactor) ~= "function" then
        return originalFoodFactor
    end
    local ok, adjusted = pcall(manager.getAdjustedGrazingFoodFactor, manager, "GoldenHoof", session, originalFoodFactor)
    if ok and tonumber(adjusted) ~= nil then
        return math.max(0, math.min(1, tonumber(adjusted)))
    end
    if not ok and session ~= nil and session.spwHealthWarningShown ~= true then
        session.spwHealthWarningShown = true
        logWarning("Sheep Pasture Welfare health factor failed on field %s: %s", tostring(session.fieldId), tostring(adjusted))
    end
    return originalFoodFactor
end

local function ghEndPastureWelfareSession(session)
    local manager = ghGetPastureWelfareManager()
    if g_server ~= nil and session ~= nil and manager ~= nil and type(manager.endGrazingSession) == "function" then
        pcall(manager.endGrazingSession, manager, "GoldenHoof", session)
    end
end

local function getIsSameField(x, z, fieldId)
    if x == nil or z == nil or fieldId == nil or not isMapReadyForFieldQueries() then
        return false
    end

    local ok, id = pcall(getFieldIdAtPosition, x, z)
    return ok and id ~= nil and tonumber(id) == tonumber(fieldId)
end

local function getSessionSearchRadius(session)
    local savedRadius = toNumber(session ~= nil and session.searchRadius or nil, DerwenFieldGrazing.SEARCH_RADIUS)
    local areaHa = toNumber(session ~= nil and session.areaHa or nil, 1)
    local areaRadius = math.sqrt(math.max(0.1, areaHa) * 10000) * 0.70
    return math.max(savedRadius, math.max(35, math.min(160, areaRadius)))
end

local function getRandomPointInSession(session)
    if session == nil or not isMapReadyForFieldQueries() then return nil, nil end
    if session.compartment ~= nil then return GoldenHoofStripGrazing.randomPoint(session, 3) end
    if GoldenHoofStripGrazing.isRadish(session.fruitName) then return nil, nil end

    local originX = toNumber(session.originX, nil)
    local originZ = toNumber(session.originZ, nil)
    local fieldId = toNumber(session.fieldId, nil)
    if originX == nil or originZ == nil or fieldId == nil then
        return nil, nil
    end

    local maxRadius = getSessionSearchRadius(session)
    for _ = 1, DerwenFieldGrazing.SEARCH_ATTEMPTS do
        local angle = math.random() * math.pi * 2
        local radius = math.sqrt(math.random()) * maxRadius
        local x = originX + math.sin(angle) * radius
        local z = originZ + math.cos(angle) * radius

        if getIsSameField(x, z, fieldId) then
            return x, z
        end
    end

    local fallbackRadii = { maxRadius * 0.65, maxRadius * 0.4, DerwenFieldGrazing.SEARCH_RADIUS }
    for _, fallbackRadius in ipairs(fallbackRadii) do
        for _ = 1, DerwenFieldGrazing.SEARCH_ATTEMPTS do
            local angle = math.random() * math.pi * 2
            local radius = math.sqrt(math.random()) * fallbackRadius
            local x = originX + math.sin(angle) * radius
            local z = originZ + math.cos(angle) * radius

            if getIsSameField(x, z, fieldId) then
                return x, z
            end
        end
    end

    if getIsSameField(originX, originZ, fieldId) then
        return originX, originZ
    end

    return nil, nil
end

local function damageCropAt(x, z, halfSize)
    if not isMapReadyForFieldQueries() then
        return false, "map not ready"
    end

    if FSDensityMapUtil == nil or FSDensityMapUtil.updateWheelDestructionArea == nil then
        return false, "updateWheelDestructionArea missing"
    end

    halfSize = halfSize or DerwenFieldGrazing.DAMAGE_HALF_SIZE
    local ok, err = pcall(FSDensityMapUtil.updateWheelDestructionArea,
        x - halfSize, z - halfSize,
        x + halfSize, z - halfSize,
        x - halfSize, z + halfSize
    )

    if not ok then
        return false, tostring(err)
    end

    return true, nil
end


local function applyWeedingAt(x, z, halfSize)
    halfSize = halfSize or DerwenFieldGrazing.WEEDING_HALF_SIZE
    local args = { x - halfSize, z - halfSize, x + halfSize, z - halfSize, x - halfSize, z + halfSize }

    if FSDensityMapUtil ~= nil and FSDensityMapUtil.updateWeederArea ~= nil then
        local weederArgs = { unpack(args) }
        table.insert(weederArgs, false)
        local ok, changedArea = pcall(FSDensityMapUtil.updateWeederArea, unpack(weederArgs))
        if ok and (tonumber(changedArea) or 0) > 0 then
            return true, tonumber(changedArea) or 0
        end
    end

    local function getWeedState(px, pz)
        if g_currentMission == nil or g_currentMission.weedSystem == nil or getDensityAtWorldPos == nil then
            return 0
        end

        local weedMapId, weedFirstChannel, weedNumChannels = g_currentMission.weedSystem:getDensityMapData()
        if weedMapId == nil or weedFirstChannel == nil or weedNumChannels == nil then
            return 0
        end

        local y = 0
        if getTerrainHeightAtWorldPos ~= nil and g_terrainNode ~= nil then
            y = getTerrainHeightAtWorldPos(g_terrainNode, px, 0, pz)
        end

        local densityBits = getDensityAtWorldPos(weedMapId, px, y, pz)
        if densityBits == nil then
            return 0
        end

        if bit32 ~= nil and bit32.band ~= nil and bit32.rshift ~= nil then
            return bit32.band(bit32.rshift(densityBits, weedFirstChannel), 2 ^ weedNumChannels - 1)
        end

        return math.floor(densityBits / (2 ^ weedFirstChannel)) % (2 ^ weedNumChannels)
    end

    local offsets = {
        { 0, 0 },
        { -halfSize * 0.6, -halfSize * 0.6 },
        { halfSize * 0.6, -halfSize * 0.6 },
        { -halfSize * 0.6, halfSize * 0.6 },
        { halfSize * 0.6, halfSize * 0.6 }
    }

    local hasWeeds = false
    for _, offset in ipairs(offsets) do
        if getWeedState(x + offset[1], z + offset[2]) > 0 then
            hasWeeds = true
            break
        end
    end

    if hasWeeds and FSDensityMapUtil ~= nil and FSDensityMapUtil.removeWeedArea ~= nil then
        local ok = pcall(FSDensityMapUtil.removeWeedArea, unpack(args))
        if ok then
            return true, 1
        end
    end

    return false, 0
end

local function getPrecisionFarmingNitrogenMap()
    local precisionFarming = g_precisionFarming
    if precisionFarming ~= nil and precisionFarming.nitrogenMap ~= nil then
        return precisionFarming.nitrogenMap
    end

    if g_currentMission ~= nil then
        precisionFarming = g_currentMission.precisionFarming or g_currentMission.precisionFarmingModule
        if precisionFarming ~= nil and precisionFarming.nitrogenMap ~= nil then
            return precisionFarming.nitrogenMap
        end
    end

    return nil
end

local function getOrganicSprayTypeDescription()
    if g_sprayTypeManager == nil then
        return nil
    end

    local desc = nil
    if g_sprayTypeManager.getSprayTypeByName ~= nil then
        desc = g_sprayTypeManager:getSprayTypeByName("MANURE")
    end

    if desc == nil and g_sprayTypeManager.getSprayTypeByFillTypeIndex ~= nil and FillType ~= nil and FillType.MANURE ~= nil then
        desc = g_sprayTypeManager:getSprayTypeByFillTypeIndex(FillType.MANURE)
    end

    -- A custom map may omit MANURE as a spray type. Retain a safe PF nitrogen
    -- reward rather than dropping back to the base spray-level map while PF is active.
    if desc == nil and g_sprayTypeManager.getSprayTypeByName ~= nil then
        desc = g_sprayTypeManager:getSprayTypeByName("FERTILIZER")
    end

    return desc
end

local function applyPrecisionFarmingNitrogenAt(nitrogenMap, x, z, halfSize)
    if g_server == nil or nitrogenMap == nil or FSDensityMapUtil == nil or FSDensityMapUtil.updateSprayArea == nil then
        return false, 0, 0, "Precision Farming nitrogen API unavailable"
    end

    if DensityMapParallelogram == nil or DensityMapParallelogram.new == nil or nitrogenMap.preUpdateNitrogenLevelAtArea == nil then
        return false, 0, 0, "Precision Farming nitrogen preparation API unavailable"
    end

    local sprayTypeDesc = getOrganicSprayTypeDescription()
    local sprayTypeIndex = sprayTypeDesc ~= nil and sprayTypeDesc.index or nil
    if sprayTypeIndex == nil then
        return false, 0, 0, "MANURE spray type unavailable"
    end

    local x1, z1 = x - halfSize, z - halfSize
    local x2, z2 = x + halfSize, z - halfSize
    local x3, z3 = x - halfSize, z + halfSize

    local ok, changedArea, totalArea = pcall(function()
        local parallelogram = DensityMapParallelogram.new()
        parallelogram:updateFromWorldPositions(x1, z1, x2, z2, x3, z3)

        nitrogenMap:preUpdateNitrogenLevelAtArea(parallelogram, sprayTypeIndex)
        local changed, total = FSDensityMapUtil.updateSprayArea(x1, z1, x2, z2, x3, z3, sprayTypeIndex, 1)

        if sprayTypeDesc.sprayGroundType ~= nil and FSDensityMapUtil.setGroundTypeLayerArea ~= nil then
            FSDensityMapUtil.setGroundTypeLayerArea(x1, z1, x2, z2, x3, z3, sprayTypeDesc.sprayGroundType)
        end

        if (tonumber(changed) or 0) > 0 and nitrogenMap.setMinimapRequiresUpdate ~= nil then
            nitrogenMap:setMinimapRequiresUpdate(true)
        end

        return changed, total
    end)

    if not ok then
        return false, 0, 0, tostring(changedArea)
    end

    changedArea = tonumber(changedArea) or 0
    totalArea = tonumber(totalArea) or 0
    dbg("Precision Farming organic nitrogen update at %.1f %.1f changed=%s total=%s sprayType=%s", x or 0, z or 0, tostring(changedArea),
        tostring(totalArea), tostring(sprayTypeDesc.name or sprayTypeIndex))
    return changedArea > 0, changedArea, totalArea, nil
end

local function applyBaseGameFertilizerAt(x, z, halfSize)
    if g_currentMission == nil or g_currentMission.fieldGroundSystem == nil or g_terrainNode == nil then
        return false, 0, 0
    end

    local fieldGroundSystem = g_currentMission.fieldGroundSystem
    local sprayLevelMapId, sprayLevelFirstChannel, sprayLevelNumChannels = fieldGroundSystem:getDensityMapData(FieldDensityMap.SPRAY_LEVEL)
    local sprayTypeMapId, sprayTypeFirstChannel, sprayTypeNumChannels = fieldGroundSystem:getDensityMapData(FieldDensityMap.SPRAY_TYPE)
    local groundTypeMapId, groundTypeFirstChannel, groundTypeNumChannels = fieldGroundSystem:getDensityMapData(FieldDensityMap.GROUND_TYPE)

    if sprayLevelMapId == nil or sprayTypeMapId == nil or groundTypeMapId == nil then
        return false, 0, 0
    end

    local sprayLevelMax = fieldGroundSystem:getMaxValue(FieldDensityMap.SPRAY_LEVEL) or 1
    local fertilizerSprayType = nil
    if FieldSprayType ~= nil and FieldSprayType.getValueByType ~= nil and FieldSprayType.FERTILIZER ~= nil then
        fertilizerSprayType = FieldSprayType.getValueByType(FieldSprayType.FERTILIZER)
    end

    if fertilizerSprayType == nil then
        fertilizerSprayType = 1
    end

    local sprayLevelModifier = DensityMapModifier.new(sprayLevelMapId, sprayLevelFirstChannel, sprayLevelNumChannels, g_terrainNode)
    local sprayTypeModifier = DensityMapModifier.new(sprayTypeMapId, sprayTypeFirstChannel, sprayTypeNumChannels, g_terrainNode)
    local fieldFilter = DensityMapFilter.new(groundTypeMapId, groundTypeFirstChannel, groundTypeNumChannels)
    local sprayLevelFilter = DensityMapFilter.new(sprayLevelMapId, sprayLevelFirstChannel, sprayLevelNumChannels)

    fieldFilter:setValueCompareParams(DensityValueCompareType.GREATER, 0)
    sprayLevelFilter:setValueCompareParams(DensityValueCompareType.BETWEEN, 0, math.max(0, sprayLevelMax - 1))

    local x1, z1 = x - halfSize, z - halfSize
    local x2, z2 = x + halfSize, z - halfSize
    local x3, z3 = x - halfSize, z + halfSize

    sprayLevelModifier:setParallelogramWorldCoords(x1, z1, x2, z2, x3, z3, DensityCoordType.POINT_POINT_POINT)
    sprayTypeModifier:setParallelogramWorldCoords(x1, z1, x2, z2, x3, z3, DensityCoordType.POINT_POINT_POINT)

    local ok, r1, r2, r3, r4 = pcall(function()
        sprayTypeModifier:executeSet(fertilizerSprayType, sprayLevelFilter, fieldFilter)
        local a, b, c, d = sprayLevelModifier:executeAddWithStats(1, sprayLevelFilter, fieldFilter)
        return a, b, c, d
    end)

    if not ok then
        dbg("Fertiliser density update failed at %.1f %.1f: %s", x or 0, z or 0, tostring(r1))
        return false, 0, 0
    end

    local changed = tonumber(r3) or tonumber(r2) or 0
    local total = tonumber(r4) or 0
    dbg("Basegame fertiliser density update at %.1f %.1f changed=%s total=%s", x or 0, z or 0, tostring(changed), tostring(total))
    return changed > 0, changed, total
end

local function applyFertilizerAt(x, z, halfSize)
    halfSize = halfSize or DerwenFieldGrazing.FERTILITY_APPLICATION_HALF_SIZE

    local nitrogenMap = getPrecisionFarmingNitrogenMap()
    if nitrogenMap ~= nil then
        local applied, changed, total, err = applyPrecisionFarmingNitrogenAt(nitrogenMap, x, z, halfSize)
        if err ~= nil and DerwenFieldGrazing.pfNitrogenWarningShown ~= true then
            DerwenFieldGrazing.pfNitrogenWarningShown = true
            logWarning("Precision Farming is active, but the organic nitrogen reward could not be applied: %s", tostring(err))
        end
        return applied, changed, total, "precisionFarming"
    end

    local applied, changed, total = applyBaseGameFertilizerAt(x, z, halfSize)
    return applied, changed, total, "basegame"
end

local getVisualSheepPositionForDamage

local function applyGrazingFertilityBenefit(session)
    if session == nil then
        return false
    end

    local sheepCount = math.max(1, math.floor(toNumber(session.sheepCount, 1)))
    local benefitMultiplier = getBenefitMultiplier()
    local maxAttempts = math.max(1, math.floor(DerwenFieldGrazing.FERTILITY_APPLICATION_POINTS * benefitMultiplier))
    local attempts = math.max(1, math.min(maxAttempts, math.ceil(sheepCount * 0.4 * benefitMultiplier)))

    local densityPatches = 0
    local changedPixels = 0
    local totalPixels = 0
    local fertilityMode = getPrecisionFarmingNitrogenMap() ~= nil and "precisionFarming" or "basegame"

    for i = 1, attempts do
        local x, z = getVisualSheepPositionForDamage(session, i)
        if i > sheepCount then
            local randomX, randomZ = getRandomPointInSession(session)
            if randomX ~= nil and randomZ ~= nil then
                x, z = randomX, randomZ
            end
        end

        if x ~= nil and z ~= nil and (session.compartment == nil or GoldenHoofStripGrazing.patchAllowed(session, x, z, DerwenFieldGrazing.FERTILITY_APPLICATION_HALF_SIZE)) then
            local ok, changed, total, appliedMode = applyFertilizerAt(x, z, DerwenFieldGrazing.FERTILITY_APPLICATION_HALF_SIZE)
            fertilityMode = appliedMode or fertilityMode
            if ok then
                densityPatches = densityPatches + 1
                changedPixels = changedPixels + (tonumber(changed) or 0)
                totalPixels = totalPixels + (tonumber(total) or 0)
            end
        end
    end

    session.fertilityPatches = (session.fertilityPatches or 0) + densityPatches
    session.fertilityAttempts = (session.fertilityAttempts or 0) + attempts
    session.fertilityChangedPixels = (session.fertilityChangedPixels or 0) + changedPixels
    session.fertilityTotalPixels = (session.fertilityTotalPixels or 0) + totalPixels

    if densityPatches > 0 and changedPixels > 0 then
        session.fertilityAttempted = true
        session.fertilityApplied = true
        session.fertilityMode = fertilityMode
        local rewardText = fertilityMode == "precisionFarming" and "Precision Farming organic nitrogen" or "basegame fertiliser"
        logInfo("Sheep grazing has added %s on field %s. densityPatches=%d/%d changedPixels=%d benefit=%s totals: fertPatches=%d.", rewardText,
            tostring(session.fieldId), densityPatches, attempts, changedPixels, getBenefitSettingText(), session.fertilityPatches or 0)
        if session.fertilityMessageShown ~= true then
            session.fertilityMessageShown = true
            showInfoMessage(string.format("Golden Hoof: sheep grazing has improved field fertility on field %s.", tostring(session.fieldId)))
        end
        return true
    end

    session.fertilityAttempted = false
    local rewardText = fertilityMode == "precisionFarming" and "Precision Farming organic nitrogen" or "basegame fertiliser"
    logInfo("Sheep grazing reached a fertility interval on field %s, but no %s could be applied yet. Golden Hoof will retry after more grazing activity.", tostring(session.fieldId), rewardText)
    return false
end

local function getTerrainYAtWorldPosition(x, z, fallbackY)
    if g_currentMission ~= nil and g_currentMission.terrainRootNode ~= nil and getTerrainHeightAtWorldPos ~= nil then
        local ok, y = pcall(getTerrainHeightAtWorldPos, g_currentMission.terrainRootNode, x, 0, z)
        if ok and y ~= nil then
            return y
        end
    end

    return fallbackY or 0
end

local function getYawFromDirection(dx, dz)
    if math.atan2 ~= nil then
        return math.atan2(dx, dz)
    end

    if dz == nil or math.abs(dz) < 0.0001 then
        if dx ~= nil and dx < 0 then
            return -math.pi * 0.5
        end
        return math.pi * 0.5
    end

    local yaw = math.atan(dx / dz)
    if dz < 0 then
        yaw = yaw + math.pi
    end
    return yaw
end

local function getSheepAnimalTypeFromSystem()
    local animalSystem = g_currentMission ~= nil and g_currentMission.animalSystem or nil
    if animalSystem == nil then
        return nil
    end

    if AnimalType ~= nil and AnimalType.SHEEP ~= nil and animalSystem.getTypeByIndex ~= nil then
        local ok, animalType = pcall(animalSystem.getTypeByIndex, animalSystem, AnimalType.SHEEP)
        if ok and animalType ~= nil and animalType.configFilename ~= nil then
            return animalType
        end
    end

    if animalSystem.types ~= nil then
        for _, animalType in pairs(animalSystem.types) do
            local text = string.upper(tostring(animalType.name or animalType.groupTitle or animalType.title or ""))
            if string.find(text, "SHEEP") ~= nil and animalType.configFilename ~= nil then
                return animalType
            end
        end
    end

    return nil
end

local function getAnimalTypeFromCluster(cluster)
    local animalSystem = g_currentMission ~= nil and g_currentMission.animalSystem or nil
    if animalSystem == nil or cluster == nil or cluster.subTypeIndex == nil then
        return getSheepAnimalTypeFromSystem()
    end

    if animalSystem.getSubTypeByIndex ~= nil then
        local okSubType, subType = pcall(animalSystem.getSubTypeByIndex, animalSystem, cluster.subTypeIndex)
        if okSubType and subType ~= nil and subType.typeIndex ~= nil and animalSystem.types ~= nil then
            local animalType = animalSystem.types[subType.typeIndex]
            if animalType ~= nil and animalType.configFilename ~= nil then
                return animalType
            end
        end
    end

    if animalSystem.getTypeIndexBySubTypeIndex ~= nil and animalSystem.getTypeByIndex ~= nil then
        local okIndex, animalTypeIndex = pcall(animalSystem.getTypeIndexBySubTypeIndex, animalSystem, cluster.subTypeIndex)
        if okIndex and animalTypeIndex ~= nil then
            local okType, animalType = pcall(animalSystem.getTypeByIndex, animalSystem, animalTypeIndex)
            if okType and animalType ~= nil and animalType.configFilename ~= nil then
                return animalType
            end
        end
    end

    return getSheepAnimalTypeFromSystem()
end



local function getAnimalTypeIndexFromCluster(cluster, fallbackAnimalType)
    local animalSystem = g_currentMission ~= nil and g_currentMission.animalSystem or nil
    if animalSystem == nil then
        return fallbackAnimalType ~= nil and fallbackAnimalType.index or nil
    end

    local subTypeIndex = nil
    if cluster ~= nil then
        subTypeIndex = cluster.subTypeIndex
        if subTypeIndex == nil and type(cluster.getSubTypeIndex) == "function" then
            local ok, result = pcall(cluster.getSubTypeIndex, cluster)
            if ok then
                subTypeIndex = result
            end
        end
    end

    if subTypeIndex ~= nil and animalSystem.getSubTypeByIndex ~= nil then
        local ok, subType = pcall(animalSystem.getSubTypeByIndex, animalSystem, subTypeIndex)
        if ok and subType ~= nil and subType.typeIndex ~= nil then
            return subType.typeIndex
        end
    end

    if subTypeIndex ~= nil and animalSystem.getTypeIndexBySubTypeIndex ~= nil then
        local ok, typeIndex = pcall(animalSystem.getTypeIndexBySubTypeIndex, animalSystem, subTypeIndex)
        if ok and typeIndex ~= nil then
            return typeIndex
        end
    end

    if fallbackAnimalType ~= nil then
        if fallbackAnimalType.index ~= nil then
            return fallbackAnimalType.index
        end
        if animalSystem.types ~= nil then
            for typeIndex, animalType in pairs(animalSystem.types) do
                if animalType == fallbackAnimalType then
                    return typeIndex
                end
            end
        end
    end

    return AnimalType ~= nil and AnimalType.SHEEP or nil
end

local function createNativeVisualPlaceableProxy(animalTypeIndex, ownerFarmId)
    local proxy = {
        animalTypeIndex = animalTypeIndex,
        ownerFarmId = tonumber(ownerFarmId) or 0,
        spec_husbandryAnimals = {
            clusterSystem = {
                updateIdMapping = function() end
            }
        }
    }

    function proxy:getAnimalTypeIndex()
        return self.animalTypeIndex or (AnimalType ~= nil and AnimalType.SHEEP or 1)
    end

    -- Once the temporary native visual husbandry is registered with the mission
    -- HusbandrySystem, GIANTS treats its placeable proxy like a normal husbandry
    -- for player targeting/access checks.  AccessHandler therefore requires the
    -- standard ownership interface while the animal info HUD is visible.
    function proxy:getOwnerFarmId()
        return tonumber(self.ownerFarmId) or 0
    end

    -- GIANTS PlayerInputComponent queries this when targeting a native animal
    -- collision node. Match FP's visual proxy: GH sheep/goats are not rideable.
    function proxy:getAnimalSupportsRiding(clusterId)
        return false
    end

    return proxy
end

local function resolveRelativeFilename(filename, primaryDirectory, fallbackDirectory)
    if filename == nil or filename == "" then
        return nil
    end

    local candidates = {}
    local primaryCandidate = Utils.getFilename(filename, primaryDirectory or "")
    table.insert(candidates, primaryCandidate)
    if fallbackDirectory ~= nil and fallbackDirectory ~= "" then
        local fallbackCandidate = Utils.getFilename(filename, fallbackDirectory)
        table.insert(candidates, fallbackCandidate)
    end

    for _, candidate in ipairs(candidates) do
        if candidate ~= nil and candidate ~= "" and (fileExists == nil or fileExists(candidate)) then
            return candidate
        end
    end

    return candidates[1]
end

local function getNodeByIndex(root, index)
    if root == nil or root == 0 or index == nil or index == "" then
        return nil
    end

    local safeIndex = tostring(index):gsub(">", "|")
    if I3DUtil ~= nil and I3DUtil.indexToObject ~= nil then
        local ok, node = pcall(I3DUtil.indexToObject, root, safeIndex)
        if ok and node ~= nil and node ~= 0 then
            return node
        end
    end

    local numericIndex = tonumber(safeIndex)
    if numericIndex ~= nil and getNumOfChildren ~= nil and getChildAt ~= nil then
        if numericIndex >= 0 and numericIndex < getNumOfChildren(root) then
            return getChildAt(root, numericIndex)
        end
    end

    return nil
end

local function setVisibilityRecursive(node, visible)
    if node == nil or node == 0 then
        return
    end

    pcall(setVisibility, node, visible)

    if getNumOfChildren == nil or getChildAt == nil then
        return
    end

    local okCount, childCount = pcall(getNumOfChildren, node)
    if not okCount or childCount == nil then
        return
    end

    for i = 0, childCount - 1 do
        local okChild, child = pcall(getChildAt, node, i)
        if okChild and child ~= nil and child ~= 0 then
            setVisibilityRecursive(child, visible)
        end
    end
end

local EXTRA_SHEEP_BREED_TEXTURE_INDEX = {
    TEXEL = 1,
    SUFFOLK = 2,
    BLUE_FACED_LEICESTER = 3,
    BLACKFACE = 4,
    BLACK_FACE = 4,
    JACOB = 5,
    CHEVIOT = 6,
    BELCLARE = 7,
    KERRY_HILL = 8,
    KERRYHILL = 8,
    BORDER_LEICESTER = 9,
    NORFOLK = 10,
    NORFOLK_HORN = 10,
    EASYCARE = 11,
    DORSET = 12,
    DORSET_HORN = 12
}

local function getClusterBreedTextureIndex(cluster)
    if cluster == nil or cluster.subTypeIndex == nil or g_currentMission == nil or g_currentMission.animalSystem == nil then
        return nil
    end

    local subType = nil
    if g_currentMission.animalSystem.getSubTypeByIndex ~= nil then
        local ok, result = pcall(g_currentMission.animalSystem.getSubTypeByIndex, g_currentMission.animalSystem, cluster.subTypeIndex)
        if ok then
            subType = result
        end
    end

    if subType == nil then
        return nil
    end

    local parts = {
        subType.breed,
        subType.subType,
        subType.name,
        subType.fillTypeName,
        subType.title,
        subType.storeName,
        subType.displayName
    }

    for _, value in ipairs(parts) do
        local text = string.upper(tostring(value or "")):gsub("[^A-Z0-9]+", "_")
        if EXTRA_SHEEP_BREED_TEXTURE_INDEX[text] ~= nil then
            return EXTRA_SHEEP_BREED_TEXTURE_INDEX[text], text
        end

        for key, index in pairs(EXTRA_SHEEP_BREED_TEXTURE_INDEX) do
            if string.find(text, key, 1, true) ~= nil then
                return index, text
            end
        end
    end

    return nil
end

local function readVisualTextureTile(configXml, selectedKey, cluster)
    if configXml == nil or selectedKey == nil then
        return nil
    end

    local textureCount = 0
    while configXml:hasProperty(string.format("%s.assets.texture(%d)", selectedKey, textureCount)) do
        textureCount = textureCount + 1
    end

    if textureCount <= 0 then
        return nil
    end

    local textureIndex = 0
    local breedTextureIndex, breedText = getClusterBreedTextureIndex(cluster)
    if breedTextureIndex ~= nil and textureCount > 1 then
        textureIndex = math.max(0, math.min(textureCount - 1, breedTextureIndex - 1))
    end

    local textureKey = string.format("%s.assets.texture(%d)", selectedKey, textureIndex)
    local tileU = configXml:getInt(textureKey .. "#tileUIndex", 0)
    local tileV = configXml:getInt(textureKey .. "#tileVIndex", 0)
    local numU = math.max(1, configXml:getInt(textureKey .. "#numTilesU", 1))
    local numV = math.max(1, configXml:getInt(textureKey .. "#numTilesV", 1))

    return {
        x = 1 / numU,
        y = 1 / numV,
        z = tileU / numU,
        w = tileV / numV,
        textureIndex = textureIndex,
        textureCount = textureCount,
        breed = breedText,
        tileU = tileU,
        tileV = tileV,
        numU = numU,
        numV = numV
    }
end

local function applyVisualTextureTile(node, visualInfo)
    if node == nil or node == 0 or visualInfo == nil or visualInfo.textureTile == nil then
        return false
    end

    local tile = visualInfo.textureTile
    local targetNode = getNodeByIndex(node, visualInfo.meshIndex) or node

    if I3DUtil ~= nil and I3DUtil.setShaderParameterRec ~= nil then
        local okAtlas = pcall(I3DUtil.setShaderParameterRec, targetNode, "atlasInvSizeAndOffsetUV", tile.x, tile.y, tile.z, tile.w, false)
        pcall(I3DUtil.setShaderParameterRec, targetNode, "mirrorScaleAndOffsetUV", 1, 1, 0, 0, false)
        pcall(I3DUtil.setShaderParameterRec, targetNode, "dirt", 0, nil, nil, nil)
        return okAtlas
    end

    if setShaderParameter ~= nil then
        local okAtlas = pcall(setShaderParameter, targetNode, "atlasInvSizeAndOffsetUV", tile.x, tile.y, tile.z, tile.w, false)
        pcall(setShaderParameter, targetNode, "mirrorScaleAndOffsetUV", 1, 1, 0, 0, false)
        pcall(setShaderParameter, targetNode, "dirt", 0, nil, nil, nil)
        return okAtlas
    end

    return false
end

local function getClusterSubType(cluster)
    if cluster == nil or cluster.subTypeIndex == nil or g_currentMission == nil or g_currentMission.animalSystem == nil then
        return nil
    end

    local animalSystem = g_currentMission.animalSystem
    if animalSystem.getSubTypeByIndex ~= nil then
        local ok, subType = pcall(animalSystem.getSubTypeByIndex, animalSystem, cluster.subTypeIndex)
        if ok then
            return subType
        end
    end

    if animalSystem.subTypes ~= nil then
        return animalSystem.subTypes[cluster.subTypeIndex]
    end

    return nil
end

local function getClusterSubTypeName(cluster)
    local subType = getClusterSubType(cluster)
    if subType == nil then
        return "unknown"
    end

    return tostring(subType.name or subType.fillTypeName or subType.title or subType.displayName or subType.subType or "unknown")
end

local function getVisualTextureTileFromVisual(visual)
    if visual == nil or visual.visualAnimal == nil or visual.visualAnimal.variations == nil then
        return nil
    end

    local variation = visual.visualAnimal.variations[1]
    if variation == nil then
        return nil
    end

    local numU = math.max(1, tonumber(variation.numTilesU) or 1)
    local numV = math.max(1, tonumber(variation.numTilesV) or 1)
    local tileU = tonumber(variation.tileUIndex) or 0
    local tileV = tonumber(variation.tileVIndex) or 0

    return {
        x = 1 / numU,
        y = 1 / numV,
        z = tileU / numU,
        w = tileV / numV,
        textureIndex = 0,
        textureCount = #visual.visualAnimal.variations,
        breed = "animalSystem",
        tileU = tileU,
        tileV = tileV,
        numU = numU,
        numV = numV
    }
end

local function getClusterVisualData(cluster)
    if cluster == nil or cluster.subTypeIndex == nil or g_currentMission == nil or g_currentMission.animalSystem == nil then
        return nil
    end

    local animalSystem = g_currentMission.animalSystem
    local age = 0
    if cluster.getAge ~= nil then
        local okAge, result = pcall(cluster.getAge, cluster)
        if okAge and result ~= nil then
            age = result
        end
    elseif cluster.age ~= nil then
        age = cluster.age
    end

    local visual = nil
    if animalSystem.getVisualByAge ~= nil then
        local okVisual, result = pcall(animalSystem.getVisualByAge, animalSystem, cluster.subTypeIndex, age)
        if okVisual then
            visual = result
        end
    end

    if visual == nil then
        return nil
    end

    local visualAnimal = visual.visualAnimal or {}
    local tile = getVisualTextureTileFromVisual(visual)
    local numAnimals = 1
    if getClusterAnimalCount ~= nil then
        numAnimals = getClusterAnimalCount(cluster)
    else
        numAnimals = tonumber(cluster.numAnimals) or 1
    end

    return {
        clusterId = cluster.id,
        subTypeIndex = cluster.subTypeIndex,
        subTypeName = getClusterSubTypeName(cluster),
        age = age,
        numAnimals = numAnimals,
        visualAnimalIndex = visual.visualAnimalIndex,
        minAge = visual.minAge,
        filename = visualAnimal.filename,
        filenamePosed = visualAnimal.filenamePosed,
        variationCount = visualAnimal.variations ~= nil and #visualAnimal.variations or 0,
        textureTile = tile,
        animalTypeName = getAnimalTypeFromCluster(cluster) ~= nil and getAnimalTypeFromCluster(cluster).name or nil,
        animalConfigFilename = getAnimalTypeFromCluster(cluster) ~= nil and getAnimalTypeFromCluster(cluster).configFilename or nil
    }
end

local function normaliseVisualPath(path)
    return tostring(path or ""):gsub("\\", "/")
end

local function resolveExistingVisualModelPath(path)
    local source = normaliseVisualPath(path)
    if source == "" then
        return source
    end

    if fileExists == nil or fileExists(source) then
        return source
    end

    local basename = source:match("([^/]+)$")
    if basename == nil or basename == "" then
        return source
    end

    local candidates = {}

    local rlRoot = source:match("^(.*FS25_RealisticLivestockRM/)" )
    if rlRoot ~= nil then
        table.insert(candidates, rlRoot .. "animals/domesticated/sheep/" .. basename)
        table.insert(candidates, rlRoot .. "animals/domesticated/cow/" .. basename)
        table.insert(candidates, rlRoot .. "animals/domesticated/pigs/" .. basename)
    end

    local sheepBreedRoot = source:match("^(.*FS25_SheepBreedsRLRM/)" )
    if sheepBreedRoot ~= nil then
        table.insert(candidates, sheepBreedRoot .. "animals/domesticated/sheep/" .. basename)
    end

    for _, candidate in ipairs(candidates) do
        if candidate ~= nil and candidate ~= "" and (fileExists == nil or fileExists(candidate)) then
            return candidate
        end
    end

    return source
end

local function canApplyClusterVisualTileToTemplate(visualData, templateInfo)
    if visualData == nil or visualData.textureTile == nil or templateInfo == nil then
        return false
    end

    local templateSource = normaliseVisualPath(templateInfo.source)
    local filename = normaliseVisualPath(visualData.filename)
    local filenamePosed = normaliseVisualPath(visualData.filenamePosed)

    if filename ~= "" and templateSource ~= "" and templateSource == filename then
        return true
    end

    if filenamePosed ~= "" and templateSource ~= "" and string.find(filenamePosed, "sheepEwe", 1, true) ~= nil and string.find(templateSource, "sheepEwe", 1, true) ~= nil then
        return true
    end

    return false
end

local function logClusterVisualDiagnostics(session)
    if session == nil or session.storedClusters == nil then
        return
    end

    logInfo(("Visual continuity diagnostic: %d stored cluster(s), sheep=%d. Field visuals now prefer native GIANTS AnimalClusterHusbandry visuals "
        .. "where available, with manual animated visual fallback."), #session.storedClusters, session.sheepCount or 0)

    for i, cluster in ipairs(session.storedClusters) do
        local visualData = getClusterVisualData(cluster)
        if visualData ~= nil then
            local tile = visualData.textureTile
            if tile ~= nil then
                logInfo("Visual continuity cluster %d: id=%s subType=%s(%s) age=%s animals=%s visualIndex=%s model=%s posed=%s textures=%s tile=%s,%s atlas=%.3f %.3f %.3f %.3f",
                    i, tostring(visualData.clusterId), tostring(visualData.subTypeName), tostring(visualData.subTypeIndex), tostring(visualData.age),
                    tostring(visualData.numAnimals), tostring(visualData.visualAnimalIndex), tostring(visualData.filename), tostring(visualData.filenamePosed),
                    tostring(visualData.variationCount), tostring(tile.tileU), tostring(tile.tileV), tile.x or 1, tile.y or 1, tile.z or 0, tile.w or 0)
            else
                logInfo("Visual continuity cluster %d: id=%s subType=%s(%s) age=%s animals=%s visualIndex=%s model=%s posed=%s textures=%s", i,
                    tostring(visualData.clusterId), tostring(visualData.subTypeName), tostring(visualData.subTypeIndex), tostring(visualData.age),
                    tostring(visualData.numAnimals), tostring(visualData.visualAnimalIndex), tostring(visualData.filename), tostring(visualData.filenamePosed),
                    tostring(visualData.variationCount))
            end
        else
            logInfo("Visual continuity cluster %d: %s visualData=unavailable", i, getClusterDebugText ~= nil and getClusterDebugText(cluster) or tostring(cluster))
        end
    end
end

local function getVisualDataForVisualIndex(session, visualIndex)
    if session == nil or session.storedClusters == nil or #session.storedClusters == 0 then
        return nil
    end

    local total = 0
    for _, cluster in ipairs(session.storedClusters) do
        local count = 1
        if getClusterAnimalCount ~= nil then
            count = getClusterAnimalCount(cluster)
        else
            count = tonumber(cluster.numAnimals) or 1
        end
        total = total + math.max(0, count)
    end

    if total <= 0 then
        return getClusterVisualData(session.storedClusters[1])
    end

    local target = ((visualIndex - 1) % total) + 1
    local running = 0
    for _, cluster in ipairs(session.storedClusters) do
        local count = 1
        if getClusterAnimalCount ~= nil then
            count = getClusterAnimalCount(cluster)
        else
            count = tonumber(cluster.numAnimals) or 1
        end
        running = running + math.max(0, count)
        if target <= running then
            return getClusterVisualData(cluster)
        end
    end

    return getClusterVisualData(session.storedClusters[1])
end

local function addUniqueClipCandidate(target, clip)
    if clip == nil or clip == "" then
        return
    end

    for _, existing in ipairs(target) do
        if existing == clip then
            return
        end
    end

    table.insert(target, clip)
end

local function collectAnimationClipCandidates(animationXmlFilename)
    local candidates = {
        idle = {"idle1", "idle", "graze1", "graze"},
        walk = {"walk1", "walk", "walk2"},
        graze = {"graze1", "graze", "eat1", "eat", "idle1", "idle"}
    }

    if animationXmlFilename == nil or animationXmlFilename == "" or XMLFile == nil then
        return candidates
    end

    local xmlFile = XMLFile.load("DerwenFieldGrazingAnimationXML", animationXmlFilename)
    if xmlFile == nil then
        return candidates
    end

    local found = { idle = {}, walk = {}, graze = {} }

    if xmlFile.iterate ~= nil then
        xmlFile:iterate("animation.states.state", function(_, stateKey)
            local stateId = string.lower(tostring(xmlFile:getString(stateKey .. "#id") or ""))
            xmlFile:iterate(stateKey .. ".animation", function(_, animKey)
                local animId = string.lower(tostring(xmlFile:getString(animKey .. "#id") or ""))
                local target = nil

                if stateId == "walk" or animId == "walk" or string.find(stateId, "walk") ~= nil or string.find(animId, "walk") ~= nil then
                    target = found.walk
                elseif stateId == "graze" or animId == "graze" or string.find(stateId, "graze") ~= nil or string.find(animId,
                    "graze") ~= nil or string.find(stateId, "eat") ~= nil or string.find(animId, "eat") ~= nil or string.find(stateId, "chew") ~= nil or string.find(animId, "chew") ~= nil then
                    target = found.graze
                elseif stateId == "idle" or animId == "idle" or string.find(stateId, "idle") ~= nil or string.find(animId, "idle") ~= nil or string.find(stateId,
                    "rest") ~= nil or string.find(animId, "rest") ~= nil then
                    target = found.idle
                end

                if target ~= nil then
                    addUniqueClipCandidate(target, xmlFile:getString(animKey .. "#clip"))
                    addUniqueClipCandidate(target, xmlFile:getString(animKey .. "#clipLeft"))
                    addUniqueClipCandidate(target, xmlFile:getString(animKey .. "#clipRight"))
                end
            end)
        end)
    end

    xmlFile:delete()

    for key, list in pairs(found) do
        for i = #list, 1, -1 do
            addUniqueClipCandidate(candidates[key], list[i])
            table.insert(candidates[key], 1, list[i])
        end
    end

    return candidates
end

local function resolveLocomotionAnimationXml(locomotionFilename, visualDirectory, fallbackDirectory)
    if locomotionFilename == nil or locomotionFilename == "" or XMLFile == nil then
        return nil
    end

    local fullLocomotion = resolveRelativeFilename(locomotionFilename, visualDirectory, fallbackDirectory)
    if fullLocomotion == nil or fullLocomotion == "" then
        return nil
    end

    local locomotionXml = XMLFile.load("DerwenFieldGrazingLocomotionXML", fullLocomotion)
    if locomotionXml == nil then
        return nil
    end

    local animationFilename = locomotionXml:getString("locomotion.animation#filename")
    locomotionXml:delete()

    if animationFilename == nil or animationFilename == "" then
        return nil
    end

    local splitPath = string.split(fullLocomotion, "/")
    local locomotionDirectory = ""
    if splitPath ~= nil and #splitPath > 1 then
        locomotionDirectory = table.concat(splitPath, "/", 1, #splitPath - 1) .. "/"
    end

    return resolveRelativeFilename(animationFilename, locomotionDirectory, fallbackDirectory or visualDirectory)
end

local tuneAnimationClipCandidatesForVisual

local function tryAttachAnimalAnimation(node, visualInfo)
    if node == nil or node == 0 or visualInfo == nil then
        return false
    end

    if not DerwenFieldGrazing.ENABLE_ANIMATED_VISUAL_SHEEP then
        visualInfo.animationReady = false
        visualInfo.animationDisabled = true
        dbg("Animated visual sheep attachment is disabled for this safety build; using breed visual model only.")
        return false
    end

    if visualInfo.animationFilename == nil or visualInfo.animationFilename == "" then
        dbg("No animal animation filename found for sheep visual source %s", tostring(visualInfo.source))
        return false
    end

    if cloneAnimCharacterSet == nil or getAnimCharacterSet == nil then
        dbg("Animal animation API not available; using non-animated visual sheep.")
        return false
    end

    local okLoad, animationI3D = pcall(loadI3DFile, visualInfo.animationFilename, false, false, false)
    if not okLoad or animationI3D == nil or animationI3D == 0 then
        logWarning("Could not load sheep animation source: %s", tostring(visualInfo.animationFilename))
        return false
    end

    local skeletonIndex = visualInfo.skeletonIndex or "0"
    local sourceSkeleton = getNodeByIndex(animationI3D, skeletonIndex)
    local targetSkeleton = getNodeByIndex(node, skeletonIndex)
    local cloned = false
    local useSkeleton = false

    if sourceSkeleton ~= nil and sourceSkeleton ~= 0 and targetSkeleton ~= nil and targetSkeleton ~= 0 then
        local sourceSkin = getNumOfChildren(sourceSkeleton) > 0 and getChildAt(sourceSkeleton, 0) or nil
        local targetSkin = getNumOfChildren(targetSkeleton) > 0 and getChildAt(targetSkeleton, 0) or nil

        if sourceSkin ~= nil and targetSkin ~= nil then
            local okClone, result = pcall(cloneAnimCharacterSet, sourceSkin, targetSkin)
            cloned = okClone and result == true
        end

        if not cloned then
            local okClone, result = pcall(cloneAnimCharacterSet, sourceSkeleton, targetSkeleton)
            cloned = okClone and result == true
            useSkeleton = cloned
        end
    end

    delete(animationI3D)

    if not cloned then
        logWarning("Could not attach sheep animation set from %s", tostring(visualInfo.animationFilename))
        return false
    end

    visualInfo.animationUsesSkeleton = useSkeleton
    visualInfo.animationReady = true
    visualInfo.clipCandidates = collectAnimationClipCandidates(visualInfo.animationXmlFilename)
    tuneAnimationClipCandidatesForVisual(visualInfo)

    if DerwenFieldGrazing.visualAnimationDebug then
        logInfo("Attached sheep animation source=%s animation=%s locomotionAnimation=%s useSkeleton=%s", tostring(visualInfo.source),
            tostring(visualInfo.animationFilename), tostring(visualInfo.animationXmlFilename), tostring(useSkeleton))
    end

    return true
end

local function normalizeVisualSheepNodeForAnimation(node, visualInfo)
    if node == nil or node == 0 or visualInfo == nil then
        return
    end

    local skeletonIndex = visualInfo.skeletonIndex
    local meshIndex = visualInfo.meshIndex
    if skeletonIndex == nil or meshIndex == nil or tostring(skeletonIndex) == "0" then
        return
    end

    if createTransformGroup == nil or link == nil or delete == nil then
        return
    end

    local skeletonNode = getNodeByIndex(node, skeletonIndex)
    local meshNode = getNodeByIndex(node, meshIndex)
    if skeletonNode == nil or skeletonNode == 0 or meshNode == nil or meshNode == 0 then
        return
    end

    local okTmp, tmp = pcall(createTransformGroup, "_gh_anim_norm_tmp")
    if not okTmp or tmp == nil or tmp == 0 then
        return
    end

    pcall(link, getRootNode(), tmp)
    pcall(link, tmp, meshNode)
    pcall(link, node, meshNode)
    pcall(delete, tmp)
end

local function getAnimationSetForVisual(node, visualInfo)
    if node == nil or node == 0 or visualInfo == nil or getAnimCharacterSet == nil then
        return nil
    end

    normalizeVisualSheepNodeForAnimation(node, visualInfo)

    local skeleton = getNodeByIndex(node, visualInfo.skeletonIndex or "0")
    if skeleton == nil or skeleton == 0 then
        return nil
    end

    local skin = getNumOfChildren(skeleton) > 0 and getChildAt(skeleton, 0) or nil
    local animNode = visualInfo.animationUsesSkeleton and skeleton or skin
    if animNode == nil or animNode == 0 then
        animNode = skeleton
    end

    local ok, animationSet = pcall(getAnimCharacterSet, animNode)
    if ok and animationSet ~= nil and animationSet ~= 0 then
        return animationSet
    end

    return nil
end

local function pickAnimationClip(animationSet, candidates)
    if animationSet == nil or getAnimClipIndex == nil or candidates == nil then
        return nil, nil
    end

    for _, clipName in ipairs(candidates) do
        local ok, clipIndex = pcall(getAnimClipIndex, animationSet, clipName)
        if ok and type(clipIndex) == "number" and clipIndex >= 0 then
            return clipName, clipIndex
        end
    end

    return nil, nil
end


local function getVisualSourceLower(sheepOrInfo)
    if sheepOrInfo == nil then
        return ""
    end
    local info = sheepOrInfo.visualInfo or sheepOrInfo
    return string.lower(tostring(info.source or info.clusterVisualSource or ""))
end

local function isYoungOrGoatVisual(sheepOrInfo)
    local source = getVisualSourceLower(sheepOrInfo)
    return string.find(source, "sheeplamb", 1, true) ~= nil or string.find(source, "goat", 1, true) ~= nil
end

local function prioritiseClipCandidates(target, preferred)
    if target == nil or preferred == nil then
        return
    end
    local existing = {}
    for _, clip in ipairs(target) do
        existing[clip] = true
    end
    for i = #preferred, 1, -1 do
        local clip = preferred[i]
        if clip ~= nil and clip ~= "" then
            if not existing[clip] then
                table.insert(target, 1, clip)
                existing[clip] = true
            else
                for index = #target, 1, -1 do
                    if target[index] == clip then
                        table.remove(target, index)
                    end
                end
                table.insert(target, 1, clip)
            end
        end
    end
end

tuneAnimationClipCandidatesForVisual = function(visualInfo)
    if visualInfo == nil or visualInfo.clipCandidates == nil then
        return
    end
    local source = getVisualSourceLower(visualInfo)
    if string.find(source, "sheeplambbaby", 1, true) ~= nil then
        prioritiseClipCandidates(visualInfo.clipCandidates.idle, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.graze, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.walk, {"walk2", "walk1", "walk"})
    elseif string.find(source, "sheeplamb", 1, true) ~= nil then
        prioritiseClipCandidates(visualInfo.clipCandidates.idle, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.graze, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.walk, {"walk1", "walk2", "walk"})
    elseif string.find(source, "goatbaby", 1, true) ~= nil then
        prioritiseClipCandidates(visualInfo.clipCandidates.idle, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.graze, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.walk, {"walk2", "walk1", "walk"})
    elseif string.find(source, "goatkid", 1, true) ~= nil then
        prioritiseClipCandidates(visualInfo.clipCandidates.idle, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.graze, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.walk, {"walk1", "walk2", "walk"})
    elseif string.find(source, "goat", 1, true) ~= nil then
        prioritiseClipCandidates(visualInfo.clipCandidates.idle, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.graze, {"idle1", "idle2", "idle"})
        prioritiseClipCandidates(visualInfo.clipCandidates.walk, {"walk1", "walk2", "walk"})
    end
end

local function playVisualSheepAnimation(sheep, state)
    if sheep ~= nil and state == "graze" and isYoungOrGoatVisual(sheep) then
        state = "idle"
    end

    if sheep == nil or sheep.animationSet == nil then
        return false
    end

    if sheep.animState == state and sheep.animClip ~= nil then
        return true
    end

    local visualInfo = sheep.visualInfo or DerwenFieldGrazing.visualTemplateInfo
    if visualInfo == nil or visualInfo.clipCandidates == nil then
        return false
    end

    local candidates = visualInfo.clipCandidates[state] or visualInfo.clipCandidates.idle
    local clipName, clipIndex = pickAnimationClip(sheep.animationSet, candidates)
    if clipIndex == nil then
        if DerwenFieldGrazing.visualAnimationDebug then
            logInfo("No valid sheep animation clip for state=%s candidates=%d", tostring(state), candidates ~= nil and #candidates or 0)
        end
        return false
    end

    local animationSet = sheep.animationSet
    pcall(disableAnimTrack, animationSet, 0)
    pcall(assignAnimTrackClip, animationSet, 0, clipIndex)
    pcall(setAnimTrackLoopState, animationSet, 0, true)
    pcall(setAnimTrackBlendWeight, animationSet, 0, 1)
    pcall(enableAnimTrack, animationSet, 0)

    local speed = sheep.grazeAnimSpeed or 0.75
    if state == "walk" then
        speed = sheep.walkAnimSpeed or 0.85
    elseif state == "idle" then
        speed = sheep.idleAnimSpeed or 0.7
    end
    pcall(setAnimTrackSpeedScale, animationSet, 0, speed)

    sheep.animState = state
    sheep.animClip = clipName

    if DerwenFieldGrazing.visualAnimationDebug then
        logInfo("Playing sheep animation state=%s clip=%s index=%s speed=%.2f", tostring(state), tostring(clipName), tostring(clipIndex), speed)
    end

    return true
end
local function tryLoadVisualFromAnimalType(animalType, cluster)
    if animalType == nil or animalType.configFilename == nil or XMLFile == nil then
        return nil, nil
    end

    local configXml = XMLFile.load("DerwenFieldGrazingVisualXML", animalType.configFilename)
    if configXml == nil then
        return nil, nil
    end

    local splitPath = string.split(animalType.configFilename, "/")
    local directory = ""
    if splitPath ~= nil and #splitPath > 1 then
        directory = table.concat(splitPath, "/", 1, #splitPath - 1) .. "/"
    end

    local selectedFilename = nil
    local selectedIndex = nil
    local selectedKey = nil
    local selectedScore = -999999
    local clusterAge = cluster ~= nil and cluster.age or nil

    if configXml.iterate ~= nil then
        configXml:iterate("animalHusbandry.animals.animal", function(index, key)
            local filename = configXml:getString(key .. ".assets#filename")
            local posedFilename = configXml:getString(key .. ".assets#filenamePosed")
            local candidateText = string.lower(tostring(filename or "") .. " " .. tostring(posedFilename or "") .. " " .. tostring(configXml:getString(key .. "#name") or ""))
            local score = index or 0

            if filename ~= nil and filename ~= "" then
                score = score + 100
            end

            if string.find(candidateText, "adult") ~= nil or string.find(candidateText, "ewe") ~= nil then
                score = score + 80
            end

            if string.find(candidateText, "ram") ~= nil or string.find(candidateText, "sheep") ~= nil then
                score = score + 25
            end

            if string.find(candidateText, "lamb") ~= nil or string.find(candidateText, "sleep") ~= nil or string.find(candidateText, "baby") ~= nil then
                score = score - 120
            end

            local minAge = configXml:getFloat(key .. "#minAge") or configXml:getFloat(key .. "#ageMin")
            local maxAge = configXml:getFloat(key .. "#maxAge") or configXml:getFloat(key .. "#ageMax")
            if clusterAge ~= nil and minAge ~= nil and maxAge ~= nil and clusterAge >= minAge and clusterAge <= maxAge then
                score = score + 120
            end

            if filename ~= nil and filename ~= "" and score > selectedScore then
                selectedFilename = filename
                selectedIndex = index
                selectedKey = key
                selectedScore = score
            end
        end)
    end

    if selectedKey == nil then
        if configXml:hasProperty("animalHusbandry.animals.animal(1)") then
            selectedKey = "animalHusbandry.animals.animal(1)"
        else
            selectedKey = "animalHusbandry.animals.animal(0)"
        end
        selectedFilename = configXml:getString(selectedKey .. ".assets#filename")
    end

    if selectedFilename == nil or selectedFilename == "" then
        configXml:delete()
        return nil, nil
    end

    local fullFilename = resolveRelativeFilename(selectedFilename, directory)
    local node = nil
    local ok, result = pcall(loadI3DFile, fullFilename, false, false, false)
    local visualInfo = nil

    if ok and result ~= nil and result ~= 0 then
        node = result
        local animationFilename = resolveRelativeFilename(configXml:getString(selectedKey .. ".assets#animation"), directory)
        local locomotionFilename = configXml:getString(selectedKey .. ".locomotion#filename")
        local animationXmlFilename = resolveLocomotionAnimationXml(locomotionFilename, directory)
        visualInfo = {
            source = fullFilename,
            animalConfig = animalType.configFilename,
            visualAnimalIndex = selectedIndex,
            visualKey = selectedKey,
            animationFilename = animationFilename,
            locomotionFilename = locomotionFilename,
            animationXmlFilename = animationXmlFilename,
            skeletonIndex = configXml:getString(selectedKey .. ".assets#skeletonIndex", "0"),
            meshIndex = configXml:getString(selectedKey .. ".assets#meshIndex"),
            shaderIndex = configXml:getString(selectedKey .. ".assets#shaderIndex"),
            textureTile = readVisualTextureTile(configXml, selectedKey, cluster)
        }
        applyVisualTextureTile(node, visualInfo)
        tryAttachAnimalAnimation(node, visualInfo)
        if visualInfo.textureTile ~= nil then
            logInfo("Selected sheep visual animal index %s from config: %s texture=%d/%d tile=%d,%d atlas=%.3f %.3f %.3f %.3f breed=%s",
                tostring(selectedIndex), tostring(fullFilename), (visualInfo.textureTile.textureIndex or 0) + 1, visualInfo.textureTile.textureCount or 1,
                visualInfo.textureTile.tileU or 0, visualInfo.textureTile.tileV or 0, visualInfo.textureTile.x or 1, visualInfo.textureTile.y or 1,
                visualInfo.textureTile.z or 0, visualInfo.textureTile.w or 0, tostring(visualInfo.textureTile.breed or "default"))
        else
            dbg("Selected sheep visual animal index %s from config: %s", tostring(selectedIndex), tostring(fullFilename))
        end
    else
        logWarning("Failed to load selected sheep visual animal index %s from config: %s", tostring(selectedIndex), tostring(fullFilename))
    end

    configXml:delete()

    DerwenFieldGrazing.visualTemplateInfo = visualInfo
    return node, fullFilename
end

local function tryLoadBasegameAnimatedSheepTemplate()
    if XMLFile == nil or loadI3DFile == nil or cloneAnimCharacterSet == nil or getAnimCharacterSet == nil then
        return nil, nil, nil
    end

    local configCandidates = {
        "dataS/character/animals/domesticated/sheep/animals.xml",
        "$dataS/character/animals/domesticated/sheep/animals.xml"
    }

    local configFilename = nil
    local configXml = nil
    for _, filename in ipairs(configCandidates) do
        local ok, xml = pcall(XMLFile.load, "DerwenFieldGrazingBaseSheepXML", filename)
        if ok and xml ~= nil then
            configFilename = filename
            configXml = xml
            break
        end
    end

    if configXml == nil then
        return nil, nil, nil
    end

    local splitPath = string.split(configFilename, "/")
    local directory = ""
    if splitPath ~= nil and #splitPath > 1 then
        directory = table.concat(splitPath, "/", 1, #splitPath - 1) .. "/"
    end

    local selectedKey = nil
    local selectedIndex = nil
    local selectedScore = -999999
    local preferredBasegameVisualIndex = 3

    configXml:iterate("animalHusbandry.animals.animal", function(index, key)
        local filename = configXml:getString(key .. ".assets#filename")
        local posedFilename = configXml:getString(key .. ".assets#filenamePosed")
        local name = configXml:getString(key .. "#name") or ""
        local visualIndex = configXml:getInt(key .. "#visualAnimalIndex", index)
        local text = string.lower(tostring(filename or "") .. " " .. tostring(posedFilename or "") .. " " .. tostring(name))
        local score = 0

        if filename ~= nil and filename ~= "" then score = score + 100 end
        if string.find(text, "ewe") ~= nil then score = score + 150 end
        if string.find(text, "adult") ~= nil then score = score + 100 end
        if string.find(text, "sheep") ~= nil then score = score + 25 end
        if string.find(text, "posed") ~= nil then score = score - 10 end
        if string.find(text, "lamb") ~= nil or string.find(text, "baby") ~= nil or string.find(text, "sleep") ~= nil then score = score - 250 end
        if string.find(text, "ram") ~= nil then score = score - 60 end

        if visualIndex == preferredBasegameVisualIndex then
            score = score + 10000
        end

        if filename ~= nil and filename ~= "" and score > selectedScore then
            selectedKey = key
            selectedIndex = visualIndex
            selectedScore = score
        end
    end)

    if selectedKey == nil then
        configXml:delete()
        return nil, nil, nil
    end

    local modelFilename = resolveRelativeFilename(configXml:getString(selectedKey .. ".assets#filename"), directory)
    local animationFilename = resolveRelativeFilename(configXml:getString(selectedKey .. ".assets#animation"), directory)
    local locomotionFilename = configXml:getString(selectedKey .. ".locomotion#filename")
    local animationXmlFilename = resolveLocomotionAnimationXml(locomotionFilename, directory)
    local skeletonIndex = configXml:getString(selectedKey .. ".assets#skeletonIndex", "0")
    local meshIndex = configXml:getString(selectedKey .. ".assets#meshIndex")
    local shaderIndex = configXml:getString(selectedKey .. ".assets#shaderIndex")
    local textureTile = readVisualTextureTile(configXml, selectedKey, nil)

    if modelFilename == nil or animationFilename == nil then
        configXml:delete()
        return nil, nil, nil
    end

    local okAnim, animationI3D = pcall(loadI3DFile, animationFilename, false, false, false)
    local okModel, modelI3D = pcall(loadI3DFile, modelFilename, false, false, false)

    if not okAnim or animationI3D == nil or animationI3D == 0 or not okModel or modelI3D == nil or modelI3D == 0 then
        if animationI3D ~= nil and animationI3D ~= 0 then delete(animationI3D) end
        if modelI3D ~= nil and modelI3D ~= 0 then delete(modelI3D) end
        configXml:delete()
        return nil, nil, nil
    end

    link(getRootNode(), modelI3D)
    setVisibility(modelI3D, false)

    local sourceSkeleton = getNodeByIndex(animationI3D, skeletonIndex)
    local targetSkeleton = getNodeByIndex(modelI3D, skeletonIndex)
    local cloned = false
    local useSkeleton = false

    if sourceSkeleton ~= nil and sourceSkeleton ~= 0 and targetSkeleton ~= nil and targetSkeleton ~= 0 then
        local sourceSkin = getNumOfChildren(sourceSkeleton) > 0 and getChildAt(sourceSkeleton, 0) or nil
        local targetSkin = getNumOfChildren(targetSkeleton) > 0 and getChildAt(targetSkeleton, 0) or nil

        if sourceSkin ~= nil and targetSkin ~= nil then
            local okClone, result = pcall(cloneAnimCharacterSet, sourceSkin, targetSkin)
            cloned = okClone and result == true
        end

        if not cloned then
            local okClone, result = pcall(cloneAnimCharacterSet, sourceSkeleton, targetSkeleton)
            cloned = okClone and result == true
            useSkeleton = cloned
        end
    end

    delete(animationI3D)

    local visualInfo = {
        source = modelFilename,
        animalConfig = configFilename,
        visualAnimalIndex = selectedIndex,
        visualKey = selectedKey,
        animationFilename = animationFilename,
        locomotionFilename = locomotionFilename,
        animationXmlFilename = animationXmlFilename,
        skeletonIndex = skeletonIndex,
        meshIndex = meshIndex,
        shaderIndex = shaderIndex,
        textureTile = textureTile,
        animationUsesSkeleton = useSkeleton,
        animationReady = cloned,
        animationDisabled = not cloned,
        basegameVisual = true,
        clipCandidates = cloned and collectAnimationClipCandidates(animationXmlFilename) or nil
    }

    applyVisualTextureTile(modelI3D, visualInfo)

    if cloned then
        logInfo("Loaded basegame animated sheep visual template: %s animation=%s visualIndex=%s useSkeleton=%s clips idle=%d graze=%d walk=%d",
            tostring(modelFilename), tostring(animationFilename), tostring(selectedIndex), tostring(useSkeleton), visualInfo.clipCandidates ~= nil
            and #visualInfo.clipCandidates.idle or 0, visualInfo.clipCandidates ~= nil and #visualInfo.clipCandidates.graze or 0,
            visualInfo.clipCandidates ~= nil and #visualInfo.clipCandidates.walk or 0)
    else
        logWarning("Loaded basegame sheep visual template, but could not clone animation set from %s", tostring(animationFilename))
    end

    configXml:delete()
    return modelI3D, modelFilename, visualInfo
end

local function ensureSheepVisualTemplate(cluster)
    if DerwenFieldGrazing.visualTemplateNode ~= nil and DerwenFieldGrazing.visualTemplateNode ~= 0 then
        return DerwenFieldGrazing.visualTemplateNode
    end

    local node, source, visualInfo = tryLoadBasegameAnimatedSheepTemplate()

    if node == nil or node == 0 then
        local basegameCandidates = {
            "dataS/character/animals/domesticated/sheep/ewe/sheepEwe.i3d",
            "$dataS/character/animals/domesticated/sheep/ewe/sheepEwe.i3d"
        }

        for _, filename in ipairs(basegameCandidates) do
            local ok, result = pcall(loadI3DFile, filename, false, false, false)
            if ok and result ~= nil and result ~= 0 then
                node = result
                source = filename
                visualInfo = {
                    source = source,
                    animationReady = false,
                    animationDisabled = true,
                    basegameVisual = true
                }
                break
            end
        end
    end

    if node ~= nil and node ~= 0 then
        if getParent ~= nil and getParent(node) == 0 then
            link(getRootNode(), node)
        end
        setVisibility(node, false)
        DerwenFieldGrazing.visualTemplateNode = node
        DerwenFieldGrazing.visualTemplateSource = source
        DerwenFieldGrazing.visualTemplateInfo = visualInfo
        if visualInfo ~= nil and visualInfo.animationReady then
            logInfo("Golden Hoof sheep animation source ready; visual sheep will use animated clips where available.")
        else
            logInfo("Loaded basegame sheep visual template: %s", tostring(source))
            logInfo("Golden Hoof sheep animation source not available yet; visual movement will still continue.")
        end
        return node
    end

    logWarning("Could not load the basegame sheep visual template.")
    return nil
end


local function getDirectoryFromFilename(filename)
    if filename == nil or filename == "" then
        return ""
    end

    local normalised = tostring(filename):gsub("\\", "/")
    local parts = string.split(normalised, "/")
    if parts ~= nil and #parts > 1 then
        return table.concat(parts, "/", 1, #parts - 1) .. "/"
    end

    return ""
end

local function enrichVisualInfoFromAnimalConfig(visualData, visualInfo)
    if visualData == nil or visualInfo == nil or visualData.animalConfigFilename == nil or visualData.visualAnimalIndex == nil or XMLFile == nil then
        return visualInfo
    end

    local configFilename = visualData.animalConfigFilename
    local configXml = XMLFile.load("DerwenFieldGrazingClusterAnimalConfig", configFilename)
    if configXml == nil then
        return visualInfo
    end

    local directory = getDirectoryFromFilename(configFilename)
    local selectedKey = nil

    if configXml.iterate ~= nil then
        configXml:iterate("animalHusbandry.animals.animal", function(_, key)
            local visualIndex = configXml:getInt(key .. "#index")
            if visualIndex == visualData.visualAnimalIndex then
                selectedKey = key
            end
        end)
    end

    if selectedKey ~= nil then
        local animationFilename = resolveRelativeFilename(configXml:getString(selectedKey .. ".assets#animation"), directory)
        local locomotionFilename = configXml:getString(selectedKey .. ".locomotion#filename")
        local animationXmlFilename = resolveLocomotionAnimationXml(locomotionFilename, directory)

        visualInfo.animalConfig = configFilename
        visualInfo.visualKey = selectedKey
        visualInfo.animationFilename = animationFilename
        visualInfo.locomotionFilename = locomotionFilename
        visualInfo.animationXmlFilename = animationXmlFilename
        visualInfo.skeletonIndex = configXml:getString(selectedKey .. ".assets#skeletonIndex", "0")
        visualInfo.meshIndex = configXml:getString(selectedKey .. ".assets#meshIndex")
        visualInfo.shaderIndex = configXml:getString(selectedKey .. ".assets#shaderIndex")
    end

    configXml:delete()
    return visualInfo
end


local function applyKnownBasegameAnimationFallback(visualData, visualInfo)
    if visualData == nil or visualInfo == nil then
        return visualInfo
    end

    local source = normaliseVisualPath(visualData.filename)
    local lower = string.lower(source)
    local animationFilename = nil
    local locomotionFilename = nil
    local animationXmlFilename = nil

    if string.find(lower, "sheeplambbaby", 1, true) ~= nil then
        animationFilename = "dataS/character/animals/domesticated/sheep/animations/young/sheepLambBabyAnimations.i3d"
        locomotionFilename = "dataS/character/animals/domesticated/sheep/locomotion.xml"
        animationXmlFilename = "dataS/character/animals/domesticated/sheep/animation.xml"
    elseif string.find(lower, "sheeplamb", 1, true) ~= nil then
        animationFilename = "dataS/character/animals/domesticated/sheep/animations/young/sheepLambAnimations.i3d"
        locomotionFilename = "dataS/character/animals/domesticated/sheep/locomotion.xml"
        animationXmlFilename = "dataS/character/animals/domesticated/sheep/animation.xml"
    elseif string.find(lower, "goatbaby", 1, true) ~= nil then
        animationFilename = "dataS/character/animals/domesticated/goat/animations/young/goatBabyAnimations.i3d"
        locomotionFilename = "dataS/character/animals/domesticated/goat/locomotionBaby.xml"
        animationXmlFilename = "dataS/character/animals/domesticated/goat/animation.xml"
    elseif string.find(lower, "goatkid", 1, true) ~= nil then
        animationFilename = "dataS/character/animals/domesticated/goat/animations/young/goatKidAnimations.i3d"
        locomotionFilename = "dataS/character/animals/domesticated/goat/locomotionKid.xml"
        animationXmlFilename = "dataS/character/animals/domesticated/goat/animation.xml"
    elseif string.find(lower, "/goat/goat.i3d", 1, true) ~= nil or string.find(lower, "goat/goat.i3d", 1, true) ~= nil then
        animationFilename = "dataS/character/animals/domesticated/goat/animations/adult/goatAnimations.i3d"
        locomotionFilename = "dataS/character/animals/domesticated/goat/locomotion.xml"
        animationXmlFilename = "dataS/character/animals/domesticated/goat/animation.xml"
    end

    if animationFilename ~= nil and (visualInfo.animationFilename == nil or visualInfo.animationFilename == "") then
        visualInfo.animationFilename = animationFilename
    end
    if locomotionFilename ~= nil and (visualInfo.locomotionFilename == nil or visualInfo.locomotionFilename == "") then
        visualInfo.locomotionFilename = locomotionFilename
    end
    if animationXmlFilename ~= nil and (visualInfo.animationXmlFilename == nil or visualInfo.animationXmlFilename == "") then
        visualInfo.animationXmlFilename = animationXmlFilename
    end

    if visualInfo.skeletonIndex == nil then visualInfo.skeletonIndex = "0" end
    if visualInfo.meshIndex == nil then visualInfo.meshIndex = "1" end
    if visualInfo.shaderIndex == nil then visualInfo.shaderIndex = "1|0" end

    return visualInfo
end

local function getClusterVisualTemplate(visualData)
    if visualData == nil then
        local node = ensureSheepVisualTemplate(nil)
        return node, DerwenFieldGrazing.visualTemplateInfo, true
    end

    local filename = normaliseVisualPath(visualData.filename)
    local filenamePosed = normaliseVisualPath(visualData.filenamePosed)

    if filename ~= "" and string.find(filename, "sheepEwe", 1, true) ~= nil then
        local node = ensureSheepVisualTemplate(nil)
        local info = DerwenFieldGrazing.visualTemplateInfo
        if info ~= nil then
            info = shallowCopy(info)
            info.textureTile = visualData.textureTile
            info.clusterVisualSource = visualData.filename
            info.clusterVisualAnimalIndex = visualData.visualAnimalIndex
        end
        return node, info, true
    end

    local source = filename ~= "" and visualData.filename or visualData.filenamePosed
    source = resolveExistingVisualModelPath(source)
    if source == nil or source == "" then
        local node = ensureSheepVisualTemplate(nil)
        return node, DerwenFieldGrazing.visualTemplateInfo, true
    end

    DerwenFieldGrazing.visualTemplateCache = DerwenFieldGrazing.visualTemplateCache or {}
    local cached = DerwenFieldGrazing.visualTemplateCache[source]
    if cached ~= nil and cached.node ~= nil and cached.node ~= 0 then
        local info = shallowCopy(cached.info or {})
        info.textureTile = visualData.textureTile
        info.clusterVisualSource = visualData.filename
        info.clusterVisualAnimalIndex = visualData.visualAnimalIndex
        return cached.node, info, info.animationReady == true
    end

    local ok, node = pcall(loadI3DFile, source, false, false, false)
    if not ok or node == nil or node == 0 then
        logWarning("Could not load cluster visual model '%s'; falling back to basegame animated ewe visual.", tostring(source))
        local fallback = ensureSheepVisualTemplate(nil)
        return fallback, DerwenFieldGrazing.visualTemplateInfo, true
    end

    if getParent ~= nil and getParent(node) == 0 then
        link(getRootNode(), node)
    end
    -- Hide only the cached template root so child visibility states from the animal model are preserved.
    -- Some live animal i3ds contain helper/static parts that must stay hidden once animation is attached.
    setVisibility(node, false)

    local info = {
        source = source,
        animalConfig = visualData.animalConfigFilename or "animalSystem",
        visualAnimalIndex = visualData.visualAnimalIndex,
        textureTile = visualData.textureTile,
        animationReady = false,
        animationDisabled = true,
        basegameVisual = true,
        staticClusterVisual = true,
        clusterVisualSource = visualData.filename,
        clusterVisualAnimalIndex = visualData.visualAnimalIndex
    }

    enrichVisualInfoFromAnimalConfig(visualData, info)
    applyKnownBasegameAnimationFallback(visualData, info)
    applyVisualTextureTile(node, info)
    if info.animationFilename ~= nil and info.animationFilename ~= "" then
        tryAttachAnimalAnimation(node, info)
    end

    DerwenFieldGrazing.visualTemplateCache[source] = { node = node, info = shallowCopy(info) }

    logInfo("Loaded cluster visual template: %s visualIndex=%s subType=%s age=%s animated=%s", tostring(source), tostring(visualData.visualAnimalIndex),
        tostring(visualData.subTypeName), tostring(visualData.age), tostring(info.animationReady == true))
    return node, shallowCopy(info), info.animationReady == true
end


local function deleteNativeFieldHusbandries(session)
    if session == nil or session.nativeVisualHusbandries == nil then
        return
    end

    for _, record in ipairs(session.nativeVisualHusbandries) do
        if record.husbandry ~= nil then
            -- Empty and update the temporary wrapper before deletion. RLRM tracks
            -- cluster-to-visual ownership and needs this flush before the same live
            -- animal records can create fresh visuals in another field.
            if record.husbandry.setClusters ~= nil then
                pcall(record.husbandry.setClusters, record.husbandry, {})
            end
            if record.husbandry.updateVisuals ~= nil then
                pcall(record.husbandry.updateVisuals, record.husbandry)
            end
            if record.husbandry.update ~= nil then
                pcall(record.husbandry.update, record.husbandry, 0)
            end
            if g_currentMission ~= nil and g_currentMission.husbandrySystem ~= nil and g_currentMission.husbandrySystem.removeClusterHusbandry ~= nil then
                pcall(g_currentMission.husbandrySystem.removeClusterHusbandry, g_currentMission.husbandrySystem, record.husbandry)
            end
            pcall(record.husbandry.delete, record.husbandry)
        end
        if record.navMesh ~= nil and record.navMesh ~= 0 then
            pcall(delete, record.navMesh)
        end
        if record.rootNode ~= nil and record.rootNode ~= 0 and record.rootNode ~= getRootNode() then
            pcall(delete, record.rootNode)
        end
    end

    session.nativeVisualHusbandries = nil
    session.usingNativeVisuals = false
    session.nativeVisualAnimalCount = 0
end

local function getNativeAnimalCollisionMask()
    if CollisionMask ~= nil then
        if g_currentMission ~= nil and g_currentMission.missionDynamicInfo ~= nil and g_currentMission.missionDynamicInfo.isMultiplayer and CollisionMask.ANIMAL_MULTIPLAYER ~= nil then
            return CollisionMask.ANIMAL_MULTIPLAYER
        end
        if CollisionMask.ANIMAL_SINGLEPLAYER ~= nil then
            return CollisionMask.ANIMAL_SINGLEPLAYER
        end
    end
    return 255
end

local function getNativeNavBuildMask()
    local mask = 0
    if CollisionFlag ~= nil then
        if CollisionFlag.TREE ~= nil then
            mask = mask + CollisionFlag.TREE
        end
        if CollisionFlag.ANIMAL_NAV_MESH_BLOCKING ~= nil then
            mask = mask + CollisionFlag.ANIMAL_NAV_MESH_BLOCKING
        end
    end
    if mask == 0 then
        mask = 255
    end
    return mask
end

local function getTerrainYSafe(x, z, fallbackY)
    local ok, y = pcall(getTerrainYAtWorldPosition, x, z, fallbackY or 0)
    if ok and y ~= nil then
        return y
    end
    return fallbackY or 0
end

local function buildNativeFieldContour(session)
    if session ~= nil and GoldenHoofStripGrazing.isRadish(session.fruitName) and session.compartment == nil then return nil end
    if session ~= nil and session.compartment ~= nil then return GoldenHoofStripGrazing.contour(session) end
    if session == nil or session.originX == nil or session.originZ == nil or session.fieldId == nil then
        return nil
    end

    local fieldId = tonumber(session.fieldId)
    local originX = tonumber(session.originX)
    local originZ = tonumber(session.originZ)
    local originY = tonumber(session.originY) or 0
    if fieldId == nil or originX == nil or originZ == nil then
        return nil
    end

    local radius = math.max(35, math.min(170, getSessionSearchRadius(session)))
    local spacing = math.max(6, math.min(12, radius / 7))
    local samples = {}
    local sumX, sumZ, sampleCount = 0, 0, 0

    for gx = -radius, radius, spacing do
        for gz = -radius, radius, spacing do
            local x = originX + gx
            local z = originZ + gz
            if getIsSameField(x, z, fieldId) then
                samples[#samples + 1] = { x = x, z = z }
                sumX = sumX + x
                sumZ = sumZ + z
                sampleCount = sampleCount + 1
            end
        end
    end

    local centreX = originX
    local centreZ = originZ
    if sampleCount > 0 then
        centreX = sumX / sampleCount
        centreZ = sumZ / sampleCount
    end

    if not getIsSameField(centreX, centreZ, fieldId) then
        local fallbackX, fallbackZ = getRandomPointInSession(session)
        if fallbackX ~= nil and fallbackZ ~= nil and getIsSameField(fallbackX, fallbackZ, fieldId) then
            centreX = fallbackX
            centreZ = fallbackZ
        elseif getIsSameField(originX, originZ, fieldId) then
            centreX = originX
            centreZ = originZ
        elseif samples[1] ~= nil then
            centreX = samples[1].x
            centreZ = samples[1].z
        else
            return nil
        end
    end

    local contour = {}
    local segments = 32
    local minEdgeDistance = 4
    local maxProbe = radius

    for i = 1, segments do
        local angle = ((i - 1) / segments) * math.pi * 2
        local dirX = math.sin(angle)
        local dirZ = math.cos(angle)
        local lastValidX = centreX
        local lastValidZ = centreZ
        local foundEdge = false

        local step = 3
        local dist = step
        while dist <= maxProbe do
            local x = centreX + dirX * dist
            local z = centreZ + dirZ * dist
            if getIsSameField(x, z, fieldId) then
                lastValidX = x
                lastValidZ = z
                foundEdge = true
                dist = dist + step
            else
                break
            end
        end

        if foundEdge then
            local edgeDist = MathUtil.vector2Length(lastValidX - centreX, lastValidZ - centreZ)
            local shrink = math.max(minEdgeDistance, edgeDist * 0.90)
            local x = centreX + dirX * shrink
            local z = centreZ + dirZ * shrink

            if not getIsSameField(x, z, fieldId) then
                x = lastValidX
                z = lastValidZ
                for _ = 1, 8 do
                    x = centreX + (x - centreX) * 0.85
                    z = centreZ + (z - centreZ) * 0.85
                    if getIsSameField(x, z, fieldId) then
                        break
                    end
                end
            end

            if getIsSameField(x, z, fieldId) then
                contour[#contour + 1] = x
                contour[#contour + 1] = getTerrainYSafe(x, z, originY)
                contour[#contour + 1] = z
            end
        end
    end

    if #contour < 9 then
        local halfSize = math.min(18, math.max(8, radius * 0.18))
        local points = {
            {-halfSize, -halfSize},
            { halfSize, -halfSize},
            { halfSize,  halfSize},
            {-halfSize,  halfSize}
        }
        contour = {}
        for _, point in ipairs(points) do
            local x = centreX + point[1]
            local z = centreZ + point[2]
            if not getIsSameField(x, z, fieldId) then
                x = centreX + point[1] * 0.35
                z = centreZ + point[2] * 0.35
            end
            contour[#contour + 1] = x
            contour[#contour + 1] = getTerrainYSafe(x, z, originY)
            contour[#contour + 1] = z
        end
    end

    logInfo("Native GIANTS field nav contour built: field=%s samples=%d vertices=%d centre=%.1f,%.1f radius=%.1f", tostring(session.fieldId),
        sampleCount, math.floor(#contour / 3), centreX, centreZ, radius)
    return contour
end

local function getNativeTypeKey(animalType)
    if animalType == nil then
        return nil
    end
    return tostring(animalType.name or animalType.typeName or animalType.title or animalType.configFilename or "ANIMAL")
end

local function getClusterAnimalCount(cluster)
    if cluster == nil then
        return 0
    end

    if type(cluster.getNumAnimals) == "function" then
        local ok, result = pcall(cluster.getNumAnimals, cluster)
        if ok and result ~= nil then
            return tonumber(result) or 1
        end
    end

    if cluster.isIndividual == true then
        return 1
    end

    return tonumber(cluster.numAnimals or cluster.numAnimalsTotal or cluster.numAnimalsLoaded or cluster.count or 1) or 1
end

local function createNativeFieldHusbandries(session)
    if session == nil or session.storedClusters == nil or #session.storedClusters == 0 then
        return false
    end
    if AnimalClusterHusbandry == nil or createAnimalHusbandry == nil or createNavMesh == nil or buildNavMeshFromContour == nil then
        dbg("Native GIANTS animal husbandry visual API unavailable; using manual field visuals.")
        return false
    end

    local terrainNode = g_terrainNode or (g_currentMission ~= nil and g_currentMission.terrainRootNode or nil)
    if terrainNode == nil then
        dbg("Native GIANTS animal husbandry visual API has no terrain node; using manual field visuals.")
        return false
    end

    deleteNativeFieldHusbandries(session)

    local groupsByType = {}
    for _, cluster in ipairs(session.storedClusters) do
        local animalType = getAnimalTypeFromCluster(cluster)
        local key = getNativeTypeKey(animalType)
        if key ~= nil and animalType ~= nil and animalType.configFilename ~= nil then
            local group = groupsByType[key]
            if group == nil then
                group = {
                    key = key,
                    animalType = animalType,
                    animalTypeIndex = getAnimalTypeIndexFromCluster(cluster, animalType),
                    animalTypeName = animalType.name or key,
                    configFilename = animalType.configFilename,
                    clusters = {},
                    animalCount = 0
                }
                groupsByType[key] = group
            end
            if group.animalTypeIndex == nil then
                group.animalTypeIndex = getAnimalTypeIndexFromCluster(cluster, animalType)
            end
            table.insert(group.clusters, cluster)
            group.animalCount = group.animalCount + getClusterAnimalCount(cluster)
        else
            logWarning("Native visual group skipped cluster %s because animal type/config could not be resolved.", tostring(cluster ~= nil and cluster.id or "nil"))
        end
    end

    session.nativeVisualHusbandries = {}
    local contour = buildNativeFieldContour(session)
    if contour == nil or #contour < 9 then
        return false
    end

    local createdGroups = 0
    local totalVisuals = 0

    for _, group in pairs(groupsByType) do
        local rootNode = createTransformGroup ~= nil and createTransformGroup(string.format("GoldenHoofNativeVisualRoot_%s_%s", tostring(session.fieldId), tostring(group.key))) or nil
        if rootNode ~= nil and rootNode ~= 0 then
            link(getRootNode(), rootNode)
        else
            rootNode = getRootNode()
        end

        local navMesh = createNavMesh(string.format("GoldenHoofNativeNavMesh_%s_%s", tostring(session.fieldId), tostring(group.key)))
        if navMesh ~= nil and navMesh ~= 0 then
            link(rootNode, navMesh)
            local attrs = group.animalType.navMeshAgentAttributes or {}
            local agentHeight = attrs.height or 1.6
            local agentRadius = attrs.radius or 0.1
            local agentClimb = attrs.maxClimbMeters or 0.9
            local agentSlope = attrs.maxSlope or 0.7853981633974483
            local okBuild, buildResult = pcall(buildNavMeshFromContour, navMesh, contour, terrainNode, getNativeNavBuildMask(), 0.25, 0.2,
                agentHeight, agentRadius, agentClimb, agentSlope, 25, 25, 50, 1)
            local surfaceArea = 0
            if okBuild and buildResult then
                local okArea, area = pcall(getNavMeshSurfaceArea, navMesh)
                if okArea and area ~= nil then
                    surfaceArea = area
                end
            end

            if okBuild and buildResult and surfaceArea > 0 then
                local logicalAnimalCount = group.animalCount or 1
                local maxVisualAnimals = math.max(1, math.min(DerwenFieldGrazing.NATIVE_VISUAL_ANIMAL_CAP or 25, logicalAnimalCount))
                local visualPlaceableProxy = createNativeVisualPlaceableProxy(group.animalTypeIndex, session.farmId)
                local husbandry = AnimalClusterHusbandry.new(visualPlaceableProxy, group.animalTypeName, maxVisualAnimals)
                local okCreate, husbandryId = pcall(husbandry.create, husbandry, group.configFilename, navMesh, 10, getNativeAnimalCollisionMask())
                if okCreate and husbandryId ~= nil and husbandryId ~= 0 then
                    if g_currentMission ~= nil and g_currentMission.husbandrySystem ~= nil and g_currentMission.husbandrySystem.addClusterHusbandry ~= nil then
                        pcall(g_currentMission.husbandrySystem.addClusterHusbandry, g_currentMission.husbandrySystem, husbandry)
                    end

                    pcall(husbandry.setClusters, husbandry, group.clusters)
                    table.insert(session.nativeVisualHusbandries, {
                        husbandry = husbandry,
                        husbandryId = husbandryId,
                        navMesh = navMesh,
                        rootNode = rootNode,
                        animalTypeName = group.animalTypeName,
                        animalCount = logicalAnimalCount,
                        visualAnimalCount = maxVisualAnimals,
                        containsRLRMAnimals = session.containsRLRMAnimals == true or sessionContainsRLRMAnimals(session),
                        visualValidationMs = 0,
                        visualValidationComplete = false
                    })
                    createdGroups = createdGroups + 1
                    totalVisuals = totalVisuals + maxVisualAnimals
                    if logicalAnimalCount > maxVisualAnimals then
                        logInfo(("Native GIANTS visual husbandry created: field=%s type=%s clusters=%d animals=%d visuals=%d navArea=%.1f. Visual "
                            .. "count capped to avoid GIANTS husbandry limit."), tostring(session.fieldId), tostring(group.animalTypeName),
                            #group.clusters, logicalAnimalCount, maxVisualAnimals, surfaceArea)
                    else
                        logInfo("Native GIANTS visual husbandry created: field=%s type=%s clusters=%d animals=%d visuals=%d navArea=%.1f",
                            tostring(session.fieldId), tostring(group.animalTypeName), #group.clusters, logicalAnimalCount, maxVisualAnimals, surfaceArea)
                    end
                else
                    logWarning("Native GIANTS visual husbandry failed for type=%s; falling back to manual visuals for this session.", tostring(group.animalTypeName))
                    pcall(husbandry.delete, husbandry)
                    pcall(delete, navMesh)
                    if rootNode ~= getRootNode() then pcall(delete, rootNode) end
                end
            else
                logWarning("Native GIANTS visual nav mesh failed for type=%s; ok=%s result=%s area=%.1f", tostring(group.animalTypeName), tostring(okBuild), tostring(buildResult), surfaceArea)
                pcall(delete, navMesh)
                if rootNode ~= getRootNode() then pcall(delete, rootNode) end
            end
        end
    end

    if createdGroups > 0 then
        session.usingNativeVisuals = true
        session.nativeVisualAnimalCount = totalVisuals
        session.visualSheepNodes = {}
        session.visualSheep = {}
        session.visualSheepCount = totalVisuals
        logInfo("Native GIANTS field visuals active: field=%s groups=%d visibleAnimals=%d logicalAnimals=%d. Manual cloned visual movement disabled for this session.",
            tostring(session.fieldId), createdGroups, totalVisuals, session.sheepCount or totalVisuals)
        return true
    end

    deleteNativeFieldHusbandries(session)
    return false
end

local function updateNativeFieldHusbandries(session, dtMs)
    if session == nil or session.nativeVisualHusbandries == nil then
        return
    end

    local requestManualFallback = false

    for _, record in ipairs(session.nativeVisualHusbandries) do
        if record.husbandry ~= nil then
            local okUpdate, updateErr = pcall(record.husbandry.update, record.husbandry, dtMs or 0)
            if not okUpdate then
                logWarning("Native animal visual update failed for field=%s type=%s: %s", tostring(session.fieldId), tostring(record.animalTypeName), tostring(updateErr))
            end

            -- RLRM can retain individual visual-slot ownership on a temporary
            -- husbandry after animals have been returned to a trailer. GIANTS then
            -- creates the next wrapper successfully, but RLRM assigns it zero actual
            -- visuals. Validate the live mapping rather than trusting the requested
            -- visual count logged at wrapper creation.
            if record.containsRLRMAnimals and not record.visualValidationComplete then
                record.visualValidationMs = (record.visualValidationMs or 0) + (dtMs or 0)
                if record.visualValidationMs >= 250 then
                    local actualVisuals = 0
                    if record.husbandry.animalIdToCluster ~= nil then
                        for _, _ in pairs(record.husbandry.animalIdToCluster) do
                            actualVisuals = actualVisuals + 1
                        end
                    end

                    if actualVisuals > 0 then
                        record.visualValidationComplete = true
                        dbg("Validated native RLRM visuals: field=%s type=%s actual=%d expected=%d", tostring(session.fieldId), tostring(record.animalTypeName),
                            actualVisuals, tonumber(record.visualAnimalCount) or 0)
                    elseif (tonumber(record.visualAnimalCount) or 0) > 0 then
                        requestManualFallback = true
                    end
                end
            end
        end
    end

    if requestManualFallback then
        session.nativeVisualFallbackRequested = true
    end
end

local function getNativeVisualAnimalPosition(session, fallbackIndex)
    if session == nil or session.nativeVisualHusbandries == nil then
        return nil, nil
    end

    local candidates = {}
    for _, record in ipairs(session.nativeVisualHusbandries) do
        if record.husbandry ~= nil and record.husbandry.animalIdToCluster ~= nil and record.husbandry.getAnimalPosition ~= nil then
            for _, value in pairs(record.husbandry.animalIdToCluster) do
                if value ~= nil then
                    if value.id ~= nil then
                        table.insert(candidates, { husbandry = record.husbandry, clusterId = value.id })
                    elseif type(value) == "table" then
                        for _, animal in pairs(value) do
                            if animal ~= nil then
                                local clusterId = animal.id
                                if clusterId == nil and animal.farmId ~= nil and animal.uniqueId ~= nil then
                                    clusterId = tostring(animal.farmId) .. " " .. tostring(animal.uniqueId)
                                end
                                if clusterId ~= nil then
                                    table.insert(candidates, { husbandry = record.husbandry, clusterId = clusterId })
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if #candidates == 0 then
        return nil, nil
    end

    local startIndex = math.random(1, #candidates)
    if fallbackIndex ~= nil then
        startIndex = ((math.max(1, math.floor(tonumber(fallbackIndex) or 1)) - 1) % #candidates) + 1
    end

    for offset = 0, #candidates - 1 do
        local candidate = candidates[((startIndex + offset - 1) % #candidates) + 1]
        local ok, x, y, z = pcall(candidate.husbandry.getAnimalPosition, candidate.husbandry, candidate.clusterId)
        if ok and x ~= nil and z ~= nil then
            return x, z
        end
    end

    return nil, nil
end

local function deleteVisualSheep(session)
    if session == nil then
        return
    end

    deleteNativeFieldHusbandries(session)

    if session.visualSheepNodes ~= nil then
        for _, node in ipairs(session.visualSheepNodes) do
            if node ~= nil and node ~= 0 then
                delete(node)
            end
        end
    end

    session.visualSheepNodes = nil
    session.visualSheep = nil
    session.visualSheepCount = 0
end

local function placeVisualNodeInField(session, node)
    if session == nil or node == nil or node == 0 then
        return false
    end

    local x, z = getRandomPointInSession(session)
    if x == nil then
        return false
    end

    local y = getTerrainYAtWorldPosition(x, z, toNumber(session.originY, 0))
    setTranslation(node, x, y, z)
    setRotation(node, 0, math.random() * math.pi * 2, 0)
    setScale(node, DerwenFieldGrazing.SHEEP_VISUAL_SCALE, DerwenFieldGrazing.SHEEP_VISUAL_SCALE, DerwenFieldGrazing.SHEEP_VISUAL_SCALE)
    return true
end

local function assignVisualSheepTarget(session, sheep)
    if session == nil or sheep == nil then
        return false
    end

    if math.random() > DerwenFieldGrazing.SHEEP_VISUAL_WALK_CHANCE then
        sheep.targetX = nil
        sheep.targetZ = nil
        sheep.pauseMs = math.random(DerwenFieldGrazing.SHEEP_VISUAL_MIN_PAUSE_MS, DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS)
        playVisualSheepAnimation(sheep, "graze")
        return true
    end

    local currentX, _, currentZ = nil, nil, nil
    if sheep.node ~= nil and sheep.node ~= 0 then
        currentX, _, currentZ = getWorldTranslation(sheep.node)
    end

    if currentX ~= nil and currentZ ~= nil then
        for _ = 1, DerwenFieldGrazing.SEARCH_ATTEMPTS do
            local angle = math.random() * math.pi * 2
            local radius = randomFloat(DerwenFieldGrazing.SHEEP_VISUAL_MIN_WALK_DISTANCE, DerwenFieldGrazing.SHEEP_VISUAL_MAX_WALK_DISTANCE)
            local x = currentX + math.sin(angle) * radius
            local z = currentZ + math.cos(angle) * radius
            if getIsSameField(x, z, session.fieldId) and GoldenHoofStripGrazing.allowed(session, x, z) then
                sheep.targetX = x
                sheep.targetZ = z
                sheep.pauseMs = 0
                sheep.speed = DerwenFieldGrazing.SHEEP_VISUAL_MOVE_SPEED * randomFloat(0.80, 1.20)
                sheep.walkAnimSpeed = randomFloat(0.78, 1.02)
                return true
            end
        end
    end

    local x, z = getRandomPointInSession(session)
    if x == nil then
        return false
    end

    sheep.targetX = x
    sheep.targetZ = z
    sheep.pauseMs = 0
    sheep.speed = DerwenFieldGrazing.SHEEP_VISUAL_MOVE_SPEED * randomFloat(0.80, 1.20)
    sheep.walkAnimSpeed = randomFloat(0.78, 1.02)
    return true
end
local function canUseNativeVisualHusbandryForSession(session)
    local realisticLivestockLoaded = g_modIsLoaded ~= nil
        and (g_modIsLoaded["FS25_RealisticLivestock"] == true or g_modIsLoaded["FS25_RealisticLivestockRM"] == true)
    if not realisticLivestockLoaded then return true end

    for _, storedCluster in ipairs(session ~= nil and session.storedClusters or {}) do
        if type(storedCluster.createVisual) ~= "function" or type(storedCluster.deleteVisual) ~= "function" then
            return false
        end
    end
    return true
end

local function spawnVisualSheep(session, cluster)
    if session == nil or not isMapReadyForFieldQueries() then
        return false
    end

    deleteVisualSheep(session)

    local useRLRMVisualFallback = session.containsRLRMAnimals == true or sessionContainsRLRMAnimals(session)
    local nativeVisualContractAvailable = canUseNativeVisualHusbandryForSession(session)
    local forceManualVisuals = session.forceManualVisualFallback == true
        or (useRLRMVisualFallback and DerwenFieldGrazing.forceManualRLRMVisuals == true)
        or not nativeVisualContractAvailable
    if not nativeVisualContractAvailable and session.herdingBridgeNativeFallbackLogged ~= true then
        session.herdingBridgeNativeFallbackLogged = true
        logInfo("Stored pasture clusters do not expose RLRM's native visual lifecycle; using model-aware manual visuals to avoid temporary husbandry errors.")
    end

    if not forceManualVisuals and createNativeFieldHusbandries(session) then
        if useRLRMVisualFallback then
            logInfo("RLRM-compatible animal session detected on field %s; using RLRM native visual wrapper so ear tags and animal identity can be preserved where RLRM exposes them.",
                tostring(session.fieldId))
        end
        return true
    elseif useRLRMVisualFallback then
        if forceManualVisuals then
            logInfo("RLRM native visual wrapper reuse is unavailable for this session; using Golden Hoof model-aware fallback visuals while preserving the real RLRM animal data.")
        else
            logInfo(("RLRM-compatible animal session detected on field %s; RLRM native visual wrapper was not available, using Golden Hoof "
                .. "fallback field visuals while preserving the real RLRM animal data."), tostring(session.fieldId))
        end
    end

    local visualCount = math.max(1, math.floor(tonumber(session.sheepCount) or 1))
    local groups = math.max(1, math.min(DerwenFieldGrazing.MAX_VISUAL_SHEEP, visualCount))
    session.visualSheepNodes = {}
    session.visualSheep = {}
    logClusterVisualDiagnostics(session)

    for i = 1, groups do
        local clusterVisualData = getVisualDataForVisualIndex(session, i)
        local template, visualInfoForNode, canAnimate = getClusterVisualTemplate(clusterVisualData)
        if template ~= nil and template ~= 0 then
            local node = clone(template, false, false, false)
            if node ~= nil and node ~= 0 then
                link(getRootNode(), node)
                -- Show the cloned template root only. Do not force all child nodes visible, otherwise
                -- hidden helper/static meshes in animated lamb/goat models can appear as duplicates.
                setVisibility(node, true)
                applyVisualTextureTile(node, visualInfoForNode)

                if placeVisualNodeInField(session, node) then
                    local sheep = {
                        node = node,
                        targetX = nil,
                        targetZ = nil,
                        pauseMs = math.random(DerwenFieldGrazing.SHEEP_VISUAL_MIN_PAUSE_MS, DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS),
                        speed = DerwenFieldGrazing.SHEEP_VISUAL_MOVE_SPEED * randomFloat(0.80, 1.20),
                        walkAnimSpeed = randomFloat(0.78, 1.02),
                        grazeAnimSpeed = randomFloat(0.58, 0.82),
                        idleAnimSpeed = randomFloat(0.55, 0.75),
                        animationSet = nil,
                        animState = nil,
                        animClip = nil,
                        visualData = clusterVisualData,
                        visualInfo = visualInfoForNode,
                        canMoveVisual = false
                    }

                    if DerwenFieldGrazing.ENABLE_ANIMATED_VISUAL_SHEEP and canAnimate == true and visualInfoForNode ~= nil and visualInfoForNode.animationReady then
                        sheep.animationSet = getAnimationSetForVisual(node, visualInfoForNode)
                        if isYoungOrGoatVisual(sheep) then
                            sheep.pauseMs = math.random(2500, 6000)
                            sheep.walkAnimSpeed = randomFloat(0.90, 1.15)
                            sheep.idleAnimSpeed = randomFloat(0.75, 0.95)
                        end
                        sheep.canMoveVisual = playVisualSheepAnimation(sheep, "graze") == true
                        if not sheep.canMoveVisual then
                            sheep.targetX = nil
                            sheep.targetZ = nil
                            sheep.pauseMs = math.random(DerwenFieldGrazing.SHEEP_VISUAL_MIN_PAUSE_MS, DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS)
                        end
                    end

                    table.insert(session.visualSheepNodes, node)
                    table.insert(session.visualSheep, sheep)
                else
                    delete(node)
                end
            end
        end
    end

    session.visualSheepCount = #session.visualSheepNodes
    if session.visualSheepCount > 0 then
        logInfo("Spawned %d persistent visible sheep proxy node(s) for field %s from %d real/logical sheep.", session.visualSheepCount or 0, tostring(session.fieldId), session.sheepCount or 0)
        return true
    end

    return false
end

local function updateVisualSheepMovement(session, dtMs)
    if session == nil or session.visualSheep == nil then
        return
    end

    local dtSeconds = (dtMs or 0) / 1000
    if dtSeconds <= 0 then
        return
    end

    for _, sheep in ipairs(session.visualSheep) do
        local node = sheep.node
        if node ~= nil and node ~= 0 then
            if sheep.canMoveVisual == false then
                sheep.targetX = nil
                sheep.targetZ = nil
                sheep.pauseMs = math.max(1000, sheep.pauseMs or DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS)
            elseif sheep.pauseMs ~= nil and sheep.pauseMs > 0 then
                sheep.pauseMs = math.max(0, sheep.pauseMs - (dtMs or 0))
                if sheep.pauseMs <= 0 then
                    assignVisualSheepTarget(session, sheep)
                else
                    playVisualSheepAnimation(sheep, "graze")
                end
            end

            if sheep.targetX ~= nil and sheep.targetZ ~= nil then
                local x, y, z = getWorldTranslation(node)
                local dx = sheep.targetX - x
                local dz = sheep.targetZ - z
                local dist = math.sqrt(dx * dx + dz * dz)

                if dist <= DerwenFieldGrazing.SHEEP_VISUAL_TARGET_REACHED_DISTANCE then
                    sheep.targetX = nil
                    sheep.targetZ = nil
                    sheep.pauseMs = math.random(DerwenFieldGrazing.SHEEP_VISUAL_MIN_PAUSE_MS, DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS)
                    playVisualSheepAnimation(sheep, "graze")
                elseif dist > 0.001 then
                    local step = math.min(dist, (sheep.speed or DerwenFieldGrazing.SHEEP_VISUAL_MOVE_SPEED) * dtSeconds)
                    local nx = x + (dx / dist) * step
                    local nz = z + (dz / dist) * step

                    if getIsSameField(nx, nz, session.fieldId) and GoldenHoofStripGrazing.movementAllowed(session, x, z, nx, nz) then
                        local ny = getTerrainYAtWorldPosition(nx, nz, y)
                        local yaw = getYawFromDirection(dx, dz)
                        setTranslation(node, nx, ny, nz)
                        setRotation(node, 0, yaw, 0)
                        playVisualSheepAnimation(sheep, "walk")
                    else
                        sheep.targetX = nil
                        sheep.targetZ = nil
                        sheep.pauseMs = math.random(DerwenFieldGrazing.SHEEP_VISUAL_MIN_PAUSE_MS, DerwenFieldGrazing.SHEEP_VISUAL_MAX_PAUSE_MS)
                        playVisualSheepAnimation(sheep, "graze")
                    end
                end
            end
        end
    end
end

local function refreshVisualSheepTargets(session)
    if session == nil or session.visualSheep == nil then
        return
    end

    for _, sheep in ipairs(session.visualSheep) do
        if sheep.targetX == nil and (sheep.pauseMs == nil or sheep.pauseMs <= 0) then
            assignVisualSheepTarget(session, sheep)
        end
    end
end

function getVisualSheepPositionForDamage(session, fallbackIndex)
    local nativeX, nativeZ = getNativeVisualAnimalPosition(session, fallbackIndex)
    if nativeX ~= nil and nativeZ ~= nil and (session.compartment == nil or GoldenHoofStripGrazing.patchAllowed(session, nativeX, nativeZ, 1.4)) then
        return nativeX, nativeZ
    end

    if session ~= nil and session.visualSheep ~= nil and #session.visualSheep > 0 then
        local idx = math.random(1, #session.visualSheep)
        local sheep = session.visualSheep[idx]
        if sheep ~= nil and sheep.node ~= nil and sheep.node ~= 0 then
            local x, _, z = getWorldTranslation(sheep.node)
            if session.compartment == nil or GoldenHoofStripGrazing.patchAllowed(session, x, z, 1.4) then return x, z end
        end
    end

    return getRandomPointInSession(session)
end

local function isOwnedByFarm(x, z, farmId)
    local authorised, ownerFarmId = hasFarmAgriculturalAuthority(x, z, farmId)
    return authorised, ownerFarmId, farmId
end

local function isOwnedByCurrentFarm(x, z)
    return isOwnedByFarm(x, z, getCurrentFarmId())
end

local function formatPct(value)
    return string.format("%.1f%%", math.max(0, math.min(100, value or 0)))
end

local function getSafeMissionTime()
    if g_currentMission ~= nil and g_currentMission.time ~= nil then
        return g_currentMission.time
    end

    if g_time ~= nil then
        return g_time
    end

    return 0
end

-- Use the environment clock rather than mission runtime for grazing intake.
-- g_currentMission.time advances in real elapsed milliseconds and therefore
-- ignores the selected game-time scale. The environment clock advances with
-- the actual in-game day/time, including accelerated time and sleeping.
local function getGoldenHoofGameTime()
    local environment = g_currentMission ~= nil and g_currentMission.environment or nil
    if environment == nil then
        return nil
    end

    local day = tonumber(environment.currentMonotonicDay)
    if day == nil then
        day = tonumber(environment.currentDay)
    end
    local dayTime = tonumber(environment.dayTime)

    if day == nil or dayTime == nil then
        return nil
    end

    return day * DerwenFieldGrazing.MS_PER_GAME_DAY + math.max(0, dayTime)
end

local function getGoldenHoofDayIndex(missionTime)
    local environment = g_currentMission ~= nil and g_currentMission.environment or nil
    if environment ~= nil then
        local day = tonumber(environment.currentMonotonicDay)
        if day == nil then
            day = tonumber(environment.currentDay)
        end
        if day ~= nil then
            return math.floor(math.max(0, day))
        end
    end

    missionTime = tonumber(missionTime) or getSafeMissionTime()
    return math.floor(math.max(0, missionTime) / DerwenFieldGrazing.MS_PER_GAME_DAY)
end

local function getGrazingElapsedHours(session, intervalMs)
    local gameTime = getGoldenHoofGameTime()
    if gameTime ~= nil then
        local elapsedMs = 0
        if session ~= nil then
            local last = tonumber(session.lastGrazingGameTime)
            if last ~= nil and gameTime >= last then
                elapsedMs = math.max(0, gameTime - last)
            end
            session.lastGrazingGameTime = gameTime
        end

        -- A paused game has no elapsed environment time and must not consume feed.
        return elapsedMs / 3600000
    end

    -- Fallback for unusual maps/environments that do not expose a usable clock.
    local now = getSafeMissionTime()
    local elapsedMs = tonumber(intervalMs) or DerwenFieldGrazing.GRAZE_INTERVAL_MS

    if session ~= nil and now ~= nil and now > 0 then
        local last = tonumber(session.lastGrazingMissionTime)
        if last ~= nil and last > 0 and now >= last then
            elapsedMs = math.max(0, now - last)
        end
        session.lastGrazingMissionTime = now
    end

    if elapsedMs < 0 then
        elapsedMs = 0
    end

    return elapsedMs / 3600000
end


local function updateGrazingAnimalHealth(session, foodFactor, elapsedHours)
    if g_server == nil or session == nil or session.storedClusters == nil or #session.storedClusters == 0 then
        return 0, 0
    end

    elapsedHours = math.max(0, tonumber(elapsedHours) or 0)
    if elapsedHours <= 0 then
        return 0, 0
    end

    foodFactor = math.max(0, math.min(1, tonumber(foodFactor) or 0))

    local pendingHours = math.max(0, tonumber(session.healthPendingHours) or 0) + elapsedHours
    local pendingFactorHours = math.max(0, tonumber(session.healthPendingFactorHours) or 0) + foodFactor * elapsedHours
    local updateCount = math.floor(pendingHours + 0.000001)

    if updateCount <= 0 then
        session.healthPendingHours = pendingHours
        session.healthPendingFactorHours = pendingFactorHours
        session.lastNutritionFoodFactor = foodFactor
        return 0, 0
    end

    local averageFoodFactor = math.max(0, math.min(1, pendingFactorHours / math.max(0.000001, pendingHours)))
    local maximumCatchupUpdates = 168
    if updateCount > maximumCatchupUpdates then
        if session.healthCatchupWarningShown ~= true then
            session.healthCatchupWarningShown = true
            logWarning("Field %s has more than %d pending animal-health hours. Golden Hoof will process them over several updates.", tostring(session.fieldId), maximumCatchupUpdates)
        end
        updateCount = maximumCatchupUpdates
    else
        session.healthCatchupWarningShown = false
    end

    local successfulUpdates = 0
    local failedUpdates = 0
    local missingMethod = false

    for _ = 1, updateCount do
        for _, cluster in ipairs(session.storedClusters) do
            if cluster ~= nil and type(cluster.updateHealth) == "function" then
                local ok, err = pcall(cluster.updateHealth, cluster, averageFoodFactor)
                if ok then
                    successfulUpdates = successfulUpdates + 1
                else
                    failedUpdates = failedUpdates + 1
                    if session.healthUpdateWarningShown ~= true then
                        session.healthUpdateWarningShown = true
                        logWarning("Could not update grazing animal health on field %s: %s", tostring(session.fieldId), tostring(err))
                    end
                end
            else
                missingMethod = true
            end
        end
    end

    if missingMethod and session.healthMethodMissingWarningShown ~= true then
        session.healthMethodMissingWarningShown = true
        logWarning("One or more stored animal clusters on field %s do not expose updateHealth(foodFactor); their health cannot be changed while grazing.", tostring(session.fieldId))
    end

    session.healthPendingHours = math.max(0, pendingHours - updateCount)
    session.healthPendingFactorHours = math.max(0, pendingFactorHours - averageFoodFactor * updateCount)
    session.lastNutritionFoodFactor = averageFoodFactor
    session.healthUpdateCount = (tonumber(session.healthUpdateCount) or 0) + updateCount

    dbg("Animal nutrition field=%s hours=%d foodFactor=%.3f clusterUpdates=%d failed=%d pending=%.3fh", tostring(session.fieldId), updateCount,
        averageFoodFactor, successfulUpdates, failedUpdates, session.healthPendingHours or 0)
    return successfulUpdates, failedUpdates
end

local function seedRandomSafe()
    local seed = getSafeMissionTime()

    if seed == nil or seed == 0 then
        seed = 12345
    end

    math.randomseed(math.floor(seed))
end


local getAnimalCountFromClusters
local getClusterDebugText

local function xmlSetValueSafe(xmlFile, key, value)
    if xmlFile == nil or key == nil then
        return false
    end

    if type(xmlFile) == "table" and xmlFile.setValue ~= nil then
        local ok = pcall(xmlFile.setValue, xmlFile, key, value)
        if ok then return true end
    end

    if type(xmlFile) == "table" then
        local ok = false
        if type(value) == "number" then
            if math.floor(value) == value and xmlFile.setInt ~= nil then
                ok = pcall(xmlFile.setInt, xmlFile, key, value)
            elseif xmlFile.setFloat ~= nil then
                ok = pcall(xmlFile.setFloat, xmlFile, key, value)
            elseif xmlFile.setString ~= nil then
                ok = pcall(xmlFile.setString, xmlFile, key, tostring(value))
            end
        elseif type(value) == "boolean" then
            if xmlFile.setBool ~= nil then
                ok = pcall(xmlFile.setBool, xmlFile, key, value)
            elseif xmlFile.setString ~= nil then
                ok = pcall(xmlFile.setString, xmlFile, key, tostring(value))
            end
        else
            if xmlFile.setString ~= nil then
                ok = pcall(xmlFile.setString, xmlFile, key, tostring(value))
            end
        end

        if ok then return true end
    end

    if type(xmlFile) == "number" then
        if type(value) == "number" then
            if math.floor(value) == value and setXMLInt ~= nil then
                pcall(setXMLInt, xmlFile, key, value)
                return true
            elseif setXMLFloat ~= nil then
                pcall(setXMLFloat, xmlFile, key, value)
                return true
            end
        elseif type(value) == "boolean" and setXMLBool ~= nil then
            pcall(setXMLBool, xmlFile, key, value)
            return true
        elseif setXMLString ~= nil then
            pcall(setXMLString, xmlFile, key, tostring(value))
            return true
        end
    end

    return false
end

local function xmlGetValueSafe(xmlFile, key, fallback)
    if xmlFile == nil or key == nil then
        return fallback
    end

    if type(xmlFile) == "table" and xmlFile.getValue ~= nil then
        local ok, value = pcall(xmlFile.getValue, xmlFile, key, fallback)
        if ok and value ~= nil then
            return value
        end
    end

    if type(xmlFile) == "table" then
        local fn = nil
        if type(fallback) == "number" then
            fn = math.floor(fallback) == fallback and xmlFile.getInt or xmlFile.getFloat
        elseif type(fallback) == "boolean" then
            fn = xmlFile.getBool
        else
            fn = xmlFile.getString
        end

        if fn ~= nil then
            local ok, value = pcall(fn, xmlFile, key, fallback)
            if ok and value ~= nil then
                return value
            end
        end
    end

    if type(xmlFile) == "number" then
        local fn = nil
        if type(fallback) == "number" then
            fn = math.floor(fallback) == fallback and getXMLInt or getXMLFloat
        elseif type(fallback) == "boolean" then
            fn = getXMLBool
        else
            fn = getXMLString
        end

        if fn ~= nil then
            local ok, value = pcall(fn, xmlFile, key)
            if ok and value ~= nil then
                return value
            end
        end
    end

    return fallback
end


local function isRLRMIndividualAnimal(cluster)
    if cluster == nil then
        return false
    end
    return cluster.isIndividual == true or cluster.uniqueId ~= nil or cluster.genetics ~= nil or type(cluster.getIdentifiers) == "function"
end

sessionContainsRLRMAnimals = function(session)
    if session == nil or session.storedClusters == nil then
        return false
    end
    for _, cluster in ipairs(session.storedClusters) do
        if isRLRMIndividualAnimal(cluster) then
            return true
        end
    end
    return false
end

function DerwenFieldGrazing:returnSessionToSourceTrailer(session, reason)
    if g_server == nil then
        return false, 0, "Server only"
    end
    if session == nil then
        return false, 0, "No session"
    end

    if session.storedClusters == nil or #session.storedClusters == 0 then
        return false, 0, "No stored clusters"
    end

    local trailer = session.sourceTrailer
    if trailer == nil or trailer.addCluster == nil then
        logWarning("Save-safety could not return field %s sheep: source trailer is missing or cannot accept clusters. Do not reload this save until sheep have been recovered.",
            tostring(session.fieldId))
        return false, 0, "Source trailer missing"
    end

    local animalCount = getAnimalCountFromClusters(session.storedClusters)
    ghEndPastureWelfareSession(session)
    deleteVisualSheep(session)
    for i, cluster in ipairs(session.storedClusters) do
        logInfo("Save-safety returning cluster %d from field %s to source trailer '%s': %s", i, tostring(session.fieldId),
            tostring(session.sourceTrailerName or trailer.getName ~= nil and trailer:getName() or trailer.xmlFilename), getClusterDebugText(cluster))
        trailer:addCluster(cluster)
    end

    if trailer.spec_livestockTrailer ~= nil and trailer.spec_livestockTrailer.clusterSystem ~= nil then
        pcall(trailer.spec_livestockTrailer.clusterSystem.updateNow, trailer.spec_livestockTrailer.clusterSystem)
    end

    self.sessions[session.fieldId] = nil
    self:broadcastSessionStop(session.fieldId, trailer)
    logInfo("Save-safety returned %d sheep from field %s to trailer before %s; field grazing session cleared.", animalCount, tostring(session.fieldId), tostring(reason or "save"))
    return true, animalCount, nil
end

function DerwenFieldGrazing:runSaveSafety(reason)
    local returnedAnimals = 0
    local returnedSessions = 0
    local failedSessions = 0
    local ids = {}

    for fieldId, _ in pairs(self.sessions) do
        table.insert(ids, fieldId)
    end

    for _, fieldId in ipairs(ids) do
        local session = self.sessions[fieldId]
        if session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 then
            local ok, animals = self:returnSessionToSourceTrailer(session, reason)
            if ok then
                returnedSessions = returnedSessions + 1
                returnedAnimals = returnedAnimals + (animals or 0)
            else
                failedSessions = failedSessions + 1
            end
        end
    end

    return returnedSessions, returnedAnimals, failedSessions
end

function DerwenFieldGrazing:runRLRMSaveSafety(reason)
    local returnedAnimals = 0
    local returnedSessions = 0
    local failedSessions = 0
    local ids = {}

    for fieldId, session in pairs(self.sessions) do
        if sessionContainsRLRMAnimals(session) then
            table.insert(ids, fieldId)
        end
    end

    for _, fieldId in ipairs(ids) do
        local session = self.sessions[fieldId]
        if session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 then
            local ok, animals = self:returnSessionToSourceTrailer(session, reason or "RLRM save safety")
            if ok then
                returnedSessions = returnedSessions + 1
                returnedAnimals = returnedAnimals + (animals or 0)
            else
                failedSessions = failedSessions + 1
            end
        end
    end

    return returnedSessions, returnedAnimals, failedSessions
end


local function getClusterSubTypeName(cluster)
    if cluster == nil or cluster.subTypeIndex == nil or g_currentMission == nil or g_currentMission.animalSystem == nil then
        return nil
    end

    local ok, subType = pcall(g_currentMission.animalSystem.getSubTypeByIndex, g_currentMission.animalSystem, cluster.subTypeIndex)
    if ok and subType ~= nil then
        return subType.name
    end

    return nil
end

local function saveClusterToXML(xmlFile, key, cluster)
    if xmlFile == nil or key == nil or cluster == nil then
        return false
    end

    local className = "AnimalCluster"
    if ClassUtil ~= nil and ClassUtil.getClassNameByObject ~= nil then
        local ok, name = pcall(ClassUtil.getClassNameByObject, cluster)
        if ok and name ~= nil and name ~= "" then
            className = name
        end
    end

    xmlSetValueSafe(xmlFile, key .. "#className", className)

    local subTypeName = getClusterSubTypeName(cluster)
    if subTypeName ~= nil then
        xmlSetValueSafe(xmlFile, key .. "#subType", subTypeName)
    end

    -- FS25's older createXMLFile/loadXMLFile API returns a numeric XML handle.
    -- AnimalCluster:saveToXMLFile expects the newer XMLFile object API and will crash
    -- on a numeric handle by trying to call xmlFile:setInt(). For Golden Hoof's
    -- first persistence pass, store the essential cluster attributes manually.
    if type(xmlFile) ~= "number" and cluster.saveToXMLFile ~= nil then
        local ok, err = pcall(cluster.saveToXMLFile, cluster, xmlFile, key)
        if ok then
            return true
        end
        logWarning("Could not save animal cluster via saveToXMLFile at %s: %s", tostring(key), tostring(err))
    end

    xmlSetValueSafe(xmlFile, key .. "#numAnimals", cluster.numAnimals or 1)
    xmlSetValueSafe(xmlFile, key .. "#subTypeIndex", cluster.subTypeIndex or 0)
    xmlSetValueSafe(xmlFile, key .. "#age", cluster.age or 0)
    xmlSetValueSafe(xmlFile, key .. "#health", cluster.health or 0)
    xmlSetValueSafe(xmlFile, key .. "#fitness", cluster.fitness or 0)
    if cluster.id ~= nil then xmlSetValueSafe(xmlFile, key .. "#id", cluster.id) end
    if cluster.gender ~= nil then xmlSetValueSafe(xmlFile, key .. "#gender", cluster.gender) end
    if cluster.breed ~= nil then xmlSetValueSafe(xmlFile, key .. "#breed", cluster.breed) end
    return true
end

local function loadClusterFromXML(xmlFile, key)
    if xmlFile == nil or key == nil then
        return nil
    end

    local className = xmlGetValueSafe(xmlFile, key .. "#className", "AnimalCluster")
    local classObject = nil

    if ClassUtil ~= nil and ClassUtil.getClassObject ~= nil then
        local ok, result = pcall(ClassUtil.getClassObject, className)
        if ok then
            classObject = result
        end
    end

    if classObject == nil and AnimalCluster ~= nil then
        classObject = AnimalCluster
    end

    if classObject == nil then
        logWarning("Could not restore animal cluster at %s: class '%s' is not available", tostring(key), tostring(className))
        return nil
    end

    local cluster = nil

    -- Only use the built-in cluster XML methods with the newer XMLFile object API.
    -- With numeric handles from loadXMLFile they try to call xmlFile:getInt()/setInt().
    if type(xmlFile) ~= "number" and classObject.loadFromXMLFile ~= nil then
        local ok, result = pcall(classObject.loadFromXMLFile, xmlFile, key)
        if ok and type(result) == "table" then
            cluster = result
        end
    end

    if cluster == nil and classObject.new ~= nil then
        local okNew, result = pcall(classObject.new)
        if okNew and type(result) == "table" then
            cluster = result
            if type(xmlFile) ~= "number" and cluster.loadFromXMLFile ~= nil then
                local okLoad, err = pcall(cluster.loadFromXMLFile, cluster, xmlFile, key)
                if not okLoad then
                    logWarning("Could not restore animal cluster via instance loadFromXMLFile at %s: %s", tostring(key), tostring(err))
                end
            end
        end
    end

    if cluster == nil then
        logWarning("Could not instantiate animal cluster at %s using class '%s'", tostring(key), tostring(className))
        return nil
    end

    local subTypeName = xmlGetValueSafe(xmlFile, key .. "#subType", "")
    local subTypeIndex = xmlGetValueSafe(xmlFile, key .. "#subTypeIndex", 0)
    if (subTypeIndex == nil or subTypeIndex == 0) and subTypeName ~= nil and subTypeName ~= "" and g_currentMission ~= nil and g_currentMission.animalSystem ~= nil
        and g_currentMission.animalSystem.getSubTypeIndexByName ~= nil then
        local ok, result = pcall(g_currentMission.animalSystem.getSubTypeIndexByName, g_currentMission.animalSystem, subTypeName)
        if ok and result ~= nil then
            subTypeIndex = result
        end
    end

    -- Always reapply the manually persisted values. This keeps the numeric XML path
    -- independent of AnimalCluster:loadFromXMLFile and gives us enough data to add
    -- the animals back to a compatible livestock trailer.
    cluster.numAnimals = toNumber(xmlGetValueSafe(xmlFile, key .. "#numAnimals", cluster.numAnimals or 1), cluster.numAnimals or 1)
    cluster.subTypeIndex = toNumber(subTypeIndex, cluster.subTypeIndex)
    cluster.age = toNumber(xmlGetValueSafe(xmlFile, key .. "#age", cluster.age or 0), cluster.age or 0)
    cluster.health = toNumber(xmlGetValueSafe(xmlFile, key .. "#health", cluster.health or 0), cluster.health or 0)
    cluster.fitness = toNumber(xmlGetValueSafe(xmlFile, key .. "#fitness", cluster.fitness or 0), cluster.fitness or 0)
    local id = xmlGetValueSafe(xmlFile, key .. "#id", nil)
    if id ~= nil then cluster.id = id end
    local gender = xmlGetValueSafe(xmlFile, key .. "#gender", "")
    if gender ~= nil and gender ~= "" then cluster.gender = gender end
    local breed = xmlGetValueSafe(xmlFile, key .. "#breed", "")
    if breed ~= nil and breed ~= "" then cluster.breed = breed end

    return cluster
end

function DerwenFieldGrazing:saveToXMLFile(xmlFile, key, usedModNames)
    key = key or "goldenHoof"

    local sessionCount = 0
    for _, _ in pairs(self.sessions) do
        sessionCount = sessionCount + 1
    end

    GoldenHoofStripGrazing.save(xmlFile, key, xmlSetValueSafe)
    xmlSetValueSafe(xmlFile, key .. "#version", self.VERSION)
    xmlSetValueSafe(xmlFile, key .. "#sessionCount", sessionCount)
    xmlSetValueSafe(xmlFile, key .. "#benefitMultiplier", getBenefitMultiplier())

    local i = 0
    for _, session in pairs(self.sessions) do
        local sKey = string.format("%s.session(%d)", key, i)
        xmlSetValueSafe(xmlFile, sKey .. "#compartment", DerwenGrazingBoundary.encode(session.compartment))
        xmlSetValueSafe(xmlFile, sKey .. "#fenceLine", DerwenGrazingBoundary.encode(session.fenceLine))
        xmlSetValueSafe(xmlFile, sKey .. "#radishCursor", session.radishCursor or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#radishCredit", tostring(session.radishCredit or 0))
        xmlSetValueSafe(xmlFile, sKey .. "#stripFeedPerHa", tostring(session.feedLitresPerHa or 0))
        xmlSetValueSafe(xmlFile, sKey .. "#fieldId", session.fieldId or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#farmId", session.farmId or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#sheepCount", session.sheepCount or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#areaHa", session.areaHa or 1)
        xmlSetValueSafe(xmlFile, sKey .. "#originX", session.originX or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#originY", session.originY or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#originZ", session.originZ or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#searchRadius", session.searchRadius or 25)
        xmlSetValueSafe(xmlFile, sKey .. "#fruitTypeIndex", session.fruitTypeIndex or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#fruitName", tostring(session.fruitName or "UNKNOWN"))
        xmlSetValueSafe(xmlFile, sKey .. "#baseTotalFeedLitres", session.baseTotalFeedLitres or session.totalFeedLitres or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#totalFeedLitres", session.totalFeedLitres or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#remainingFeedLitres", session.remainingFeedLitres or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#spwCapacityApplied", session.spwCapacityApplied == true and 1 or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#spwCapacityFactor", session.spwCapacityFactor or 1)
        xmlSetValueSafe(xmlFile, sKey .. "#spwProfileId", tostring(session.spwProfileId or ""))
        xmlSetValueSafe(xmlFile, sKey .. "#spwCondition", session.spwCondition or -1)
        xmlSetValueSafe(xmlFile, sKey .. "#spwWetness", session.spwWetness or -1)
        xmlSetValueSafe(xmlFile, sKey .. "#spwPoaching", session.spwPoaching or -1)
        xmlSetValueSafe(xmlFile, sKey .. "#spwWelfare", session.spwWelfare or -1)
        xmlSetValueSafe(xmlFile, sKey .. "#feedPercent", session.feedPercent or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#dailyIntakeUsedLitres", session.dailyIntakeUsedLitres or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#dailyIntakeDayIndex", session.dailyIntakeDayIndex or getGoldenHoofDayIndex())
        xmlSetValueSafe(xmlFile, sKey .. "#totalConsumedLitres", session.totalConsumedLitres or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#healthPendingHours", session.healthPendingHours or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#healthPendingFactorHours", session.healthPendingFactorHours or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#healthUpdateCount", session.healthUpdateCount or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#damagePatches", session.damagePatches or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#grazingBenefitProgress", session.grazingBenefitProgress or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#fertilityApplied", session.fertilityApplied == true and 1 or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#fertilityAttempted", session.fertilityAttempted == true and 1 or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#fertilityPatches", session.fertilityPatches or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#nextFertilityBenefitProgress", session.nextFertilityBenefitProgress or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#weedPatches", session.weedPatches or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#growthState", session.growthState or -1)
        xmlSetValueSafe(xmlFile, sKey .. "#createdAt", session.createdAt or 0)
        xmlSetValueSafe(xmlFile, sKey .. "#sourceTrailerName", tostring(session.sourceTrailerName or ""))

        local clusterCount = session.storedClusters ~= nil and #session.storedClusters or 0
        xmlSetValueSafe(xmlFile, sKey .. "#clusterCount", clusterCount)

        for cIndex, cluster in ipairs(session.storedClusters or {}) do
            local cKey = string.format("%s.cluster(%d)", sKey, cIndex - 1)
            saveClusterToXML(xmlFile, cKey, cluster)
        end

        i = i + 1
    end

    if sessionCount > 0 then
        dbg("Golden Hoof v%s persisted %d active field grazing session(s).", self.VERSION, sessionCount)
    end

    if usedModNames ~= nil and self._savingPersistent ~= true then
        saveGoldenHoofSettings()
        self:savePersistentSessions("game save")
    end
end

local function isGoldenHoofVersionOlderThan(version, major, minor, patch)
    if version == nil or version == "none" then
        return false
    end

    local a, b, c = tostring(version):match("^(%d+)%.(%d+)%.(%d+)")
    a = tonumber(a) or 0
    b = tonumber(b) or 0
    c = tonumber(c) or 0

    if a ~= major then
        return a < major
    end
    if b ~= minor then
        return b < minor
    end
    return c < patch
end

function DerwenFieldGrazing:loadFromXMLFile(xmlFile, key)
    key = key or "goldenHoof"

    GoldenHoofStripGrazing.load(xmlFile, key, xmlGetValueSafe)
    local previousVersion = xmlGetValueSafe(xmlFile, key .. "#version", "none")
    local sessionCount = xmlGetValueSafe(xmlFile, key .. "#sessionCount", 0)
    setBenefitMultiplier(xmlGetValueSafe(xmlFile, key .. "#benefitMultiplier", self.benefitMultiplier or self.DEFAULT_BENEFIT_MULTIPLIER))

    if previousVersion ~= "none" then
        logInfo("Loaded Golden Hoof save metadata: previousVersion=%s sessionCount=%s", tostring(previousVersion), tostring(sessionCount))
    end

    local resetLegacyFertility = isGoldenHoofVersionOlderThan(previousVersion, 0, 2, 5)

    self.sessions = self.sessions or {}

    for i = 0, math.max(0, (tonumber(sessionCount) or 0) - 1) do
        local sKey = string.format("%s.session(%d)", key, i)
        local fieldId = xmlGetValueSafe(xmlFile, sKey .. "#fieldId", 0)
        fieldId = tonumber(fieldId) or 0

        if fieldId > 0 then
            local session = {
                compartment = DerwenGrazingBoundary.decode(xmlGetValueSafe(xmlFile, sKey .. "#compartment", "")),
                fenceLine = DerwenGrazingBoundary.decode(xmlGetValueSafe(xmlFile, sKey .. "#fenceLine", "")),
                radishCursor = tonumber(xmlGetValueSafe(xmlFile, sKey .. "#radishCursor", 0)) or 0,
                radishCredit = tonumber(xmlGetValueSafe(xmlFile, sKey .. "#radishCredit", "")) or 0,
                feedLitresPerHa = tonumber(xmlGetValueSafe(xmlFile, sKey .. "#stripFeedPerHa", "")),
                fieldId = fieldId,
                farmId = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#farmId", 0), 0),
                sheepCount = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#sheepCount", 0), 0),
                areaHa = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#areaHa", 1), 1),
                originX = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#originX", 0), 0),
                originY = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#originY", 0), 0),
                originZ = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#originZ", 0), 0),
                searchRadius = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#searchRadius", 25), 25),
                fruitTypeIndex = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#fruitTypeIndex", 0), 0),
                fruitName = xmlGetValueSafe(xmlFile, sKey .. "#fruitName", "UNKNOWN"),
                baseTotalFeedLitres = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#baseTotalFeedLitres", xmlGetValueSafe(xmlFile, sKey .. "#totalFeedLitres", 0)), 0),
                totalFeedLitres = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#totalFeedLitres", 0), 0),
                remainingFeedLitres = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#remainingFeedLitres", 0), 0),
                feedPercent = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#feedPercent", 0), 0),
                spwCapacityApplied = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#spwCapacityApplied", 0), 0) == 1,
                spwCapacityFactor = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#spwCapacityFactor", 1), 1),
                spwProfileId = xmlGetValueSafe(xmlFile, sKey .. "#spwProfileId", ""),
                spwCondition = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#spwCondition", -1), -1),
                spwWetness = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#spwWetness", -1), -1),
                spwPoaching = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#spwPoaching", -1), -1),
                spwWelfare = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#spwWelfare", -1), -1),
                dailyIntakeUsedLitres = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#dailyIntakeUsedLitres", 0), 0),
                dailyIntakeDayIndex = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#dailyIntakeDayIndex", getGoldenHoofDayIndex()), getGoldenHoofDayIndex()),
                totalConsumedLitres = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#totalConsumedLitres", 0), 0),
                healthPendingHours = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#healthPendingHours", 0), 0),
                healthPendingFactorHours = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#healthPendingFactorHours", 0), 0),
                healthUpdateCount = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#healthUpdateCount", 0), 0),
                damagePatches = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#damagePatches", 0), 0),
                grazingBenefitProgress = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#grazingBenefitProgress", 0), 0),
                fertilityApplied = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#fertilityApplied", 0), 0) == 1,
                fertilityAttempted = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#fertilityAttempted", 0), 0) == 1,
                fertilityPatches = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#fertilityPatches", 0), 0),
                nextFertilityBenefitProgress = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#nextFertilityBenefitProgress", 0), 0),
                weedPatches = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#weedPatches", 0), 0),
                growthState = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#growthState", -1), -1),
                createdAt = toNumber(xmlGetValueSafe(xmlFile, sKey .. "#createdAt", 0), 0),
                sourceTrailerName = xmlGetValueSafe(xmlFile, sKey .. "#sourceTrailerName", ""),
                -- Start from the current environment time after loading. This avoids
                -- charging animals for time while the savegame was not running.
                lastGrazingGameTime = getGoldenHoofGameTime(),
                lastGrazingMissionTime = getSafeMissionTime(),
                grazeTimer = 0,
                elapsedMs = 0,
                visualRestoreDelayMs = 3000,
                storedClusters = {},
                restoredFromSave = true,
                needsVisualRestore = true
            }

            if resetLegacyFertility and session.fertilityApplied == true then
                session.fertilityApplied = false
                session.fertilityAttempted = false
                session.fertilityPatches = 0
                logInfo("Reset legacy Golden Hoof fertility state for field %s so the current field-fertility system can continue applying benefits.", tostring(fieldId))
            end

            local clusterCount = xmlGetValueSafe(xmlFile, sKey .. "#clusterCount", 0)
            for cIndex = 0, math.max(0, (tonumber(clusterCount) or 0) - 1) do
                local cKey = string.format("%s.cluster(%d)", sKey, cIndex)
                local cluster = loadClusterFromXML(xmlFile, cKey)
                if cluster ~= nil then
                    table.insert(session.storedClusters, cluster)
                    dbg("Restored Golden Hoof cluster %d for field %s: %s", cIndex + 1, tostring(fieldId), getClusterDebugText(cluster))
                end
            end

            if session.sheepCount == nil or tonumber(session.sheepCount) == nil or tonumber(session.sheepCount) <= 0 then
                session.sheepCount = getAnimalCountFromClusters(session.storedClusters)
            end

            session.clusterCount = #session.storedClusters
            session.containsRLRMAnimals = sessionContainsRLRMAnimals(session)
            self.sessions[fieldId] = session
            logInfo("Golden Hoof restored field %s with %d sheep from save. Use a compatible livestock trailer in this field to reload them when ready.",
                tostring(fieldId), tonumber(session.sheepCount) or 0)
            showInfoMessage(string.format("Golden Hoof: restored %d sheep grazing field %s from the saved game.", tonumber(session.sheepCount) or 0, tostring(fieldId)))
        end
    end
end


local function getGoldenHoofPersistenceFilename()
    if g_currentMission == nil or g_currentMission.missionInfo == nil or g_currentMission.missionInfo.savegameDirectory == nil then
        return nil
    end

    return g_currentMission.missionInfo.savegameDirectory .. "/goldenHoof.xml"
end

function DerwenFieldGrazing:savePersistentSessions(reason)
    if g_server == nil then
        return false
    end
    local filename = getGoldenHoofPersistenceFilename()
    if filename == nil or createXMLFile == nil then
        logWarning("Golden Hoof custom persistence unavailable for reason=%s", tostring(reason))
        return false
    end

    local xmlFile = createXMLFile("goldenHoofPersistence", filename, "goldenHoof")
    if xmlFile == nil or xmlFile == 0 then
        logWarning("Could not create Golden Hoof persistence XML: %s", tostring(filename))
        return false
    end

    self._savingPersistent = true
    self:saveToXMLFile(xmlFile, "goldenHoof")
    self._savingPersistent = false

    if saveXMLFile ~= nil then
        pcall(saveXMLFile, xmlFile)
    end
    if delete ~= nil then
        pcall(delete, xmlFile)
    elseif deleteXMLFile ~= nil then
        pcall(deleteXMLFile, xmlFile)
    end

    local sessionCount = 0
    for _, _ in pairs(self.sessions or {}) do
        sessionCount = sessionCount + 1
    end
    if DerwenFieldGrazing.DEBUG or reason ~= "graze tick" then
        logInfo("Saved Golden Hoof persistence file (%s): sessions=%d path=%s", tostring(reason or "manual"), sessionCount, tostring(filename))
    end
    return true
end

function DerwenFieldGrazing:loadPersistentSessions(reason)
    if g_server == nil then
        return false
    end
    local filename = getGoldenHoofPersistenceFilename()
    if filename == nil or loadXMLFile == nil then
        logWarning("Golden Hoof custom persistence load unavailable for reason=%s", tostring(reason))
        return false
    end

    if fileExists ~= nil and not fileExists(filename) then
        dbg("No Golden Hoof persistence file found at %s", tostring(filename))
        return false
    end

    local xmlFile = loadXMLFile("goldenHoofPersistence", filename)
    if xmlFile == nil or xmlFile == 0 then
        dbg("No Golden Hoof persistence file found at %s", tostring(filename))
        return false
    end

    self:loadFromXMLFile(xmlFile, "goldenHoof")

    if delete ~= nil then
        pcall(delete, xmlFile)
    elseif deleteXMLFile ~= nil then
        pcall(deleteXMLFile, xmlFile)
    end

    logInfo("Loaded Golden Hoof persistence file (%s): path=%s", tostring(reason or "load"), tostring(filename))
    return true
end

function DerwenFieldGrazing:clearPersistentSessions(reason, clearMemory)
    if g_server == nil then
        return false
    end
    local filename = getGoldenHoofPersistenceFilename()
    if clearMemory == true then
        for fieldId, session in pairs(self.sessions or {}) do
            deleteVisualSheep(session)
            self:broadcastSessionStop(fieldId, session ~= nil and session.sourceTrailer or nil)
        end
        self.sessions = {}
    end

    if filename == nil or createXMLFile == nil then
        logWarning("Golden Hoof persistence clear unavailable for reason=%s", tostring(reason))
        return false
    end

    local xmlFile = createXMLFile("goldenHoofPersistence", filename, "goldenHoof")
    if xmlFile == nil or xmlFile == 0 then
        logWarning("Could not clear Golden Hoof persistence XML: %s", tostring(filename))
        return false
    end

    xmlSetValueSafe(xmlFile, "goldenHoof#version", self.VERSION)
    xmlSetValueSafe(xmlFile, "goldenHoof#sessionCount", 0)
    xmlSetValueSafe(xmlFile, "goldenHoof#benefitMultiplier", getBenefitMultiplier())

    if saveXMLFile ~= nil then
        pcall(saveXMLFile, xmlFile)
    end
    if delete ~= nil then
        pcall(delete, xmlFile)
    elseif deleteXMLFile ~= nil then
        pcall(deleteXMLFile, xmlFile)
    end

    logInfo("Cleared Golden Hoof persistence file (%s): path=%s", tostring(reason or "manual"), tostring(filename))
    return true
end

function DerwenFieldGrazing:consoleCommandClearPersistence()
    if g_server == nil then
        return "Golden Hoof: this command is server-only in multiplayer"
    end
    self:clearPersistentSessions("console command", true)
    showInfoMessage("Golden Hoof: saved field sessions and active grazing sessions cleared.")
    return "Golden Hoof persistence and active field sessions cleared"
end

function DerwenFieldGrazing:consoleCommandSaveNow()
    if g_server == nil then
        return "Golden Hoof: this command is server-only in multiplayer"
    end
    local ok = self:savePersistentSessions("manual command")
    if ok then
        return "Golden Hoof persistence written manually"
    end
    return "Golden Hoof persistence could not be written"
end

function DerwenFieldGrazing:loadMap(name)
    if self.loaded then return end
    self.loaded = true
    if g_currentMission ~= nil then
        g_currentMission.DerwenFieldGrazing = self
    end
    GoldenHoofStripGrazing.boundaries = {}
    GoldenHoofStripGrazing.pending = nil
    addConsoleCommand("drGHFence", "Temporary fences: start [fieldId], add, finish, cancel, clear [fieldId], move [fieldId]", "consoleFence", GoldenHoofStripGrazing)
    seedRandomSafe()

    addConsoleCommand("drFGStart", "Start field grazing under player: drFGStart <sheepCount>", "consoleCommandStart", self, "sheepCount", false)
    addConsoleCommand("drFGStop", "Stop field grazing. Optional field id: drFGStop <fieldId>", "consoleCommandStop", self, "fieldId", false)
    addConsoleCommand("drFGStatus", "Print active field grazing sessions", "consoleCommandStatus", self)
    addConsoleCommand("drFGWhyNot", "Explain why Golden Hoof load/unload is or is not available here", "consoleCommandWhyNot", self)
    addConsoleCommand("drFGGrazeNow", "Force one grazing tick on active sessions", "consoleCommandGrazeNow", self)
    addConsoleCommand("drFGTrailerScan", "Debug livestock trailer scan around current controlled vehicle", "consoleCommandTrailerScan", self)
    addConsoleCommand("drFGUnloadTrailer", "Unload livestock trailer sheep into field grazing session", "consoleCommandUnloadTrailer", self)
    addConsoleCommand("drFGLoadTrailer", "Reload field grazing sheep into livestock trailer", "consoleCommandLoadTrailer", self)
    addConsoleCommand("drFGSaveSafety", "Debug: force Golden Hoof save-safety return of stored field sheep", "consoleCommandSaveSafety", self)
    addConsoleCommand("drFGClearPersistence", "Clear Golden Hoof saved field sessions and current active sessions", "consoleCommandClearPersistence", self)
    addConsoleCommand("drFGSaveNow", "Debug: write Golden Hoof field-session persistence now", "consoleCommandSaveNow", self)
    addConsoleCommand("drFGVisualInfo", "Print Golden Hoof sheep visual and animation source info", "consoleCommandVisualInfo", self)
    addConsoleCommand("drFGAnimDebug", "Toggle Golden Hoof sheep animation debug logging: drFGAnimDebug on/off", "consoleCommandAnimDebug", self, "enabled", false)

    loadGoldenHoofSettings()
    installGoldenHoofSettingsHooks()
    updateGoldenHoofSettingsMenuState()

    logInfo(("Loaded v%s multiplayer-authoritative build with grazing nutrition, Pasture Welfare integration, info HUD and Precision Farming "
        .. "nitrogen support. Benefit=%s. Commands: drFGStatus, drFGWhyNot, drFGTrailerScan, drFGUnloadTrailer, drFGLoadTrailer"), self.VERSION, getBenefitSettingText())
    if g_server ~= nil then
        if getGoldenHoofPersistenceFilename() ~= nil then
            self:loadPersistentSessions("loadMap")
            self.persistenceLoadPending = false
        else
            self.persistenceLoadPending = true
            self.persistenceLoadRetryTimer = 0
        end
    elseif g_client ~= nil then
        self.networkSyncPending = true
        self.networkSyncTimer = 0
    end
    loadGoldenHoofSettings()
    updateGoldenHoofSettingsMenuState()
end

function DerwenFieldGrazing:deleteMap()
    GoldenHoofStripGrazing.clearActionEvents()
    GoldenHoofStripGrazing.clearPostVisuals()
    removeConsoleCommand("drGHFence")
    GoldenHoofStripGrazing.boundaries = {}
    GoldenHoofStripGrazing.pending = nil
    if g_currentMission ~= nil and g_currentMission.DerwenFieldGrazing == self then
        g_currentMission.DerwenFieldGrazing = nil
    end
    removeConsoleCommand("drFGStart")
    removeConsoleCommand("drFGStop")
    removeConsoleCommand("drFGStatus")
    removeConsoleCommand("drFGWhyNot")
    removeConsoleCommand("drFGGrazeNow")
    removeConsoleCommand("drFGTrailerScan")
    removeConsoleCommand("drFGUnloadTrailer")
    removeConsoleCommand("drFGLoadTrailer")
    removeConsoleCommand("drFGSaveSafety")
    removeConsoleCommand("drFGClearPersistence")
    removeConsoleCommand("drFGSaveNow")
    removeConsoleCommand("drFGVisualInfo")
    removeConsoleCommand("drFGAnimDebug")
    if self.actionEventIds ~= nil then
        for _, eventId in ipairs(self.actionEventIds) do
            if g_inputBinding ~= nil and eventId ~= nil then
                g_inputBinding:removeActionEvent(eventId)
            end
        end
    end
    self.actionEventIds = {}
    self.transferRequestPending = false
    self.transferRequestTimer = 0
    self.pendingTransferRequestId = nil
    self.serverTransferLocks = {}
    self.networkSyncPending = false
    self.networkSyncTimer = 0
    ghInfoHudDestroyBox(self)

    for _, session in pairs(self.sessions) do
        deleteVisualSheep(session)
    end
    self.sessions = {}
    if self.visualTemplateNode ~= nil and self.visualTemplateNode ~= 0 then
        delete(self.visualTemplateNode)
        self.visualTemplateNode = nil
        self.visualTemplateSource = nil
        self.visualTemplateInfo = nil
    end

    if self.visualTemplateCache ~= nil then
        for _, cached in pairs(self.visualTemplateCache) do
            if cached.node ~= nil and cached.node ~= 0 then
                delete(cached.node)
            end
        end
        self.visualTemplateCache = {}
        DerwenFieldGrazing.visualTemplateCache = self.visualTemplateCache
    end
    self.loaded = false
    logInfo("Deleted")
end

function DerwenFieldGrazing:draw()
    GoldenHoofStripGrazing.draw()
    if self.loaded ~= true or g_client == nil then
        return
    end

    local session = ghInfoHudFindSessionAtPlayer(self)
    if session == nil then
        return
    end

    local box = ghInfoHudEnsureBox(self)
    if box == nil then
        return
    end

    box:clear()
    local fieldId = tonumber(session.fieldId)
    if fieldId ~= nil and fieldId > 0 then
        box:setTitle(string.format("%s - %s %d", ghInfoHudText("gh_hud_title", "Golden Hoof Grazing"), ghInfoHudText("gh_hud_field", "Field"), fieldId))
    else
        box:setTitle(ghInfoHudText("gh_hud_title", "Golden Hoof Grazing"))
    end

    for _, line in ipairs(ghInfoHudBuildLines(self, session)) do
        box:addLine(tostring(line.title or ""), tostring(line.text or ""), line.accentuate == true)
    end
    box:showNextFrame()
end

function DerwenFieldGrazing:update(dt)
    if g_currentMission == nil or g_currentMission.missionInfo == nil then
        return
    end

    local dtMs = dt or 0
    self.statusTimer = (self.statusTimer or 0) + dtMs

    if self.transferRequestPending then
        self.transferRequestTimer = (self.transferRequestTimer or 0) + dtMs
        if self.transferRequestTimer >= 10000 then
            self.transferRequestPending = false
            self.transferRequestTimer = 0
            self.pendingTransferRequestId = nil
            showWarningMessage("Golden Hoof: the server did not answer the livestock transfer request.")
        end
    end

    if self.networkSyncPending and g_server == nil and g_client ~= nil then
        self.networkSyncTimer = (self.networkSyncTimer or 0) + dtMs
        if self.networkSyncTimer >= 2500 then
            self.networkSyncPending = false
            g_client:getServerConnection():sendEvent(GoldenHoofSessionSyncRequestEvent.new())
        end
    end

    if self.persistenceLoadPending and g_server ~= nil then
        self.persistenceLoadRetryTimer = (self.persistenceLoadRetryTimer or 0) + dtMs
        if self.persistenceLoadRetryTimer >= 500 then
            self.persistenceLoadRetryTimer = 0
            if getGoldenHoofPersistenceFilename() ~= nil then
                self.persistenceLoadPending = false
                self:loadPersistentSessions("deferred load")
            end
        end
    end

    for fieldId, session in pairs(self.sessions) do
        session.elapsedMs = (session.elapsedMs or 0) + dtMs
        session.grazeTimer = (session.grazeTimer or 0) + dtMs

        if g_client ~= nil and not session.usingNativeVisuals and (session.visualSheep == nil or #session.visualSheep == 0) and session.storedClusters ~= nil and #session.storedClusters > 0 then
            session.visualRetryTimer = (session.visualRetryTimer or 0) + dtMs
            local delay = session.needsVisualRestore and (session.visualRestoreDelayMs or 3000) or 5000
            if session.visualRetryTimer >= delay then
                session.visualRetryTimer = 0
                if spawnVisualSheep(session, session.storedClusters[1]) then
                    session.needsVisualRestore = false
                end
            end
        end

        if g_client ~= nil then
            updateNativeFieldHusbandries(session, dtMs)
        end

        if g_client ~= nil and session.nativeVisualFallbackRequested then
            session.nativeVisualFallbackRequested = false
            session.forceManualVisualFallback = true
            DerwenFieldGrazing.forceManualRLRMVisuals = true
            logWarning(("RLRM native husbandry created no live animal visuals on field %s. Switching to Golden Hoof model-aware fallback visuals for "
                .. "this and later deployments in the current game session."), tostring(session.fieldId))
            spawnVisualSheep(session, session.storedClusters ~= nil and session.storedClusters[1] or nil)
        end

        if g_client ~= nil then
            updateVisualSheepMovement(session, dtMs)
        end

        if g_server ~= nil and session.grazeTimer >= self.GRAZE_INTERVAL_MS then
            session.grazeTimer = 0
            self:processGrazingTick(session, self.GRAZE_INTERVAL_MS)
        end
    end

    self:updateActionEventState()

    if self.statusTimer >= self.STATUS_INTERVAL_MS then
        self.statusTimer = 0
        for _, session in pairs(self.sessions) do
            dbg("Field %s: sheep=%d feed=%s remaining=%.1fL damagedPatches=%d", tostring(session.fieldId), session.sheepCount or 0,
                formatPct(session.feedPercent or 0), session.remainingFeedLitres or 0, session.damagePatches or 0)
        end
    end
end

function DerwenFieldGrazing:createSession(field, x, z, sheepCount, spawnVisuals, farmIdOverride)
    local fieldId = getFieldId(field)
    local areaHa = getAreaHa(field) or 1
    local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(x, z)
    local currentFarmId = farmIdOverride or getCurrentFarmId()
    local owned, ownerFarmId = isOwnedByFarm(x, z, currentFarmId)

    if fieldId == nil then
        return false, "No valid field id found at this position."
    end

    if self.sessions[fieldId] ~= nil then
        return false, string.format("Field %s already has an active grazing session.", tostring(fieldId))
    end

    if not owned then
        return false, string.format("Field %s is not owned or tenanted by your current farm. ownerFarmId=%s currentFarmId=%s", tostring(fieldId), tostring(ownerFarmId), tostring(currentFarmId))
    end

    local allowed, reason = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
    if not allowed then
        return false, reason
    end

    local compartment, boundaryReason, fenceLine = GoldenHoofStripGrazing.resolve(fieldId, x, z, fruitName, currentFarmId)
    if compartment == nil then return false, boundaryReason end
    if compartment ~= false then
        areaHa = DerwenGrazingBoundary.area(compartment) / 10000
        local x1,z1,x2,z2 = DerwenGrazingBoundary.bounds(compartment)
        if math.floor((x2-x1)/4)*math.floor((z2-z1)/4)>100000 then return false, "This grazing area is too large to scan. Choose a smaller field." end
    end
    sheepCount = math.max(1, math.floor(sheepCount or self.DEFAULT_SHEEP_COUNT))

    local searchRadius = math.max(35, math.min(160, math.sqrt(areaHa * 10000) * 0.70))
    local rule = getGrazingRuleForFruit(fruitName)
    local feedLitresPerHa = getGrazingCropFeedPerHa(fruitName)
    local totalFeed = math.max(rule ~= nil and (rule.minimumFeedLitres or 250) or 250, areaHa * feedLitresPerHa)

    local session = {
        fieldId = fieldId,
        compartment = compartment or nil,
        fenceLine = fenceLine,
        farmId = currentFarmId,
        sheepCount = sheepCount,
        areaHa = areaHa,
        originX = x,
        originY = getTerrainYAtWorldPosition(x, z, 0),
        originZ = z,
        searchRadius = searchRadius,
        fruitTypeIndex = fruitTypeIndex,
        fruitName = fruitName,
        growthState = growthState,
        grazingMode = rule ~= nil and rule.mode or "unknown",
        feedLitresPerHa = feedLitresPerHa,
        stockingDensity = sheepCount / math.max(0.1, areaHa),
        baseTotalFeedLitres = totalFeed,
        totalFeedLitres = totalFeed,
        remainingFeedLitres = totalFeed,
        feedPercent = 100,
        spwCapacityApplied = false,
        spwCapacityFactor = 1,
        dailyIntakeUsedLitres = 0,
        dailyIntakeDayIndex = getGoldenHoofDayIndex(),
        totalConsumedLitres = 0,
        healthPendingHours = 0,
        healthPendingFactorHours = 0,
        healthUpdateCount = 0,
        lastGrazingGameTime = getGoldenHoofGameTime(),
        lastGrazingMissionTime = getSafeMissionTime(),
        grazeTimer = 0,
        elapsedMs = 0,
        damagePatches = 0,
        weedPatches = 0,
        grazingBenefitProgress = 0,
        fertilityApplied = false,
        fertilityAttempted = false,
        fertilityPatches = 0,
        createdAt = getSafeMissionTime()
    }

    self.sessions[fieldId] = session

    logInfo("Started grazing: field=%s area=%.2fha crop=%s(%s) growth=%s mode=%s sheep=%d density=%.1f/ha feedPerHa=%.1fL totalFeed=%.1fL dailyNeed=%.1fL searchRadius=%.1fm",
        tostring(fieldId), areaHa, tostring(fruitName), tostring(fruitTypeIndex), tostring(growthState), tostring(rule ~= nil and rule.mode or "unknown"),
        sheepCount, sheepCount / math.max(0.1, areaHa), feedLitresPerHa, totalFeed, sheepCount * self.SHEEP_DAILY_INTAKE_L, searchRadius)
    if spawnVisuals ~= false and g_client ~= nil then
        spawnVisualSheep(session, nil)
    end

    return true, session
end

function DerwenFieldGrazing:processGrazingTick(session, intervalMs)
    if session == nil then
        return
    end

    ghSyncPastureWelfareSession(session, true)
    session.remainingFeedLitres = math.max(0, tonumber(session.remainingFeedLitres) or 0)

    if not GoldenHoofStripGrazing.isRadish(session.fruitName) and session.originX ~= nil and session.originZ ~= nil and isMapReadyForFieldQueries() then
        local currentFruitTypeIndex, currentFruitName, currentGrowthState = getFruitInfoAtWorldPosition(session.originX, session.originZ)
        local allowed, reason = validateGrazingWindow(currentFruitName, currentGrowthState, currentFruitTypeIndex)
        if not allowed and session.invalidWindowWarningShown ~= true then
            session.invalidWindowWarningShown = true
            logInfo("Field %s is no longer in a valid Golden Hoof grazing state. %s Load the sheep back into a compatible trailer when ready.", tostring(session.fieldId), tostring(reason))
            showWarningMessage(string.format("Golden Hoof: field %s is no longer in a valid grazing state. Load sheep back when ready.", tostring(session.fieldId)))
        elseif allowed then
            session.invalidWindowWarningShown = false
        end
    end

    local hours = getGrazingElapsedHours(session, intervalMs)
    local sheepCount = math.max(0, tonumber(session.sheepCount) or 0)
    local dayIndex = getGoldenHoofDayIndex()
    if session.dailyIntakeDayIndex ~= dayIndex then
        session.dailyIntakeDayIndex = dayIndex
        session.dailyIntakeUsedLitres = 0
        session.dailyCapWarningShown = false
    end

    local dailyCap = sheepCount * self.SHEEP_DAILY_INTAKE_L
    local dailyRemaining = math.max(0, dailyCap - (tonumber(session.dailyIntakeUsedLitres) or 0))
    local requested = sheepCount * self.SHEEP_DAILY_INTAKE_L * (hours / 24)
    local effectiveRequested = math.min(requested, dailyRemaining)
    local consumed = math.min(effectiveRequested, math.max(0, session.remainingFeedLitres or 0))
    if GoldenHoofStripGrazing.isRadish(session.fruitName) then
        consumed = GoldenHoofStripGrazing.consumeRadish(session, consumed)
    elseif session.compartment ~= nil and not DerwenGrazingBoundary.validate(session.compartment) then
        consumed = 0
    end

    session.dailyIntakeUsedLitres = (tonumber(session.dailyIntakeUsedLitres) or 0) + consumed
    session.totalConsumedLitres = (tonumber(session.totalConsumedLitres) or 0) + consumed
    session.remainingFeedLitres = math.max(0, session.remainingFeedLitres - consumed)
    session.feedPercent = (session.remainingFeedLitres / math.max(1, session.totalFeedLitres or 1)) * 100
    showFeedStatusIfNeeded(session)

    local intakeRatio = 1
    if effectiveRequested > 0 then
        intakeRatio = math.max(0, math.min(1, consumed / effectiveRequested))
    end
    local effectiveHealthFactor = ghAdjustPastureWelfareFoodFactor(session, intakeRatio)
    updateGrazingAnimalHealth(session, effectiveHealthFactor, hours)

    local damagePoints = math.max(1, math.ceil((session.sheepCount or 1) / self.DAMAGE_SHEEP_PER_POINT))
    damagePoints = math.ceil(damagePoints * intakeRatio)
    if session.remainingFeedLitres <= 0 or consumed <= 0 then
        damagePoints = 0
    end

    if dailyRemaining <= 0 and session.dailyCapWarningShown ~= true then
        session.dailyCapWarningShown = true
        dbg("Field %s sheep have reached their Golden Hoof daily grazing requirement for this game day.", tostring(session.fieldId))
    end

    local rule = getGrazingRuleForFruit(session.fruitName)
    local visualDamageMode = rule ~= nil and rule.visualDamageMode or "wheel"
    local damagedThisTick = 0
    local weededThisTick = 0

    local allowWeeding = rule == nil or rule.allowWeeding ~= false
    for i = 1, damagePoints do
        local x, z = getVisualSheepPositionForDamage(session, i)
        if x ~= nil and (session.compartment == nil or GoldenHoofStripGrazing.patchAllowed(session, x, z, self.WEEDING_HALF_SIZE)) then
            local weedRemoved = false
            if allowWeeding then
                weedRemoved = applyWeedingAt(x, z, self.WEEDING_HALF_SIZE)
                if weedRemoved then
                    weededThisTick = weededThisTick + 1
                end
            end

            if not weedRemoved and visualDamageMode == "wheel" then
                local ok, err = damageCropAt(x, z, self.DAMAGE_HALF_SIZE)
                if ok then
                    damagedThisTick = damagedThisTick + 1
                else
                    dbg("Crop damage failed on field %s: %s", tostring(session.fieldId), tostring(err))
                end
            end
        end
    end

    if allowWeeding then
        local totalWeedAttempts = math.max(0, math.ceil(damagePoints * getBenefitMultiplier()))
        local extraWeedAttempts = math.max(0, totalWeedAttempts - damagePoints)
        for i = 1, extraWeedAttempts do
            local x, z = getVisualSheepPositionForDamage(session, damagePoints + i)
            if x ~= nil and applyWeedingAt(x, z, self.WEEDING_HALF_SIZE) then
                weededThisTick = weededThisTick + 1
            end
        end
    end

    session.damagePatches = (session.damagePatches or 0) + damagedThisTick
    session.weedPatches = (session.weedPatches or 0) + weededThisTick
    if visualDamageMode == "none" or visualDamageMode == "forage" then
        session.grazingBenefitProgress = (session.grazingBenefitProgress or 0) + math.max(0, damagePoints)
    else
        session.grazingBenefitProgress = math.max(session.grazingBenefitProgress or 0, session.weedPatches or 0, session.damagePatches or 0)
    end

    local fertilityProgress = session.grazingBenefitProgress or 0
    local nextFertilityProgress = session.nextFertilityBenefitProgress or self.FERTILITY_PATCH_REQUIREMENT
    if fertilityProgress >= nextFertilityProgress then
        local applied = applyGrazingFertilityBenefit(session)
        local interval = math.max(6, math.floor((self.FERTILITY_REPEAT_PATCH_INTERVAL or self.FERTILITY_PATCH_REQUIREMENT or 12) / math.max(1, getBenefitMultiplier())))
        if applied then
            session.nextFertilityBenefitProgress = fertilityProgress + interval
        else
            session.nextFertilityBenefitProgress = fertilityProgress + math.max(3, math.floor(interval * 0.5))
        end
    end

    refreshVisualSheepTargets(session)

    dbg("Graze tick field=%s gameHours=%.3f consumed=%.3fL today=%.1f/%.1fL feed=%s patches=%d totalPatches=%d weeded=%d benefit=%s/%s setting=%s",
        tostring(session.fieldId), hours, consumed, session.dailyIntakeUsedLitres or 0, dailyCap or 0, formatPct(session.feedPercent), damagedThisTick,
        session.damagePatches, weededThisTick, tostring(session.grazingBenefitProgress or 0), tostring(self.FERTILITY_PATCH_REQUIREMENT), getBenefitSettingText())
    if session.remainingFeedLitres <= 0 and session.feedExhaustedMessageShown ~= true then
        session.feedExhaustedMessageShown = true
        logInfo("Field %s grazing feed is exhausted. Load the sheep back into a compatible trailer when ready.", tostring(session.fieldId))
        showWarningMessage(string.format("Golden Hoof: grazing feed is exhausted on field %s. Load the sheep back when ready.", tostring(session.fieldId)))
    end

    ghSyncPastureWelfareSession(session, false)
    if g_server ~= nil then
        self:broadcastSessionState(session)
    end
end

function DerwenFieldGrazing:consoleCommandStart(sheepCount)
    if g_server == nil then
        return "Golden Hoof: this command is server-only in multiplayer"
    end
    if g_currentMission ~= nil and g_currentMission.missionDynamicInfo ~= nil and g_currentMission.missionDynamicInfo.isMultiplayer == true then
        return "Golden Hoof: drFGStart is disabled in multiplayer; use a livestock trailer so the server can transfer real animals safely"
    end
    local field, x, _, z, source = getFieldAtPlayer()
    if field == nil then
        logWarning("No field found under current %s position. Stand or drive into an owned eligible cereal field or harvested maize-stubble field and try again.", tostring(source))
        return "No field found"
    end

    local count = parseNumber(sheepCount, self.DEFAULT_SHEEP_COUNT)
    local ok, result = self:createSession(field, x, z, count)
    if not ok then
        logWarning("Could not start grazing: %s", tostring(result))
        return tostring(result)
    end

    return string.format("Started field grazing on field %s with %d sheep", tostring(result.fieldId), result.sheepCount)
end

function DerwenFieldGrazing:consoleCommandStop(fieldId)
    if g_server == nil then
        return "Golden Hoof: this command is server-only in multiplayer"
    end
    local id = tonumber(fieldId)
    if id == nil then
        local field = getFieldAtPlayer()
        id = getFieldId(field)
    end

    if id == nil then
        logWarning("No field id supplied and no field found under player.")
        return "No field id"
    end

    if self.sessions[id] == nil then
        logWarning("No active grazing session for field %s", tostring(id))
        return "No active session"
    end

    local session = self.sessions[id]
    deleteVisualSheep(session)
    self.sessions[id] = nil
    self:broadcastSessionStop(id, session ~= nil and session.sourceTrailer or nil)
    logInfo("Stopped grazing session for field %s", tostring(id))
    return string.format("Stopped field %s", tostring(id))
end


function DerwenFieldGrazing:consoleCommandVisualInfo()
    local info = self.visualTemplateInfo or DerwenFieldGrazing.visualTemplateInfo
    logInfo("Visual template source=%s", tostring(self.visualTemplateSource or DerwenFieldGrazing.visualTemplateSource))

    if info == nil then
        logInfo("No sheep visual template metadata has been loaded yet. Start or restore a grazing session first.")
        return "No visual metadata"
    end

    logInfo("Visual info: source=%s animalConfig=%s visualIndex=%s animationReady=%s animation=%s locomotion=%s animationXml=%s skeleton=%s mesh=%s shader=%s",
        tostring(info.source), tostring(info.animalConfig), tostring(info.visualAnimalIndex), tostring(info.animationReady == true),
        tostring(info.animationFilename), tostring(info.locomotionFilename), tostring(info.animationXmlFilename), tostring(info.skeletonIndex),
        tostring(info.meshIndex), tostring(info.shaderIndex))
    if info.clipCandidates ~= nil then
        logInfo("Visual animation clips: idle=%d graze=%d walk=%d", info.clipCandidates.idle ~= nil and #info.clipCandidates.idle or 0,
            info.clipCandidates.graze ~= nil and #info.clipCandidates.graze or 0, info.clipCandidates.walk ~= nil and #info.clipCandidates.walk or 0)
    end

    local activeAnimations = 0
    local activeVisuals = 0
    for _, session in pairs(self.sessions) do
        if session.visualSheep ~= nil then
            activeVisuals = activeVisuals + #session.visualSheep
            for _, sheep in ipairs(session.visualSheep) do
                if sheep.animationSet ~= nil and sheep.animationSet ~= 0 then
                    activeAnimations = activeAnimations + 1
                end
            end
        end
    end

    logInfo("Visual sessions: visualSheep=%d animatedSheep=%d", activeVisuals, activeAnimations)
    return string.format("visualSheep=%d animatedSheep=%d", activeVisuals, activeAnimations)
end


function DerwenFieldGrazing:consoleCommandBenefit(percent)
    local text = tostring(percent or "")
    local value = tonumber(text)
    if value ~= nil and value >= 100 then
        value = value / 100
    end

    setBenefitMultiplier(value or self.benefitMultiplier)
    saveGoldenHoofSettings()
    return getBenefitSettingText()
end

function DerwenFieldGrazing:consoleCommandAnimDebug(enabled)
    local text = string.lower(tostring(enabled or ""))
    if text == "on" or text == "true" or text == "1" then
        self.visualAnimationDebug = true
    elseif text == "off" or text == "false" or text == "0" then
        self.visualAnimationDebug = false
    else
        self.visualAnimationDebug = not self.visualAnimationDebug
    end

    DerwenFieldGrazing.visualAnimationDebug = self.visualAnimationDebug
    logInfo("Sheep animation debug logging %s", self.visualAnimationDebug and "enabled" or "disabled")
    return self.visualAnimationDebug and "on" or "off"
end

-- Read the live age curve only on a status request. A mature target is not
-- the expected weight of young stock. Never retain API handles across loads.
function DerwenFieldGrazing.logRLRMGrowth(session)
    local api = RealisticLivestockAPI
    if type(api) ~= "table" or type(api.API_VERSION) ~= "number" or api.API_VERSION < 2
        or type(api.isReady) ~= "function" or type(api.describeAnimal) ~= "function" then return end
    local ok, ready = pcall(api.isReady)
    if not ok or not ready then return end

    local count, total, lowest = 0, 0, math.huge
    for _, animal in ipairs(session.storedClusters or {}) do
        local read, info = pcall(api.describeAnimal, animal)
        if read and type(info) == "table" and type(info.weight) == "number" and info.weight >= 0
            and type(info.normalWeight) == "number" and info.normalWeight > 0 and info.normalWeight < math.huge then
            local percent = 100 * info.weight / info.normalWeight
            if percent < math.huge then
                count, total, lowest = count + 1, total + percent, math.min(lowest, percent)
            end
        end
    end
    if count > 0 then
        logInfo("RLRM weight for age (%d animals measured): average=%.1f%% of normal, lowest=%.1f%%", count, total / count, lowest)
    end
end

function DerwenFieldGrazing:consoleCommandStatus()
    logInfo("Benefit setting=%s", getBenefitSettingText())
    local count = 0
    for _, session in pairs(self.sessions) do
        count = count + 1
        local currentFruitTypeIndex = session.fruitTypeIndex
        local currentFruitName = session.fruitName
        local currentGrowthState = session.growthState
        if session.originX ~= nil and session.originZ ~= nil and isMapReadyForFieldQueries() then
            local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(session.originX, session.originZ)
            currentFruitTypeIndex = fruitTypeIndex or currentFruitTypeIndex
            currentFruitName = fruitName or currentFruitName
            currentGrowthState = growthState or currentGrowthState
        end

        local windowText, windowReason = getCurrentGrazingWindowText(currentFruitName, currentGrowthState, currentFruitTypeIndex)
        local dailyCap = (tonumber(session.sheepCount) or 0) * self.SHEEP_DAILY_INTAKE_L
        local fertilityText = tostring(session.grazingBenefitProgress or 0) .. "/" .. tostring(self.FERTILITY_PATCH_REQUIREMENT)
        if session.fertilityApplied == true then
            fertilityText = "applied"
        elseif session.fertilityAttempted == true then
            fertilityText = "pending"
        end

        local fertilityModeText = getPrecisionFarmingNitrogenMap() ~= nil and "PF-organic-N" or "basegame"
        logInfo(("Field=%s area=%.2fha crop=%s growth=%s sheep=%d feed=%s remaining=%.1fL intakeToday=%.1f/%.1fL nutrition=%.0f%% healthHours=%d "
            .. "patches=%d weeded=%d fertility=%s mode=%s fertPatches=%d visuals=%d spread=%.1fm window=%s"), tostring(session.fieldId),
            session.areaHa or 0, tostring(currentFruitName), tostring(currentGrowthState), session.sheepCount or 0, formatPct(session.feedPercent or 0),
            session.remainingFeedLitres or 0, session.dailyIntakeUsedLitres or 0, dailyCap, (tonumber(session.lastNutritionFoodFactor) or 1) * 100,
            tonumber(session.healthUpdateCount) or 0, session.damagePatches or 0, session.weedPatches or 0, fertilityText, fertilityModeText,
            session.fertilityPatches or 0, session.visualSheepCount or 0, getSessionSearchRadius(session), tostring(windowText))
        DerwenFieldGrazing.logRLRMGrowth(session)
        if windowReason ~= nil then
            logInfo("Field %s note: %s Load-back remains available with a compatible livestock trailer.", tostring(session.fieldId), tostring(windowReason))
        end
    end

    if count == 0 then
        logInfo("No active grazing sessions")
    end

    return string.format("%d active grazing session(s)", count)
end


function DerwenFieldGrazing:consoleCommandGrazeNow()
    if g_server == nil then
        return "Golden Hoof: this command is server-only in multiplayer"
    end
    local count = 0
    for _, session in pairs(self.sessions) do
        self:processGrazingTick(session, self.GRAZE_INTERVAL_MS)
        count = count + 1
    end
    return string.format("Forced grazing tick on %d session(s)", count)
end

local function getAnimalTrailerDebug(vehicle)
    if vehicle == nil then
        return nil
    end

    local spec = vehicle.spec_livestockTrailer or vehicle.spec_animalTransport or vehicle.spec_animalTrailer
    if spec == nil then
        return nil
    end

    local info = {
        vehicleName = vehicle.getName ~= nil and vehicle:getName() or tostring(vehicle.configFileName or vehicle.xmlFilename or vehicle),
        specName = vehicle.spec_livestockTrailer ~= nil and "spec_livestockTrailer" or (vehicle.spec_animalTransport ~= nil and "spec_animalTransport" or "spec_animalTrailer"),
        numAnimals = nil,
        currentAnimalType = nil,
        clusters = nil,
        supportsSheep = nil
    }

    if vehicle.getNumOfAnimals ~= nil then
        local ok, num = pcall(vehicle.getNumOfAnimals, vehicle)
        if ok then info.numAnimals = num end
    elseif spec.getNumOfAnimals ~= nil then
        local ok, num = pcall(spec.getNumOfAnimals, spec)
        if ok then info.numAnimals = num end
    end

    if vehicle.getCurrentAnimalType ~= nil then
        local ok, animalType = pcall(vehicle.getCurrentAnimalType, vehicle)
        if ok then info.currentAnimalType = animalType end
    end

    if spec.clusterSystem ~= nil and spec.clusterSystem.getClusters ~= nil then
        local ok, clusters = pcall(spec.clusterSystem.getClusters, spec.clusterSystem)
        if ok and clusters ~= nil then
            info.clusters = #clusters
        end
    elseif vehicle.getClusters ~= nil then
        local ok, clusters = pcall(vehicle.getClusters, vehicle)
        if ok and clusters ~= nil then
            info.clusters = #clusters
        end
    end

    if AnimalType ~= nil and AnimalType.SHEEP ~= nil and vehicle.getSupportsAnimalType ~= nil then
        local ok, supported = pcall(vehicle.getSupportsAnimalType, vehicle, AnimalType.SHEEP)
        if ok then info.supportsSheep = supported end
    end

    return info
end

local function addVehicleAndAttached(list, seen, vehicle, depth)
    if vehicle == nil or seen[vehicle] then
        return
    end

    seen[vehicle] = true
    table.insert(list, vehicle)

    if depth ~= nil and depth <= 0 then
        return
    end

    if vehicle.getAttachedImplements ~= nil then
        local ok, implements = pcall(vehicle.getAttachedImplements, vehicle)
        if ok and implements ~= nil then
            for _, impl in ipairs(implements) do
                if impl.object ~= nil then
                    addVehicleAndAttached(list, seen, impl.object, (depth or 4) - 1)
                end
            end
        end
    end
end

local function getCurrentVehicleSafe()
    if g_currentMission ~= nil and g_currentMission.controlledVehicle ~= nil then
        return g_currentMission.controlledVehicle, "g_currentMission.controlledVehicle"
    end

    if g_currentMission ~= nil and g_currentMission.player ~= nil then
        if g_currentMission.player.getCurrentVehicle ~= nil then
            local ok, vehicle = pcall(g_currentMission.player.getCurrentVehicle, g_currentMission.player)
            if ok and vehicle ~= nil then
                return vehicle, "g_currentMission.player:getCurrentVehicle"
            end
        end

        if g_currentMission.player.currentVehicle ~= nil then
            return g_currentMission.player.currentVehicle, "g_currentMission.player.currentVehicle"
        end

        if g_currentMission.player.controlledVehicle ~= nil then
            return g_currentMission.player.controlledVehicle, "g_currentMission.player.controlledVehicle"
        end
    end

    if g_localPlayer ~= nil then
        if g_localPlayer.getCurrentVehicle ~= nil then
            local ok, vehicle = pcall(g_localPlayer.getCurrentVehicle, g_localPlayer)
            if ok and vehicle ~= nil then
                return vehicle, "g_localPlayer:getCurrentVehicle"
            end
        end

        if g_localPlayer.currentVehicle ~= nil then
            return g_localPlayer.currentVehicle, "g_localPlayer.currentVehicle"
        end

        if g_localPlayer.controlledVehicle ~= nil then
            return g_localPlayer.controlledVehicle, "g_localPlayer.controlledVehicle"
        end
    end

    return nil, "none"
end

local function addNearbyVehicles(list, seen, radius)
    local x, _, z = getPlayerOrVehiclePosition()
    if x == nil or z == nil or g_currentMission == nil or g_currentMission.vehicles == nil then
        return 0
    end

    local added = 0
    local maxDistSq = (radius or 30) * (radius or 30)

    for _, vehicle in pairs(g_currentMission.vehicles) do
        if vehicle ~= nil and vehicle.rootNode ~= nil and vehicle.rootNode ~= 0 then
            local vx, _, vz = getWorldTranslation(vehicle.rootNode)
            local dx = vx - x
            local dz = vz - z
            if dx * dx + dz * dz <= maxDistSq then
                local before = #list
                addVehicleAndAttached(list, seen, vehicle, 4)
                added = added + (#list - before)
            end
        end
    end

    return added
end


local function getClusterAnimalCount(cluster)
    if cluster == nil then
        return 0
    end

    if type(cluster.getNumAnimals) == "function" then
        local ok, result = pcall(cluster.getNumAnimals, cluster)
        if ok and result ~= nil then
            return tonumber(result) or 1
        end
    end

    if cluster.isIndividual == true then
        return 1
    end

    return tonumber(cluster.numAnimals or cluster.numAnimalsTotal or cluster.numAnimalsLoaded or cluster.count or 1) or 1
end

function getClusterDebugText(cluster)
    if cluster == nil then
        return "nil"
    end

    local parts = {}
    local keys = {"numAnimals", "subTypeIndex", "animalTypeIndex", "age", "health", "fitness", "id", "idFull"}
    for _, key in ipairs(keys) do
        if cluster[key] ~= nil then
            table.insert(parts, string.format("%s=%s", key, tostring(cluster[key])))
        end
    end

    if #parts == 0 then
        return tostring(cluster)
    end

    return table.concat(parts, ",")
end

local function getClustersFromTrailer(vehicle)
    if vehicle == nil then
        return nil, nil
    end

    local spec = vehicle.spec_livestockTrailer or vehicle.spec_animalTransport or vehicle.spec_animalTrailer
    if spec == nil then
        return nil, nil
    end

    if spec.clusterSystem ~= nil and spec.clusterSystem.getClusters ~= nil then
        local ok, clusters = pcall(spec.clusterSystem.getClusters, spec.clusterSystem)
        if ok then
            return clusters, spec.clusterSystem
        end
    end

    if vehicle.getClusters ~= nil then
        local ok, clusters = pcall(vehicle.getClusters, vehicle)
        if ok then
            return clusters, spec.clusterSystem
        end
    end

    return nil, spec.clusterSystem
end

function getAnimalCountFromClusters(clusters)
    local count = 0
    if clusters ~= nil then
        for _, cluster in ipairs(clusters) do
            count = count + getClusterAnimalCount(cluster)
        end
    end
    return count
end


local function getClusterSubTypeIndexForNetwork(cluster)
    if cluster == nil then
        return 0
    end
    if type(cluster.getSubTypeIndex) == "function" then
        local ok, value = pcall(cluster.getSubTypeIndex, cluster)
        if ok and value ~= nil then
            return tonumber(value) or 0
        end
    end
    return tonumber(cluster.subTypeIndex) or 0
end

local function getClusterAgeForNetwork(cluster)
    if cluster == nil then
        return 0
    end
    if type(cluster.getAge) == "function" then
        local ok, value = pcall(cluster.getAge, cluster)
        if ok and value ~= nil then
            return tonumber(value) or 0
        end
    end
    return tonumber(cluster.age) or 0
end

local function makeClusterNetworkSnapshot(cluster, index)
    local uniqueId = cluster ~= nil and cluster.uniqueId or nil
    local originalId = cluster ~= nil and (cluster.idFull or cluster.id) or nil
    return {
        id = tonumber(cluster ~= nil and cluster.id or nil) or tonumber(index) or 1,
        originalId = originalId ~= nil and tostring(originalId) or "",
        subTypeIndex = getClusterSubTypeIndexForNetwork(cluster),
        age = getClusterAgeForNetwork(cluster),
        numAnimals = math.max(1, math.floor(getClusterAnimalCount(cluster))),
        health = tonumber(cluster ~= nil and cluster.health or nil) or 0,
        fitness = tonumber(cluster ~= nil and cluster.fitness or nil) or 0,
        isIndividual = cluster ~= nil and (cluster.isIndividual == true or uniqueId ~= nil) or false,
        farmId = tonumber(cluster ~= nil and cluster.farmId or nil) or 0,
        uniqueId = uniqueId ~= nil and tostring(uniqueId) or "",
        gender = cluster ~= nil and cluster.gender ~= nil and tostring(cluster.gender) or "",
        breed = cluster ~= nil and cluster.breed ~= nil and tostring(cluster.breed) or ""
    }
end

local function makeClusterNetworkSnapshots(clusters)
    local snapshots = {}
    for index, cluster in ipairs(clusters or {}) do
        snapshots[#snapshots + 1] = makeClusterNetworkSnapshot(cluster, index)
    end
    return snapshots
end

local function makeNetworkClusterProxy(snapshot, index)
    snapshot = snapshot or {}
    local proxy = {
        id = tonumber(snapshot.id) or tonumber(index) or 1,
        idFull = snapshot.originalId ~= "" and snapshot.originalId or nil,
        subTypeIndex = tonumber(snapshot.subTypeIndex) or 0,
        age = tonumber(snapshot.age) or 0,
        numAnimals = math.max(1, math.floor(tonumber(snapshot.numAnimals) or 1)),
        health = tonumber(snapshot.health) or 0,
        fitness = tonumber(snapshot.fitness) or 0,
        isIndividual = snapshot.isIndividual == true,
        farmId = tonumber(snapshot.farmId) or 0,
        uniqueId = snapshot.uniqueId ~= "" and snapshot.uniqueId or nil,
        gender = snapshot.gender ~= "" and snapshot.gender or nil,
        breed = snapshot.breed ~= "" and snapshot.breed or nil,
        isNetworkProxy = true
    }

    function proxy:getNumAnimals()
        return self.numAnimals or 1
    end

    function proxy:getSubTypeIndex()
        return self.subTypeIndex
    end

    function proxy:getAge()
        return self.age or 0
    end

    function proxy:getDirtFactor()
        return 0
    end

    return proxy
end

local function writeOptionalNetworkString(streamId, value)
    local text = value ~= nil and tostring(value) or ""
    streamWriteString(streamId, text)
end

local function readOptionalNetworkString(streamId)
    return streamReadString(streamId) or ""
end

local function writeClusterSnapshot(streamId, snapshot)
    streamWriteInt32(streamId, math.floor(tonumber(snapshot.id) or 0))
    writeOptionalNetworkString(streamId, snapshot.originalId)
    streamWriteUIntN(streamId, math.max(0, math.floor(tonumber(snapshot.subTypeIndex) or 0)), 16)
    streamWriteFloat32(streamId, tonumber(snapshot.age) or 0)
    streamWriteUIntN(streamId, math.max(1, math.min(65535, math.floor(tonumber(snapshot.numAnimals) or 1))), 16)
    streamWriteFloat32(streamId, tonumber(snapshot.health) or 0)
    streamWriteFloat32(streamId, tonumber(snapshot.fitness) or 0)
    streamWriteBool(streamId, snapshot.isIndividual == true)
    streamWriteUIntN(streamId, math.max(0, math.floor(tonumber(snapshot.farmId) or 0)), FarmManager ~= nil and FarmManager.FARM_ID_SEND_NUM_BITS or 8)
    writeOptionalNetworkString(streamId, snapshot.uniqueId)
    writeOptionalNetworkString(streamId, snapshot.gender)
    writeOptionalNetworkString(streamId, snapshot.breed)
end

local function readClusterSnapshot(streamId)
    return {
        id = streamReadInt32(streamId),
        originalId = readOptionalNetworkString(streamId),
        subTypeIndex = streamReadUIntN(streamId, 16),
        age = streamReadFloat32(streamId),
        numAnimals = streamReadUIntN(streamId, 16),
        health = streamReadFloat32(streamId),
        fitness = streamReadFloat32(streamId),
        isIndividual = streamReadBool(streamId),
        farmId = streamReadUIntN(streamId, FarmManager ~= nil and FarmManager.FARM_ID_SEND_NUM_BITS or 8),
        uniqueId = readOptionalNetworkString(streamId),
        gender = readOptionalNetworkString(streamId),
        breed = readOptionalNetworkString(streamId)
    }
end

GoldenHoofTransferRequestEvent = {}
local GoldenHoofTransferRequestEvent_mt = Class(GoldenHoofTransferRequestEvent, Event)
InitEventClass(GoldenHoofTransferRequestEvent, "GoldenHoofTransferRequestEvent")

function GoldenHoofTransferRequestEvent.emptyNew()
    return Event.new(GoldenHoofTransferRequestEvent_mt)
end

function GoldenHoofTransferRequestEvent.new(trailer, mode, farmId, requestId)
    local self = GoldenHoofTransferRequestEvent.emptyNew()
    self.trailer = trailer
    self.mode = mode == "load" and "load" or "unload"
    self.farmId = tonumber(farmId) or 0
    self.requestId = tonumber(requestId) or 0
    return self
end

function GoldenHoofTransferRequestEvent:readStream(streamId, connection)
    self.trailer = NetworkUtil.readNodeObject(streamId)
    self.mode = streamReadBool(streamId) and "load" or "unload"
    self.farmId = streamReadUIntN(streamId, FarmManager ~= nil and FarmManager.FARM_ID_SEND_NUM_BITS or 8)
    self.requestId = streamReadUIntN(streamId, 16)
    self:run(connection)
end

function GoldenHoofTransferRequestEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.trailer)
    streamWriteBool(streamId, self.mode == "load")
    streamWriteUIntN(streamId, math.max(0, math.floor(self.farmId or 0)), FarmManager ~= nil and FarmManager.FARM_ID_SEND_NUM_BITS or 8)
    streamWriteUIntN(streamId, math.max(0, math.floor(self.requestId or 0)) % 65536, 16)
end

function GoldenHoofTransferRequestEvent:run(connection)
    if connection:getIsServer() then
        Logging.warning("[DerwenFieldGrazing] Ignored transfer request event received on a client")
        return
    end

    local success, message = DerwenFieldGrazing:handleTransferRequest(self.trailer, self.mode, self.farmId, connection)
    connection:sendEvent(GoldenHoofTransferResultEvent.new(self.requestId, success, message))
end

GoldenHoofTransferResultEvent = {}
local GoldenHoofTransferResultEvent_mt = Class(GoldenHoofTransferResultEvent, Event)
InitEventClass(GoldenHoofTransferResultEvent, "GoldenHoofTransferResultEvent")

function GoldenHoofTransferResultEvent.emptyNew()
    return Event.new(GoldenHoofTransferResultEvent_mt)
end

function GoldenHoofTransferResultEvent.new(requestId, success, message)
    local self = GoldenHoofTransferResultEvent.emptyNew()
    self.requestId = tonumber(requestId) or 0
    self.success = success == true
    self.message = tostring(message or "Golden Hoof transfer finished")
    return self
end

function GoldenHoofTransferResultEvent:readStream(streamId, connection)
    self.requestId = streamReadUIntN(streamId, 16)
    self.success = streamReadBool(streamId)
    self.message = streamReadString(streamId)
    self:run(connection)
end

function GoldenHoofTransferResultEvent:writeStream(streamId, connection)
    streamWriteUIntN(streamId, math.max(0, math.floor(self.requestId or 0)) % 65536, 16)
    streamWriteBool(streamId, self.success == true)
    streamWriteString(streamId, tostring(self.message or ""))
end

function GoldenHoofTransferResultEvent:run(connection)
    if not connection:getIsServer() then
        return
    end
    DerwenFieldGrazing:onNetworkTransferResult(self.requestId, self.success, self.message)
end

GoldenHoofSessionStartEvent = {}
local GoldenHoofSessionStartEvent_mt = Class(GoldenHoofSessionStartEvent, Event)
InitEventClass(GoldenHoofSessionStartEvent, "GoldenHoofSessionStartEvent")

function GoldenHoofSessionStartEvent.emptyNew()
    return Event.new(GoldenHoofSessionStartEvent_mt)
end

function GoldenHoofSessionStartEvent.new(session)
    local self = GoldenHoofSessionStartEvent.emptyNew()
    self.fieldId = tonumber(session.fieldId) or 0
    self.farmId = tonumber(session.farmId) or 0
    self.sheepCount = tonumber(session.sheepCount) or 0
    self.areaHa = tonumber(session.areaHa) or 0
    self.originX = tonumber(session.originX) or 0
    self.originY = tonumber(session.originY) or 0
    self.originZ = tonumber(session.originZ) or 0
    self.searchRadius = tonumber(session.searchRadius) or 75
    self.fruitTypeIndex = tonumber(session.fruitTypeIndex) or 0
    self.fruitName = tostring(session.fruitName or "")
    self.growthState = tonumber(session.growthState) or 0
    self.grazingMode = tostring(session.grazingMode or "")
    self.feedLitresPerHa = tonumber(session.feedLitresPerHa) or 0
    self.totalFeedLitres = tonumber(session.totalFeedLitres) or 0
    self.remainingFeedLitres = tonumber(session.remainingFeedLitres) or 0
    self.feedPercent = tonumber(session.feedPercent) or 0
    self.spwProfileId = tostring(session.spwProfileId or "")
    self.spwCondition = tonumber(session.spwCondition) or -1
    self.spwWetness = tonumber(session.spwWetness) or -1
    self.spwPoaching = tonumber(session.spwPoaching) or -1
    self.spwWelfare = tonumber(session.spwWelfare) or -1
    self.spwCapacityFactor = tonumber(session.spwCapacityFactor) or 1
    self.sourceTrailerName = tostring(session.sourceTrailerName or "")
    self.compartmentText = DerwenGrazingBoundary.encode(session.compartment)
    self.fenceLineText = DerwenGrazingBoundary.encode(session.fenceLine)
    self.clusterSnapshots = makeClusterNetworkSnapshots(session.storedClusters)
    return self
end

function GoldenHoofSessionStartEvent:readStream(streamId, connection)
    self.fieldId = streamReadInt32(streamId)
    self.farmId = streamReadUIntN(streamId, FarmManager ~= nil and FarmManager.FARM_ID_SEND_NUM_BITS or 8)
    self.sheepCount = streamReadUIntN(streamId, 16)
    self.areaHa = streamReadFloat32(streamId)
    self.originX = streamReadFloat32(streamId)
    self.originY = streamReadFloat32(streamId)
    self.originZ = streamReadFloat32(streamId)
    self.searchRadius = streamReadFloat32(streamId)
    self.fruitTypeIndex = streamReadUIntN(streamId, 16)
    self.fruitName = streamReadString(streamId)
    self.growthState = streamReadUIntN(streamId, 16)
    self.grazingMode = streamReadString(streamId)
    self.feedLitresPerHa = streamReadFloat32(streamId)
    self.totalFeedLitres = streamReadFloat32(streamId)
    self.remainingFeedLitres = streamReadFloat32(streamId)
    self.feedPercent = streamReadFloat32(streamId)
    self.spwProfileId = streamReadString(streamId)
    self.spwCondition = streamReadFloat32(streamId)
    self.spwWetness = streamReadFloat32(streamId)
    self.spwPoaching = streamReadFloat32(streamId)
    self.spwWelfare = streamReadFloat32(streamId)
    self.spwCapacityFactor = streamReadFloat32(streamId)
    self.sourceTrailerName = streamReadString(streamId)
    self.compartmentText = streamReadString(streamId)
    self.fenceLineText = streamReadString(streamId)
    self.clusterSnapshots = {}
    local count = streamReadUIntN(streamId, 16)
    for index = 1, count do
        self.clusterSnapshots[index] = readClusterSnapshot(streamId)
    end
    self:run(connection)
end

function GoldenHoofSessionStartEvent:writeStream(streamId, connection)
    streamWriteInt32(streamId, math.floor(self.fieldId or 0))
    streamWriteUIntN(streamId, math.max(0, math.floor(self.farmId or 0)), FarmManager ~= nil and FarmManager.FARM_ID_SEND_NUM_BITS or 8)
    streamWriteUIntN(streamId, math.max(0, math.min(65535, math.floor(self.sheepCount or 0))), 16)
    streamWriteFloat32(streamId, self.areaHa or 0)
    streamWriteFloat32(streamId, self.originX or 0)
    streamWriteFloat32(streamId, self.originY or 0)
    streamWriteFloat32(streamId, self.originZ or 0)
    streamWriteFloat32(streamId, self.searchRadius or 75)
    streamWriteUIntN(streamId, math.max(0, math.floor(self.fruitTypeIndex or 0)), 16)
    streamWriteString(streamId, self.fruitName or "")
    streamWriteUIntN(streamId, math.max(0, math.floor(self.growthState or 0)), 16)
    streamWriteString(streamId, self.grazingMode or "")
    streamWriteFloat32(streamId, self.feedLitresPerHa or 0)
    streamWriteFloat32(streamId, self.totalFeedLitres or 0)
    streamWriteFloat32(streamId, self.remainingFeedLitres or 0)
    streamWriteFloat32(streamId, self.feedPercent or 0)
    streamWriteString(streamId, self.spwProfileId or "")
    streamWriteFloat32(streamId, self.spwCondition or -1)
    streamWriteFloat32(streamId, self.spwWetness or -1)
    streamWriteFloat32(streamId, self.spwPoaching or -1)
    streamWriteFloat32(streamId, self.spwWelfare or -1)
    streamWriteFloat32(streamId, self.spwCapacityFactor or 1)
    streamWriteString(streamId, self.sourceTrailerName or "")
    streamWriteString(streamId, self.compartmentText or "")
    streamWriteString(streamId, self.fenceLineText or "")
    local snapshots = self.clusterSnapshots or {}
    streamWriteUIntN(streamId, math.min(65535, #snapshots), 16)
    for index = 1, math.min(65535, #snapshots) do
        writeClusterSnapshot(streamId, snapshots[index])
    end
end

function GoldenHoofSessionStartEvent:run(connection)
    if not connection:getIsServer() then
        return
    end
    DerwenFieldGrazing:applyNetworkSessionStart(self)
end

GoldenHoofSessionStopEvent = {}
local GoldenHoofSessionStopEvent_mt = Class(GoldenHoofSessionStopEvent, Event)
InitEventClass(GoldenHoofSessionStopEvent, "GoldenHoofSessionStopEvent")

function GoldenHoofSessionStopEvent.emptyNew()
    return Event.new(GoldenHoofSessionStopEvent_mt)
end

function GoldenHoofSessionStopEvent.new(fieldId)
    local self = GoldenHoofSessionStopEvent.emptyNew()
    self.fieldId = tonumber(fieldId) or 0
    return self
end

function GoldenHoofSessionStopEvent:readStream(streamId, connection)
    self.fieldId = streamReadInt32(streamId)
    self:run(connection)
end

function GoldenHoofSessionStopEvent:writeStream(streamId, connection)
    streamWriteInt32(streamId, math.floor(self.fieldId or 0))
end

function GoldenHoofSessionStopEvent:run(connection)
    if connection:getIsServer() then
        DerwenFieldGrazing:applyNetworkSessionStop(self.fieldId)
    end
end

GoldenHoofSessionStateEvent = {}
local GoldenHoofSessionStateEvent_mt = Class(GoldenHoofSessionStateEvent, Event)
InitEventClass(GoldenHoofSessionStateEvent, "GoldenHoofSessionStateEvent")

function GoldenHoofSessionStateEvent.emptyNew()
    return Event.new(GoldenHoofSessionStateEvent_mt)
end

function GoldenHoofSessionStateEvent.new(session)
    local self = GoldenHoofSessionStateEvent.emptyNew()
    self.fieldId = tonumber(session.fieldId) or 0
    self.remainingFeedLitres = tonumber(session.remainingFeedLitres) or 0
    self.feedPercent = tonumber(session.feedPercent) or 0
    self.totalConsumedLitres = tonumber(session.totalConsumedLitres) or 0
    self.spwCondition = tonumber(session.spwCondition) or -1
    self.spwWetness = tonumber(session.spwWetness) or -1
    self.spwPoaching = tonumber(session.spwPoaching) or -1
    self.spwWelfare = tonumber(session.spwWelfare) or -1
    self.spwCapacityFactor = tonumber(session.spwCapacityFactor) or 1
    return self
end

function GoldenHoofSessionStateEvent:readStream(streamId, connection)
    self.fieldId = streamReadInt32(streamId)
    self.remainingFeedLitres = streamReadFloat32(streamId)
    self.feedPercent = streamReadFloat32(streamId)
    self.totalConsumedLitres = streamReadFloat32(streamId)
    self.spwCondition = streamReadFloat32(streamId)
    self.spwWetness = streamReadFloat32(streamId)
    self.spwPoaching = streamReadFloat32(streamId)
    self.spwWelfare = streamReadFloat32(streamId)
    self.spwCapacityFactor = streamReadFloat32(streamId)
    self:run(connection)
end

function GoldenHoofSessionStateEvent:writeStream(streamId, connection)
    streamWriteInt32(streamId, math.floor(self.fieldId or 0))
    streamWriteFloat32(streamId, self.remainingFeedLitres or 0)
    streamWriteFloat32(streamId, self.feedPercent or 0)
    streamWriteFloat32(streamId, self.totalConsumedLitres or 0)
    streamWriteFloat32(streamId, self.spwCondition or -1)
    streamWriteFloat32(streamId, self.spwWetness or -1)
    streamWriteFloat32(streamId, self.spwPoaching or -1)
    streamWriteFloat32(streamId, self.spwWelfare or -1)
    streamWriteFloat32(streamId, self.spwCapacityFactor or 1)
end

function GoldenHoofSessionStateEvent:run(connection)
    if not connection:getIsServer() then
        return
    end
    local session = DerwenFieldGrazing.sessions[self.fieldId]
    if session ~= nil then
        session.remainingFeedLitres = self.remainingFeedLitres
        session.feedPercent = self.feedPercent
        session.totalConsumedLitres = self.totalConsumedLitres
        session.spwCondition = self.spwCondition
        session.spwWetness = self.spwWetness
        session.spwPoaching = self.spwPoaching
        session.spwWelfare = self.spwWelfare
        session.spwCapacityFactor = self.spwCapacityFactor
    end
end

GoldenHoofSessionSyncRequestEvent = {}
local GoldenHoofSessionSyncRequestEvent_mt = Class(GoldenHoofSessionSyncRequestEvent, Event)
InitEventClass(GoldenHoofSessionSyncRequestEvent, "GoldenHoofSessionSyncRequestEvent")

function GoldenHoofSessionSyncRequestEvent.emptyNew()
    return Event.new(GoldenHoofSessionSyncRequestEvent_mt)
end

function GoldenHoofSessionSyncRequestEvent.new()
    return GoldenHoofSessionSyncRequestEvent.emptyNew()
end

function GoldenHoofSessionSyncRequestEvent:readStream(streamId, connection)
    self:run(connection)
end

function GoldenHoofSessionSyncRequestEvent:writeStream(streamId, connection)
end

function GoldenHoofSessionSyncRequestEvent:run(connection)
    if connection:getIsServer() then
        return
    end
    DerwenFieldGrazing:sendSessionsToConnection(connection)
end

local function getTrailerCapacityInfo(vehicle, animalTypeOverride)
    local current = 0
    local max = nil

    if vehicle ~= nil and vehicle.getNumOfAnimals ~= nil then
        local ok, result = pcall(vehicle.getNumOfAnimals, vehicle)
        if ok and result ~= nil then current = tonumber(result) or 0 end
    end

    if vehicle ~= nil and vehicle.getMaxNumOfAnimals ~= nil then
        local animalTypesToTry = {}

        if animalTypeOverride ~= nil then
            table.insert(animalTypesToTry, animalTypeOverride)
        end

        if vehicle.getCurrentAnimalType ~= nil then
            local okType, animalType = pcall(vehicle.getCurrentAnimalType, vehicle)
            if okType and animalType ~= nil then
                table.insert(animalTypesToTry, animalType)
            end
        end

        for _, animalType in ipairs(animalTypesToTry) do
            local okMax, result = pcall(vehicle.getMaxNumOfAnimals, vehicle, animalType)
            if okMax and result ~= nil then
                local numeric = tonumber(result)
                if numeric ~= nil and numeric > 0 then
                    max = numeric
                    break
                end
            end
        end
    end

    return current, max
end

local function getLivestockTrailerCandidates(quiet)
    local vehicle, vehicleSource = getCurrentVehicleSafe()
    local vehicles = {}
    local seen = {}

    if vehicle ~= nil then
        if not quiet then
            dbg("Trailer candidate search starting from %s", tostring(vehicleSource))
        end
        addVehicleAndAttached(vehicles, seen, vehicle, 4)
    else
        if not quiet then
            logWarning("No controlled vehicle reference found. Falling back to nearby vehicle scan around the player.")
        end
    end

    addNearbyVehicles(vehicles, seen, 35)

    local trailers = {}
    for _, v in ipairs(vehicles) do
        local info = getAnimalTrailerDebug(v)
        if info ~= nil then
            table.insert(trailers, v)
        end
    end

    return trailers, vehicles
end

local function getFirstLoadedLivestockTrailer(quiet)
    local trailers = getLivestockTrailerCandidates(quiet)
    for _, trailer in ipairs(trailers) do
        local clusters = getClustersFromTrailer(trailer)
        if clusters ~= nil and #clusters > 0 then
            return trailer, clusters
        end
    end
    return nil, nil
end

local function getFirstLivestockTrailerNearPlayer(quiet)
    local trailers = getLivestockTrailerCandidates(quiet)
    return trailers[1]
end


local function resolveRequestFarmId(connection, requestedFarmId)
    if connection ~= nil and g_currentMission ~= nil and g_currentMission.userManager ~= nil and g_farmManager ~= nil then
        local okUser, userId = pcall(g_currentMission.userManager.getUserIdByConnection, g_currentMission.userManager, connection)
        if okUser and userId ~= nil then
            local okFarm, farm = pcall(g_farmManager.getFarmByUserId, g_farmManager, userId)
            if okFarm and farm ~= nil and farm.farmId ~= nil then
                return tonumber(farm.farmId) or 0
            end
        end
    end

    if connection ~= nil then
        if type(connection.getFarmId) == "function" then
            local ok, farmId = pcall(connection.getFarmId, connection)
            if ok and farmId ~= nil then
                return tonumber(farmId) or 0
            end
        end
        if connection.farmId ~= nil then
            return tonumber(connection.farmId) or 0
        end

        -- Never trust a farm id supplied by a remote client when the
        -- authoritative connection could not be resolved.
        return 0
    end

    -- Local host/single-player requests do not have a remote connection.
    return tonumber(requestedFarmId) or 0
end

local function getVehicleOwnerFarmId(vehicle)
    if vehicle ~= nil and type(vehicle.getOwnerFarmId) == "function" then
        local ok, farmId = pcall(vehicle.getOwnerFarmId, vehicle)
        if ok then
            return tonumber(farmId)
        end
    end
    return vehicle ~= nil and tonumber(vehicle.ownerFarmId) or nil
end

local function clusterListContains(clusters, target)
    for _, cluster in ipairs(clusters or {}) do
        if cluster == target then
            return true
        end
        if cluster ~= nil and target ~= nil and cluster.id ~= nil and target.id ~= nil and tostring(cluster.id) == tostring(target.id) then
            return true
        end
    end
    return false
end

function DerwenFieldGrazing:onNetworkTransferResult(requestId, success, message)
    if self.transferRequestPending and tonumber(requestId) == tonumber(self.pendingTransferRequestId) then
        self.transferRequestPending = false
        self.transferRequestTimer = 0
        self.pendingTransferRequestId = nil
    end

    if success then
        showInfoMessage(message)
    else
        logWarning("Multiplayer transfer rejected: %s", tostring(message))
        showWarningMessage("Golden Hoof: " .. tostring(message))
    end
end

function DerwenFieldGrazing:applyNetworkSessionStart(event)
    local fieldId = tonumber(event.fieldId)
    if fieldId == nil or fieldId == 0 then
        return
    end

    local existing = self.sessions[fieldId]
    if existing ~= nil then
        deleteVisualSheep(existing)
    end

    local clusters = {}
    for index, snapshot in ipairs(event.clusterSnapshots or {}) do
        clusters[index] = makeNetworkClusterProxy(snapshot, index)
    end

    local session = {
        fieldId = fieldId,
        farmId = tonumber(event.farmId) or 0,
        sheepCount = tonumber(event.sheepCount) or getAnimalCountFromClusters(clusters),
        areaHa = tonumber(event.areaHa) or 0,
        originX = tonumber(event.originX) or 0,
        originY = tonumber(event.originY) or 0,
        originZ = tonumber(event.originZ) or 0,
        searchRadius = tonumber(event.searchRadius) or 75,
        compartment = DerwenGrazingBoundary.decode(event.compartmentText),
        fenceLine = DerwenGrazingBoundary.decode(event.fenceLineText),
        fruitTypeIndex = tonumber(event.fruitTypeIndex) or 0,
        fruitName = event.fruitName,
        growthState = tonumber(event.growthState) or 0,
        grazingMode = event.grazingMode,
        feedLitresPerHa = tonumber(event.feedLitresPerHa) or 0,
        totalFeedLitres = tonumber(event.totalFeedLitres) or 0,
        remainingFeedLitres = tonumber(event.remainingFeedLitres) or 0,
        feedPercent = tonumber(event.feedPercent) or 0,
        spwProfileId = tostring(event.spwProfileId or ""),
        spwCondition = tonumber(event.spwCondition) or -1,
        spwWetness = tonumber(event.spwWetness) or -1,
        spwPoaching = tonumber(event.spwPoaching) or -1,
        spwWelfare = tonumber(event.spwWelfare) or -1,
        spwCapacityFactor = tonumber(event.spwCapacityFactor) or 1,
        totalConsumedLitres = 0,
        lastGrazingGameTime = getGoldenHoofGameTime(),
        lastGrazingMissionTime = getSafeMissionTime(),
        grazeTimer = 0,
        elapsedMs = 0,
        damagePatches = 0,
        weedPatches = 0,
        grazingBenefitProgress = 0,
        storedClusters = clusters,
        clusterCount = #clusters,
        sourceTrailer = nil,
        sourceTrailerName = event.sourceTrailerName,
        isNetworkReplica = true,
        containsRLRMAnimals = false
    }

    session.containsRLRMAnimals = sessionContainsRLRMAnimals(session)
    if clusters[1] ~= nil then
        session.storedAnimalType = getAnimalTypeFromCluster(clusters[1])
    end

    self.sessions[fieldId] = session
    if g_client ~= nil then
        spawnVisualSheep(session, clusters[1])
    end
    logInfo("Multiplayer session received: field=%s sheep=%d clusters=%d", tostring(fieldId), session.sheepCount or 0, #clusters)
end

function DerwenFieldGrazing:applyNetworkSessionStop(fieldId)
    fieldId = tonumber(fieldId)
    local session = fieldId ~= nil and self.sessions[fieldId] or nil
    if session ~= nil then
        deleteVisualSheep(session)
        self.sessions[fieldId] = nil
        logInfo("Multiplayer session cleared: field=%s", tostring(fieldId))
    end
end

function DerwenFieldGrazing:broadcastSessionStart(session)
    if g_server ~= nil and session ~= nil then
        g_server:broadcastEvent(GoldenHoofSessionStartEvent.new(session), false)
    end
end

function DerwenFieldGrazing:broadcastSessionStop(fieldId, trailer)
    if g_server ~= nil then
        g_server:broadcastEvent(GoldenHoofSessionStopEvent.new(fieldId), false)
    end
end

function DerwenFieldGrazing:broadcastSessionState(session)
    if g_server ~= nil and session ~= nil then
        g_server:broadcastEvent(GoldenHoofSessionStateEvent.new(session), false)
    end
end

function DerwenFieldGrazing:sendSessionsToConnection(connection)
    if g_server == nil or connection == nil then
        return
    end
    GoldenHoofStripGrazing.sync(connection)
    local count = 0
    for _, session in pairs(self.sessions or {}) do
        if session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 then
            connection:sendEvent(GoldenHoofSessionStartEvent.new(session))
            count = count + 1
        end
    end
    dbg("Sent %d active Golden Hoof session(s) to joining client", count)
end

function DerwenFieldGrazing:requestTransfer(mode, trailer)
    if trailer == nil then
        return false, "No livestock trailer found"
    end
    if self.transferRequestPending then
        return false, "A livestock transfer is already pending"
    end

    local farmId = getCurrentFarmId() or 0
    self.nextTransferRequestId = ((tonumber(self.nextTransferRequestId) or 0) + 1) % 65536
    local requestId = self.nextTransferRequestId

    if g_server ~= nil then
        local success, message = self:handleTransferRequest(trailer, mode, farmId, nil)
        self:onNetworkTransferResult(requestId, success, message)
        return success, message
    end

    if g_client == nil or g_client.getServerConnection == nil then
        return false, "No multiplayer server connection"
    end

    self.transferRequestPending = true
    self.transferRequestTimer = 0
    self.pendingTransferRequestId = requestId
    g_client:getServerConnection():sendEvent(GoldenHoofTransferRequestEvent.new(trailer, mode, farmId, requestId))
    return true, "Transfer request sent to server"
end

function DerwenFieldGrazing:handleTransferRequest(trailer, mode, requestedFarmId, connection)
    if g_server == nil then
        return false, "Only the server may transfer livestock"
    end
    if trailer == nil or trailer.rootNode == nil or trailer.rootNode == 0 then
        return false, "The livestock trailer is no longer available"
    end
    if trailer.getIsSynchronized ~= nil and not trailer:getIsSynchronized() then
        return false, "The livestock trailer is not synchronized"
    end
    if self.serverTransferLocks[trailer] then
        return false, "This livestock trailer is already being transferred"
    end

    local farmId = resolveRequestFarmId(connection, requestedFarmId)
    if farmId == nil or farmId <= 0 then
        return false, "The server could not resolve the requesting player's farm"
    end

    local trailerOwnerFarmId = getVehicleOwnerFarmId(trailer)
    if trailerOwnerFarmId ~= nil and trailerOwnerFarmId > 0 and farmId > 0 and trailerOwnerFarmId ~= farmId then
        return false, "You do not own this livestock trailer"
    end

    self.serverTransferLocks[trailer] = true
    local ok, success, message = pcall(function()
        if mode == "load" then
            return self:performServerLoad(trailer, farmId)
        end
        return self:performServerUnload(trailer, farmId)
    end)
    self.serverTransferLocks[trailer] = nil

    if not ok then
        logWarning("Server livestock transfer failed unexpectedly: %s", tostring(success))
        return false, "The server could not complete the livestock transfer"
    end
    return success == true, tostring(message or "Livestock transfer finished")
end

function DerwenFieldGrazing:performServerUnload(trailer, farmId)
    local clusters, clusterSystem = getClustersFromTrailer(trailer)
    if clusters == nil or #clusters == 0 then
        return false, "The livestock trailer contains no animals"
    end
    if clusterSystem == nil or clusterSystem.addPendingRemoveCluster == nil or clusterSystem.updateNow == nil then
        return false, "The trailer has no compatible server animal-cluster system"
    end

    local x, _, z = getWorldTranslation(trailer.rootNode)
    local field = getFieldObjectAtWorldPosition(x, z)
    local fieldId = getFieldId(field)
    if fieldId == nil then
        return false, "The livestock trailer is not inside a detected field"
    end
    local session = self.sessions[fieldId]
    if session ~= nil and tonumber(session.farmId) ~= nil and tonumber(session.farmId) > 0 and farmId > 0 and tonumber(session.farmId) ~= farmId then
        return false, "This grazing flock belongs to another farm"
    end

    local owned = isOwnedByFarm(x, z, farmId)
    if not owned then
        return false, string.format("Field %s is not owned or tenanted by your farm", tostring(fieldId))
    end

    local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(x, z)
    local allowed, reason = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
    if not allowed then
        return false, reason
    end

    local compartment, boundaryReason = GoldenHoofStripGrazing.resolve(fieldId, x, z, fruitName, farmId)
    if compartment == nil then return false, boundaryReason end
    if not GoldenHoofStripGrazing.checkAnimals(clusters, fruitName) then return false, "Only sheep can graze oilseed radish." end

    local animalCount = getAnimalCountFromClusters(clusters)
    if animalCount <= 0 then
        return false, "The trailer animals could not be counted"
    end

    local storedAnimalType = nil
    if trailer.getCurrentAnimalType ~= nil then
        local okType, animalType = pcall(trailer.getCurrentAnimalType, trailer)
        if okType then
            storedAnimalType = animalType
        end
    end

    local transferClusters = {}
    for _, cluster in ipairs(clusters) do
        transferClusters[#transferClusters + 1] = cluster
    end

    local queued = true
    local queuedCount = 0
    for _, cluster in ipairs(transferClusters) do
        local okQueue = pcall(clusterSystem.addPendingRemoveCluster, clusterSystem, cluster)
        if not okQueue then
            queued = false
            break
        end
        queuedCount = queuedCount + 1
    end

    local updated = queuedCount == 0
    if queuedCount > 0 then
        updated = pcall(clusterSystem.updateNow, clusterSystem)
    end

    local remainingClusters = getClustersFromTrailer(trailer)
    local remainingAnimals = getAnimalCountFromClusters(remainingClusters)
    if not queued or not updated or remainingAnimals > 0 then
        if clusterSystem.addPendingAddCluster ~= nil then
            for _, cluster in ipairs(transferClusters) do
                if not clusterListContains(remainingClusters, cluster) then
                    pcall(clusterSystem.addPendingAddCluster, clusterSystem, cluster)
                end
            end
            pcall(clusterSystem.updateNow, clusterSystem)
        end
        return false, "The server could not empty the livestock trailer safely"
    end

    local created = false
    if session == nil then
        local okCreate, result = self:createSession(field, x, z, animalCount, false, farmId)
        if not okCreate then
            if clusterSystem.addPendingAddCluster ~= nil then
                for _, cluster in ipairs(transferClusters) do
                    pcall(clusterSystem.addPendingAddCluster, clusterSystem, cluster)
                end
                pcall(clusterSystem.updateNow, clusterSystem)
            end
            return false, tostring(result or "The grazing session could not be created")
        end
        session = result
        created = true
    end

    session.storedClusters = session.storedClusters or {}
    for _, cluster in ipairs(transferClusters) do
        session.storedClusters[#session.storedClusters + 1] = cluster
    end
    session.clusterCount = #session.storedClusters
    session.sheepCount = getAnimalCountFromClusters(session.storedClusters)
    session.stockingDensity = session.sheepCount / math.max(0.01, tonumber(session.areaHa) or 1)
    session.sourceTrailer = trailer
    session.sourceTrailerName = trailer.getName ~= nil and trailer:getName() or tostring(trailer.xmlFilename or trailer.configFileName or trailer)
    session.storedAnimalType = storedAnimalType or session.storedAnimalType
    session.containsRLRMAnimals = sessionContainsRLRMAnimals(session)
    ghSyncPastureWelfareSession(session, true)

    if g_client ~= nil then
        deleteVisualSheep(session)
        spawnVisualSheep(session, session.storedClusters[1])
    end
    self:broadcastSessionStart(session)
    local totalAnimals = tonumber(session.sheepCount) or animalCount
    logInfo("Server-authoritative unload complete: trailer='%s' field=%s addedAnimals=%d addedClusters=%d totalAnimals=%d totalClusters=%d",
        tostring(session.sourceTrailerName), tostring(fieldId), animalCount, #transferClusters, totalAnimals, #session.storedClusters)
    if created then
        return true, string.format("%d sheep are now grazing field %s", totalAnimals, tostring(fieldId))
    end
    return true, string.format("Added %d sheep to field %s; %d sheep now grazing", animalCount, tostring(fieldId), totalAnimals)
end

function DerwenFieldGrazing:performServerLoad(trailer, farmId)
    local x, _, z = getWorldTranslation(trailer.rootNode)
    local field = getFieldObjectAtWorldPosition(x, z)
    local fieldId = getFieldId(field)
    if fieldId == nil then
        return false, "The livestock trailer is not inside a detected field"
    end

    local session = self.sessions[fieldId]
    if session == nil or session.storedClusters == nil or #session.storedClusters == 0 then
        return false, string.format("Field %s has no stored grazing animals", tostring(fieldId))
    end
    if tonumber(session.farmId) ~= nil and tonumber(session.farmId) > 0 and farmId > 0 and tonumber(session.farmId) ~= farmId then
        return false, "This grazing flock belongs to another farm"
    end

    local current, max = getTrailerCapacityInfo(trailer, session.storedAnimalType)
    local totalAnimals = getAnimalCountFromClusters(session.storedClusters)
    local freeCapacity = max ~= nil and math.max(0, max - current) or totalAnimals
    if freeCapacity <= 0 then return false, "The livestock trailer has no free animal capacity" end

    local function setClusterCount(cluster, targetCount)
        if cluster == nil then return false end
        targetCount = math.max(0, math.floor(tonumber(targetCount) or 0))
        local currentCount = getClusterAnimalCount(cluster)
        if type(cluster.changeNumAnimals) == "function" then
            local ok = pcall(cluster.changeNumAnimals, cluster, targetCount - currentCount)
            return ok and getClusterAnimalCount(cluster) == targetCount
        end
        cluster.numAnimals = targetCount
        return getClusterAnimalCount(cluster) == targetCount
    end

    local transferClusters = {}
    local fullTransferSet = {}
    local splitSnapshots = {}
    local selectedAnimals = 0
    local capacityLeft = freeCapacity

    for _, cluster in ipairs(session.storedClusters) do
        if capacityLeft <= 0 then break end
        local clusterAnimals = getClusterAnimalCount(cluster)
        if clusterAnimals > 0 and clusterAnimals <= capacityLeft then
            transferClusters[#transferClusters + 1] = cluster
            fullTransferSet[cluster] = true
            selectedAnimals = selectedAnimals + clusterAnimals
            capacityLeft = capacityLeft - clusterAnimals
        elseif clusterAnimals > capacityLeft and capacityLeft > 0 and type(cluster.clone) == "function" then
            local okClone, splitCluster = pcall(cluster.clone, cluster)
            if okClone and splitCluster ~= nil and setClusterCount(splitCluster, capacityLeft) then
                local originalCount = clusterAnimals
                if setClusterCount(cluster, originalCount - capacityLeft) then
                    splitSnapshots[#splitSnapshots + 1] = {cluster = cluster, count = originalCount}
                    transferClusters[#transferClusters + 1] = splitCluster
                    selectedAnimals = selectedAnimals + capacityLeft
                    capacityLeft = 0
                else
                    setClusterCount(cluster, originalCount)
                end
            end
        end
    end

    if selectedAnimals <= 0 or #transferClusters == 0 then
        return false, "The grazing animal clusters could not be fitted into the trailer's free capacity"
    end

    local beforeClusters, clusterSystem = getClustersFromTrailer(trailer)
    if clusterSystem == nil or clusterSystem.addPendingAddCluster == nil or clusterSystem.updateNow == nil then
        for _, snapshot in ipairs(splitSnapshots) do setClusterCount(snapshot.cluster, snapshot.count) end
        return false, "The trailer has no compatible server animal-cluster system"
    end
    local beforeCount = getAnimalCountFromClusters(beforeClusters)
    local queued = true
    local queuedCount = 0
    for _, cluster in ipairs(transferClusters) do
        local okQueue = pcall(clusterSystem.addPendingAddCluster, clusterSystem, cluster)
        if not okQueue then
            queued = false
            break
        end
        queuedCount = queuedCount + 1
    end

    local updated = queuedCount == 0 or pcall(clusterSystem.updateNow, clusterSystem)
    local afterClusters = getClustersFromTrailer(trailer)
    local afterCount = getAnimalCountFromClusters(afterClusters)
    if not queued or not updated or afterCount < beforeCount + selectedAnimals then
        if clusterSystem.addPendingRemoveCluster ~= nil then
            for _, cluster in ipairs(transferClusters) do
                if clusterListContains(afterClusters, cluster) and not clusterListContains(beforeClusters, cluster) then
                    pcall(clusterSystem.addPendingRemoveCluster, clusterSystem, cluster)
                end
            end
            pcall(clusterSystem.updateNow, clusterSystem)
        end
        for _, snapshot in ipairs(splitSnapshots) do setClusterCount(snapshot.cluster, snapshot.count) end
        return false, "The server could not reload the grazing animals safely"
    end

    local remaining = {}
    for _, cluster in ipairs(session.storedClusters) do
        if not fullTransferSet[cluster] and getClusterAnimalCount(cluster) > 0 then remaining[#remaining + 1] = cluster end
    end
    session.storedClusters = remaining
    session.clusterCount = #remaining
    session.sheepCount = getAnimalCountFromClusters(remaining)
    session.stockingDensity = session.sheepCount / math.max(0.01, tonumber(session.areaHa) or 1)
    session.containsRLRMAnimals = sessionContainsRLRMAnimals(session)

    if #remaining == 0 or session.sheepCount <= 0 then
        ghEndPastureWelfareSession(session)
        deleteVisualSheep(session)
        self.sessions[fieldId] = nil
        self:broadcastSessionStop(fieldId, trailer)
        logInfo("Server-authoritative reload complete: field=%s loadedAnimals=%d remainingAnimals=0 clusters=%d trailer='%s'", tostring(fieldId),
            selectedAnimals, #transferClusters, tostring(trailer.getName ~= nil and trailer:getName() or trailer.xmlFilename))
        return true, string.format("%d sheep loaded back from field %s", selectedAnimals, tostring(fieldId))
    end

    deleteVisualSheep(session)
    ghSyncPastureWelfareSession(session, true)
    if g_client ~= nil then spawnVisualSheep(session, session.storedClusters[1]) end
    self:broadcastSessionStart(session)
    logInfo("Server-authoritative partial reload complete: field=%s loadedAnimals=%d remainingAnimals=%d remainingClusters=%d trailer='%s'",
        tostring(fieldId), selectedAnimals, session.sheepCount, #session.storedClusters, tostring(trailer.getName ~= nil and trailer:getName() or trailer.xmlFilename))
    return true, string.format("%d sheep loaded from field %s; %d remain grazing", selectedAnimals, tostring(fieldId), session.sheepCount)
end

function DerwenFieldGrazing:consoleCommandWhyNot()
    -- This method must be declared after the local trailer helpers. Declaring
    -- it earlier resolves those names as missing globals in the mod sandbox.
    if self.transferRequestPending then
        logInfo("Golden Hoof check: awaiting a livestock transfer response from the server.")
        return "Transfer request pending"
    end
    local trailer = getFirstLivestockTrailerNearPlayer(true)
    local x, y, z, source = nil, nil, nil, "player"

    if trailer ~= nil and trailer.rootNode ~= nil and trailer.rootNode ~= 0 then
        x, y, z = getWorldTranslation(trailer.rootNode)
        source = "nearest livestock trailer"
    else
        x, y, z, source = getPlayerOrVehiclePosition()
    end

    if x == nil or z == nil then
        logInfo("Golden Hoof check: no player or trailer position found.")
        return "No position"
    end

    local field = getFieldObjectAtWorldPosition(x, z)
    local fieldId = getFieldId(field)
    if fieldId == nil then
        logInfo("Golden Hoof check: no field found under %s position.", tostring(source))
        return "No field"
    end

    local owned, ownerFarmId, currentFarmId = isOwnedByCurrentFarm(x, z)
    local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(x, z)
    local period = getCurrentSeasonPeriod()
    local session = self.sessions[fieldId]

    logInfo("Golden Hoof check: source=%s field=%s owned=%s ownerFarmId=%s currentFarmId=%s crop=%s(%s) growth=%s period=%s", tostring(source),
        tostring(fieldId), tostring(owned), tostring(ownerFarmId), tostring(currentFarmId), tostring(fruitName), tostring(fruitTypeIndex), tostring(growthState), tostring(period))

    local clusters = trailer ~= nil and getClustersFromTrailer(trailer) or nil
    local trailerCount = getAnimalCountFromClusters(clusters)
    logInfo("Golden Hoof check: trailerAnimals=%d growthName=%s temporaryFence=%s", trailerCount, tostring(getGrowthStateName(fruitTypeIndex,
        growthState)), tostring(GoldenHoofStripGrazing.boundaries[fieldId]~=nil))

    if trailerCount==0 and session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 then
        if trailer ~= nil then
            logInfo("Golden Hoof check: load-back should be available. This field has %d sheep stored in an active grazing session.", tonumber(session.sheepCount) or 0)
        else
            logInfo("Golden Hoof check: this field has %d sheep stored in an active grazing session, but no compatible livestock trailer was found nearby.", tonumber(session.sheepCount) or 0)
        end
        return "Load-back available"
    end

    if trailer == nil then
        logInfo("Golden Hoof check: no compatible livestock trailer found nearby.")
        return "No livestock trailer"
    end

    if clusters == nil or #clusters == 0 or getAnimalCountFromClusters(clusters) <= 0 then
        logInfo("Golden Hoof check: livestock trailer found, but it has no sheep loaded.")
        return "Trailer empty"
    end

    if not owned then
        logInfo("Golden Hoof check: unload is blocked because field %s is not owned or tenanted by the current farm.", tostring(fieldId))
        return "Field not owned/tenanted"
    end

    local allowed, reason = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
    if not allowed then
        logInfo("Golden Hoof check: unload is blocked. %s", tostring(reason))
        return tostring(reason)
    end

    local compartment, boundaryReason = GoldenHoofStripGrazing.resolve(fieldId, x, z, fruitName, currentFarmId)
    if compartment == nil then
        logInfo("Golden Hoof check: unload is blocked. %s",tostring(boundaryReason))
        return tostring(boundaryReason)
    end
    if not GoldenHoofStripGrazing.checkAnimals(clusters, fruitName) then
        logInfo("Golden Hoof check: unload is blocked. Only sheep can graze oilseed radish.")
        return "Only sheep can graze oilseed radish."
    end
    logInfo("Golden Hoof check: unload should be available here.")
    return "Unload available"
end


function DerwenFieldGrazing:getCurrentActionState()
    if self.transferRequestPending then
        return nil, nil, nil
    end
    local trailer = getFirstLivestockTrailerNearPlayer(true)
    if trailer == nil or trailer.rootNode == nil or trailer.rootNode == 0 then
        return nil, nil, nil
    end

    local x, _, z = getWorldTranslation(trailer.rootNode)
    local field = getFieldObjectAtWorldPosition(x, z)
    local fieldId = getFieldId(field)
    if fieldId == nil then
        return nil, nil, nil
    end

    local session = self.sessions[fieldId]
    local clusters = getClustersFromTrailer(trailer)
    local trailerAnimalCount = clusters ~= nil and getAnimalCountFromClusters(clusters) or 0

    -- Prefer unloading whenever the trailer contains animals, including when
    -- this field already has a grazing flock. Empty trailers retain the load-
    -- back action for the existing session.
    if trailerAnimalCount > 0 then
        local owned = isOwnedByCurrentFarm(x, z)
        if owned then
            local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(x, z)
            local allowed = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
            local compartment = GoldenHoofStripGrazing.resolve(fieldId, x, z, fruitName, getCurrentFarmId(), true)
            if allowed and compartment ~= nil and GoldenHoofStripGrazing.checkAnimals(clusters, fruitName) then
                return "unload", trailer, field
            end
        end
    elseif session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 then
        return "load", trailer, field
    end

    return nil, trailer, field
end

function DerwenFieldGrazing:updateActionEventState()
    if self.actionEventIds == nil or #self.actionEventIds == 0 then
        return
    end

    local mode, trailer, field = self:getCurrentActionState()
    local text = nil
    local fieldId = getFieldId(field)
    if mode == "load" then
        local session = fieldId ~= nil and self.sessions[fieldId] or nil
        if session ~= nil then
            text = string.format("Load %d sheep from field %s", tonumber(session.sheepCount) or 0, tostring(fieldId))
        else
            text = self.ACTION_TEXT_LOAD
        end
    elseif mode == "unload" then
        local clusters = trailer ~= nil and getClustersFromTrailer(trailer) or nil
        local animalCount = clusters ~= nil and getAnimalCountFromClusters(clusters) or 0
        local session = fieldId ~= nil and self.sessions[fieldId] or nil
        if fieldId ~= nil and animalCount > 0 then
            if session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 then
                text = string.format("Add %d sheep to field %s (%d grazing)", animalCount, tostring(fieldId), tonumber(session.sheepCount) or 0)
            else
                text = string.format("Unload %d sheep to graze field %s", animalCount, tostring(fieldId))
            end
        else
            text = self.ACTION_TEXT_UNLOAD
        end
    end

    local active = mode ~= nil
    for _, eventId in ipairs(self.actionEventIds) do
        setActionEventVisible(eventId, active, text)
    end

    self.lastActionMode = mode
end

function DerwenFieldGrazing:onFieldGrazingAction()
    local mode = self:getCurrentActionState()

    if mode == "load" then
        self:consoleCommandLoadTrailer()
    elseif mode == "unload" then
        self:consoleCommandUnloadTrailer()
    else
        logWarning("No valid field grazing trailer action is currently available.")
        showWarningMessage("Golden Hoof: no valid sheep grazing action is available here.")
    end
end

function DerwenFieldGrazing:consoleCommandUnloadTrailer()
    local trailer = getFirstLoadedLivestockTrailer()
    if trailer == nil then
        logWarning("No loaded livestock trailer found. Put sheep in the trailer, sit in the tractor/trailer setup or stand nearby, then try again.")
        return "No loaded livestock trailer found"
    end

    local success, message = self:requestTransfer("unload", trailer)
    return tostring(message)
end

function DerwenFieldGrazing:consoleCommandLoadTrailer()
    local trailer = getFirstLivestockTrailerNearPlayer()
    if trailer == nil then
        logWarning("No livestock trailer found near/current player.")
        return "No livestock trailer found"
    end

    local success, message = self:requestTransfer("load", trailer)
    return tostring(message)
end


function DerwenFieldGrazing:consoleCommandSaveSafety()
    if g_server == nil then
        return "Golden Hoof: this command is server-only in multiplayer"
    end
    local returnedSessions, returnedAnimals, failedSessions = self:runSaveSafety("manual command")
    return string.format("Save-safety returned %d animal(s) from %d session(s); failedSessions=%d", returnedAnimals or 0, returnedSessions or 0, failedSessions or 0)
end

function DerwenFieldGrazing:consoleCommandTrailerScan()
    local vehicle, vehicleSource = getCurrentVehicleSafe()

    local vehicles = {}
    local seen = {}

    if vehicle ~= nil then
        dbg("Trailer scan starting from %s", tostring(vehicleSource))
        addVehicleAndAttached(vehicles, seen, vehicle, 4)
    else
        logWarning("No controlled vehicle reference found. Falling back to nearby vehicle scan around the player.")
    end

    local nearbyAdded = addNearbyVehicles(vehicles, seen, 35)
    if nearbyAdded > 0 then
        dbg("Trailer scan added %d nearby vehicle/implement candidate(s)", nearbyAdded)
    end

    if #vehicles == 0 then
        logWarning("No vehicle candidates found. Enter or stand beside a livestock trailer/tractor setup and try again.")
        return "No vehicle candidates"
    end

    local found = 0
    for _, v in ipairs(vehicles) do
        local info = getAnimalTrailerDebug(v)
        if info ~= nil then
            found = found + 1
            logInfo("Trailer scan: vehicle='%s' spec=%s animals=%s clusters=%s currentAnimalType=%s supportsSheep=%s", tostring(info.vehicleName),
                tostring(info.specName), tostring(info.numAnimals), tostring(info.clusters), tostring(info.currentAnimalType), tostring(info.supportsSheep))
        else
            dbg("Trailer scan ignored vehicle without livestock spec: %s", tostring(v.getName ~= nil and v:getName() or v.xmlFilename))
        end
    end

    if found == 0 then
        logWarning("No livestock trailer spec found on controlled vehicle, attached implements, or nearby vehicles.")
    end

    return string.format("Found %d livestock trailer candidate(s) from %d scanned vehicle(s)", found, #vehicles)
end


-- Animal Herding Lite compatibility provider ---------------------------------

local function ghHerdingSupportsAnimalType(animalTypeIndex)
    if animalTypeIndex == nil then return true end
    if AnimalType == nil or AnimalType.SHEEP == nil then return true end
    return tonumber(animalTypeIndex) == tonumber(AnimalType.SHEEP)
end

function DerwenFieldGrazing:getHerdingSessionByKey(sessionKey, farmId)
    local key = tonumber(sessionKey)
    local session = key ~= nil and self.sessions[key] or nil
    if session == nil then return nil end
    if farmId ~= nil and tonumber(session.farmId) ~= tonumber(farmId) then return nil end
    if session.storedClusters == nil or #session.storedClusters == 0 then return nil end
    return session
end

function DerwenFieldGrazing:getHerdingAnimalTypeIndex(session)
    if session == nil or session.storedClusters == nil or session.storedClusters[1] == nil then return nil end
    local cluster = session.storedClusters[1]
    local animalType = getAnimalTypeFromCluster(cluster)
    return getAnimalTypeIndexFromCluster(cluster, animalType) or (animalType ~= nil and animalType.typeIndex or nil)
end

function DerwenFieldGrazing:getHerdingSessionAtPosition(x, z, farmId, animalTypeIndex)
    if not ghHerdingSupportsAnimalType(animalTypeIndex) then return nil end
    local fieldId = getFieldId(getFieldObjectAtWorldPosition(x, z))
    local session = fieldId ~= nil and self.sessions[fieldId] or nil
    if session == nil or session.storedClusters == nil or #session.storedClusters == 0 then return nil end
    if tonumber(session.farmId) ~= tonumber(farmId) then return nil end
    local sessionType = self:getHerdingAnimalTypeIndex(session)
    if animalTypeIndex ~= nil and sessionType ~= nil and tonumber(sessionType) ~= tonumber(animalTypeIndex) then return nil end
    return session
end

function DerwenFieldGrazing:getHerdingSessions(farmId, animalTypeIndex)
    local sessions = {}
    if not ghHerdingSupportsAnimalType(animalTypeIndex) then return sessions end
    for _, session in pairs(self.sessions or {}) do
        if session ~= nil and session.storedClusters ~= nil and #session.storedClusters > 0 and (farmId == nil or tonumber(session.farmId) == tonumber(farmId)) then
            local sessionType = self:getHerdingAnimalTypeIndex(session)
            if animalTypeIndex == nil or sessionType == nil or tonumber(sessionType) == tonumber(animalTypeIndex) then
                sessions[#sessions + 1] = session
            end
        end
    end
    return sessions
end

function DerwenFieldGrazing:prepareHerdingStart(session)
    if session ~= nil and session.compartment ~= nil then return nil, "Use a livestock trailer to collect a fenced flock." end
    if g_server == nil or session == nil or session.storedClusters == nil or #session.storedClusters == 0 then
        return nil, "the grazing session has no stored animal clusters"
    end

    local animalTypeIndex = self:getHerdingAnimalTypeIndex(session)
    if animalTypeIndex ~= nil and not ghHerdingSupportsAnimalType(animalTypeIndex) then
        return nil, string.format("stored animal type %s is not sheep/goats", tostring(animalTypeIndex))
    end

    local records = {}
    local manualVisuals = session.visualSheep or {}

    for index, cluster in ipairs(session.storedClusters) do
        local visualData = getClusterVisualData(cluster)
        if visualData == nil or visualData.visualAnimalIndex == nil then
            return nil, string.format("visual data is unavailable for stored cluster %d", index)
        end

        local x, y, z = nil, nil, nil
        local manual = #manualVisuals > 0 and manualVisuals[((index - 1) % #manualVisuals) + 1] or nil
        if manual ~= nil and manual.node ~= nil and manual.node ~= 0 then
            x, y, z = getWorldTranslation(manual.node)
        end

        if x == nil and session.usingNativeVisuals == true then
            x, z = getNativeVisualAnimalPosition(session, index)
        end
        if x == nil then
            x, z = getRandomPointInSession(session)
        end
        x = tonumber(x) or tonumber(session.originX) or 0
        z = tonumber(z) or tonumber(session.originZ) or 0
        y = tonumber(y) or getTerrainYAtWorldPosition(x, z, tonumber(session.originY) or 0)

        records[#records + 1] = {
            cluster = cluster,
            animalTypeIndex = animalTypeIndex,
            visualAnimalIndex = visualData.visualAnimalIndex,
            tile = visualData.textureTile,
            x = x,
            y = y,
            z = z,
            rx = 0,
            ry = math.random() * math.pi * 2,
            rz = 0
        }
    end

    return records
end

function DerwenFieldGrazing:detachHerdingSession(session)
    if session == nil then return false end
    -- Keep the welfare profile alive while the flock is in transit. The bridge
    -- finalises or ends it once the complete herding operation has settled.
    session.herdingBridgeWelfareDeferred = true
    deleteVisualSheep(session)
    self.sessions[session.fieldId] = nil
    self:broadcastSessionStop(session.fieldId)
    session.herdingBridgeOriginalSheepCount = tonumber(session.sheepCount) or getAnimalCountFromClusters(session.storedClusters)
    session.storedClusters = {}
    session.clusterCount = 0
    session.sheepCount = 0
    logInfo("Herding integration detached field %s for manual movement.", tostring(session.fieldId))
    return true
end

function DerwenFieldGrazing:finalizeHerdingOrigin(adapter)
    if adapter == nil then return true end
    local template = adapter.originTemplate or (adapter.descriptor ~= nil and adapter.descriptor.template or adapter.template)
    if template == nil or template.herdingBridgeWelfareDeferred ~= true then return true end

    if adapter.session == nil then
        ghEndPastureWelfareSession(template)
    end
    template.herdingBridgeWelfareDeferred = nil
    adapter.originTemplate = nil
    return true
end

function DerwenFieldGrazing:isHerdingPointInAdapter(adapter, x, z)
    if adapter == nil then return false end
    local descriptor = adapter.descriptor or {}
    local session = adapter.session or adapter.template or descriptor.session
    local fieldId = session ~= nil and session.fieldId or descriptor.fieldId
    return fieldId ~= nil and getIsSameField(x, z, fieldId) and (session == nil or GoldenHoofStripGrazing.allowed(session, x, z))
end

function DerwenFieldGrazing:getHerdingDestinationDescriptor(x, z, farmId, animalTypeIndex)
    local stripField = getFieldObjectAtWorldPosition(x, z)
    local stripId = getFieldId(stripField)
    local _, stripFruit = getFruitInfoAtWorldPosition(x, z)
    if GoldenHoofStripGrazing.isRadish(stripFruit) or (stripId ~= nil and (GoldenHoofStripGrazing.boundaries[stripId] ~= nil or (self.sessions[stripId] ~= nil
        and self.sessions[stripId].compartment ~= nil))) then return nil end
    if not ghHerdingSupportsAnimalType(animalTypeIndex) then return nil end
    local existing = self:getHerdingSessionAtPosition(x, z, farmId, animalTypeIndex)
    if existing ~= nil then
        return {
            key = existing.fieldId,
            session = existing,
            farmId = existing.farmId,
            animalTypeIndex = animalTypeIndex,
            originX = existing.originX,
            originY = existing.originY,
            originZ = existing.originZ,
            kind = "field"
        }
    end

    local field = getFieldObjectAtWorldPosition(x, z)
    local fieldId = getFieldId(field)
    if fieldId == nil or self.sessions[fieldId] ~= nil then return nil end
    local owned = isOwnedByFarm(x, z, farmId)
    if not owned then return nil end
    local fruitTypeIndex, fruitName, growthState = getFruitInfoAtWorldPosition(x, z)
    local allowed = validateGrazingWindow(fruitName, growthState, fruitTypeIndex)
    if not allowed then return nil end

    return {
        key = fieldId,
        fieldId = fieldId,
        field = field,
        farmId = farmId,
        animalTypeIndex = animalTypeIndex,
        originX = x,
        originY = getTerrainYAtWorldPosition(x, z, 0),
        originZ = z,
        kind = "field"
    }
end

function DerwenFieldGrazing:acceptHerdingCluster(adapter, cluster)
    if g_server == nil or adapter == nil or cluster == nil then return false end
    local session = adapter.session
    local descriptor = adapter.descriptor or {}

    if session == nil and adapter.template ~= nil then
        session = adapter.template
        session.storedClusters = {}
        session.clusterCount = 0
        session.sheepCount = 0
        session.containsRLRMAnimals = false
        self.sessions[session.fieldId] = session
        adapter.newSession = true
    elseif session == nil and descriptor.kind == "field" then
        local created, result = self:createSession(descriptor.field, descriptor.originX, descriptor.originZ, 1, false, descriptor.farmId)
        if not created then return false, result end
        session = result
        session.storedClusters = {}
        session.clusterCount = 0
        session.sheepCount = 0
        adapter.newSession = true
    end

    if session == nil then return false end
    session.storedClusters = session.storedClusters or {}
    session.storedClusters[#session.storedClusters + 1] = cluster
    session.storedAnimalType = session.storedAnimalType or getAnimalTypeFromCluster(cluster)
    adapter.session = session
    return session
end

function DerwenFieldGrazing:finalizeHerdingAdapter(adapter)
    local session = adapter ~= nil and adapter.session or nil
    if session == nil or session.storedClusters == nil or #session.storedClusters == 0 then return false end
    deleteVisualSheep(session)
    session.clusterCount = #session.storedClusters
    session.sheepCount = getAnimalCountFromClusters(session.storedClusters)
    session.stockingDensity = session.sheepCount / math.max(0.01, tonumber(session.areaHa) or 1)
    session.containsRLRMAnimals = sessionContainsRLRMAnimals(session)
    session.lastGrazingGameTime = getGoldenHoofGameTime()
    session.lastGrazingMissionTime = getSafeMissionTime()
    self.sessions[session.fieldId] = session
    ghSyncPastureWelfareSession(session, true)
    if g_client ~= nil then spawnVisualSheep(session, session.storedClusters[1]) end
    self:broadcastSessionStart(session)
    adapter.newSession = false
    logInfo("Herding integration settled %d animal(s) into field %s.", session.sheepCount, tostring(session.fieldId))
    return true
end


local function ghCopyTransferClusters(source)
    local result = {}
    for _, cluster in ipairs(source or {}) do result[#result + 1] = cluster end
    return result
end

function DerwenFieldGrazing:prepareHerdingTransferExport(adapter, clusters, context)
    if g_server == nil then return false, "only the server may prepare pasture exports" end
    if adapter == nil or adapter.provider ~= self then return false, "source adapter does not belong to Golden Hoof" end
    if type(clusters) ~= "table" or #clusters == 0 then return false, "source export contains no clusters" end
    return { adapter = adapter, clusters = ghCopyTransferClusters(clusters), context = context }
end

function DerwenFieldGrazing:commitHerdingTransferExport(token, context, destinationCommitToken)
    if token == nil or token.adapter == nil then return false, "source export token is invalid" end
    return { committed = true, adapter = token.adapter }
end

function DerwenFieldGrazing:prepareHerdingTransferImport(adapter, clusters, context)
    if g_server == nil then return false, "only the server may prepare pasture imports" end
    if adapter == nil or adapter.provider ~= self then return false, "destination adapter does not belong to Golden Hoof" end
    if type(clusters) ~= "table" or #clusters == 0 then return false, "destination import contains no clusters" end

    local session = adapter.session or adapter.template
    if session ~= nil and (session.compartment ~= nil or GoldenHoofStripGrazing.isRadish(session.fruitName)) then return false, "Use a livestock trailer to move animals in a fenced field." end
    local descriptor = adapter.descriptor or {}
    if descriptor.fieldId ~= nil and GoldenHoofStripGrazing.boundaries[descriptor.fieldId] ~= nil then return false, "Use a livestock trailer to move animals in a fenced field." end
    local snapshot = nil
    if session ~= nil then
        snapshot = {
            session = session,
            storedClusters = ghCopyTransferClusters(session.storedClusters),
            storedAnimalType = session.storedAnimalType,
            clusterCount = session.clusterCount,
            sheepCount = session.sheepCount,
            stockingDensity = session.stockingDensity,
            containsRLRMAnimals = session.containsRLRMAnimals,
            lastGrazingGameTime = session.lastGrazingGameTime,
            lastGrazingMissionTime = session.lastGrazingMissionTime,
            managerHadSession = self.sessions[session.fieldId] == session
        }
    end

    return {
        adapter = adapter,
        clusters = ghCopyTransferClusters(clusters),
        adapterSession = adapter.session,
        adapterTemplate = adapter.template,
        adapterKey = adapter.key,
        adapterNewSession = adapter.newSession,
        descriptorSession = adapter.descriptor ~= nil and adapter.descriptor.session or nil,
        snapshot = snapshot,
        context = context
    }
end

function DerwenFieldGrazing:rollbackHerdingTransferImport(token, context, commitToken, reason)
    if token == nil or token.adapter == nil then return false, "destination rollback token is invalid" end
    local adapter = token.adapter
    local currentSession = adapter.session
    local originalSession = token.snapshot ~= nil and token.snapshot.session or nil

    if currentSession ~= nil and currentSession ~= originalSession then
        deleteVisualSheep(currentSession)
        self.sessions[currentSession.fieldId] = nil
        ghEndPastureWelfareSession(currentSession)
        self:broadcastSessionStop(currentSession.fieldId)
    end

    if originalSession ~= nil then
        deleteVisualSheep(originalSession)
        originalSession.storedClusters = ghCopyTransferClusters(token.snapshot.storedClusters)
        originalSession.storedAnimalType = token.snapshot.storedAnimalType
        originalSession.clusterCount = token.snapshot.clusterCount
        originalSession.sheepCount = token.snapshot.sheepCount
        originalSession.stockingDensity = token.snapshot.stockingDensity
        originalSession.containsRLRMAnimals = token.snapshot.containsRLRMAnimals
        originalSession.lastGrazingGameTime = token.snapshot.lastGrazingGameTime
        originalSession.lastGrazingMissionTime = token.snapshot.lastGrazingMissionTime
        if token.snapshot.managerHadSession then
            self.sessions[originalSession.fieldId] = originalSession
        else
            self.sessions[originalSession.fieldId] = nil
        end
    end

    adapter.session = token.adapterSession
    adapter.template = token.adapterTemplate
    adapter.key = token.adapterKey
    adapter.newSession = token.adapterNewSession
    if adapter.descriptor ~= nil then adapter.descriptor.session = token.descriptorSession end

    if token.snapshot ~= nil and token.snapshot.managerHadSession and originalSession ~= nil and originalSession.storedClusters ~= nil and #originalSession.storedClusters > 0 then
        adapter.session = originalSession
        self:finalizeHerdingAdapter(adapter)
    end
    return true
end

function DerwenFieldGrazing:commitHerdingTransferImport(token, context)
    if token == nil or token.adapter == nil then return false, "destination import token is invalid" end
    local adapter = token.adapter
    for _, cluster in ipairs(token.clusters or {}) do
        local session, reason = self:acceptHerdingCluster(adapter, cluster)
        if session == false or session == nil then
            self:rollbackHerdingTransferImport(token, context, nil, reason)
            return false, tostring(reason or "Golden Hoof rejected a cluster")
        end
    end

    if not self:finalizeHerdingAdapter(adapter) then
        self:rollbackHerdingTransferImport(token, context, nil, "destination finalisation failed")
        return false, "Golden Hoof could not finalise the imported flock"
    end

    return {
        session = adapter.session,
        adapter = adapter,
        clusterCount = #(token.clusters or {}),
        animalCount = adapter.session ~= nil and adapter.session.sheepCount or 0
    }
end

function DerwenFieldGrazing:rollbackHerdingTransferExport(token, context, reason)
    if token == nil or token.adapter == nil then return false, "source rollback token is invalid" end
    local importToken, prepareReason = self:prepareHerdingTransferImport(token.adapter, token.clusters, context)
    if importToken == false or importToken == nil then return false, prepareReason end
    local commitToken, commitReason = self:commitHerdingTransferImport(importToken, context)
    if commitToken == false or commitToken == nil then return false, commitReason end
    return commitToken
end



local function writeGoldenHoofPersistenceFromSaveHook()
    if g_server ~= nil and DerwenFieldGrazing ~= nil and DerwenFieldGrazing.loaded == true and DerwenFieldGrazing.savePersistentSessions ~= nil then
        if DerwenFieldGrazing.runRLRMSaveSafety ~= nil then
            local returnedSessions, returnedAnimals, failedSessions = DerwenFieldGrazing:runRLRMSaveSafety("game save")
            if (returnedSessions or 0) > 0 or (failedSessions or 0) > 0 then
                logInfo("RLRM save-safety returned %d individual animal(s) from %d field session(s) before save; failedSessions=%d.", returnedAnimals or 0, returnedSessions or 0, failedSessions or 0)
            end
        end
        DerwenFieldGrazing:savePersistentSessions("game save hook")
    end
end

local function hookGoldenHoofSaveFunction(classTable, functionName, label)
    if classTable ~= nil and functionName ~= nil and classTable[functionName] ~= nil then
        local flagName = "__goldenHoofSaveHooked_" .. tostring(functionName)
        if classTable[flagName] ~= true then
            classTable[functionName] = Utils.appendedFunction(classTable[functionName], writeGoldenHoofPersistenceFromSaveHook)
            classTable[flagName] = true
            dbg("Golden Hoof hooked save function: %s.%s", tostring(label or "class"), tostring(functionName))
        end
    end
end

if Utils ~= nil and Utils.appendedFunction ~= nil then
    hookGoldenHoofSaveFunction(FSBaseMission, "saveSavegame", "FSBaseMission")
    hookGoldenHoofSaveFunction(Mission00, "saveSavegame", "Mission00")
    hookGoldenHoofSaveFunction(BaseMission, "saveSavegame", "BaseMission")
end

if PlayerInputComponent ~= nil then
    PlayerInputComponent.registerGlobalPlayerActionEvents = Utils.appendedFunction(PlayerInputComponent.registerGlobalPlayerActionEvents, function(self)
        registerFieldGrazingActionEvent(DerwenFieldGrazing, DerwenFieldGrazing.onFieldGrazingAction)
    end)
end

-- Golden Hoof uses the global player action event only.
-- Vehicle specialisation injection was removed after the R-key prompt proved stable.


DerwenFieldGrazing.stripContext = {
    refreshVisuals = function(session)
        if g_client == nil then return true end
        return spawnVisualSheep(session, session.storedClusters ~= nil and session.storedClusters[1] or nil)
    end,
    validCrop = function(x,z)
        local index,name,state=getFruitInfoAtWorldPosition(x,z)
        return validateGrazingWindow(name,state,index)==true
    end,
    terrainY = getTerrainYAtWorldPosition,
    position = getPlayerOrVehiclePosition, farmId = getCurrentFarmId,
    field = getFieldObjectAtWorldPosition, sameField = getIsSameField,
    authority = hasFarmAgriculturalAuthority, animalType = getAnimalTypeIndexFromCluster
}

addModEventListener(DerwenFieldGrazing)

