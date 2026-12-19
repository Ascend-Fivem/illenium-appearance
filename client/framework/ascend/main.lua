-- client/framework/ascend/main.lua
-- Runs illenium-appearance on ascend-base: player data, job and gang updates,
-- and the ascend-clothing / ascend-clothes events the ascend resources trigger.

if not Framework.Ascend() then return end

local client = client

local function fetchPlayerData()
    return exports['ascend-base']:GetCoreObject({ 'PlayerData' }).PlayerData or {}
end

local PlayerData = fetchPlayerData()

local function setClientParams()
    client.job = PlayerData.job
    client.gang = PlayerData.gang
    client.citizenid = PlayerData.citizenid
end

function Framework.GetPlayerGender()
    if tonumber(PlayerData.charinfo?.gender) == 1 then return 'Female' end
    return 'Male'
end

function Framework.UpdatePlayerData()
    setClientParams()
end

function Framework.HasTracker()
    return PlayerData.metadata?.tracker or false
end

function Framework.CheckPlayerMeta()
    local metadata = PlayerData.metadata
    if not metadata then return false end

    return metadata.isdead or metadata.inlaststand or metadata.ishandcuffed or false
end

function Framework.IsPlayerAllowed(citizenid)
    return PlayerData.citizenid == citizenid
end

function Framework.GetRankInputValues(rankType)
    local group = PlayerData[rankType]
    local shared = group and exports['ascend-base']:GetShared(rankType == 'gang' and 'Gangs' or 'Jobs', group.name)

    if not shared or not shared.grades then
        return { { label = 'Grade 0', value = '0' } }
    end

    local values = {}
    for grade, data in pairs(shared.grades) do
        values[#values + 1] = { label = data.name, value = grade }
    end

    return values
end

function Framework.GetJobGrade()
    return PlayerData.job?.grade?.level or 0
end

function Framework.GetGangGrade()
    return PlayerData.gang?.grade?.level or 0
end

function Framework.CachePed()
    return nil
end

function Framework.RestorePlayerArmour()
    local metadata = PlayerData.metadata
    if not metadata then return end

    Wait(1000)
    SetPedArmour(cache.ped, metadata.armor or 0)
end

-- Player data

RegisterNetEvent('Ascend:Client:OnPlayerLoaded', function()
    PlayerData = fetchPlayerData()
    setClientParams()
    InitAppearance()
end)

RegisterNetEvent('Ascend:Client:OnPlayerUnload', function()
    PlayerData = {}
    setClientParams()
end)

RegisterNetEvent('Ascend:Client:OnPlayerUpdated', function(key, value)
    if key == 'all' then
        PlayerData = value or {}
    elseif key then
        PlayerData[key] = value
    end

    setClientParams()
end)

AddEventHandler('Ascend:Client:OnJobUpdate', function(job)
    PlayerData.job = job
    client.job = job
    ResetBlips()
end)

AddEventHandler('Ascend:Client:OnGangUpdate', function(gang)
    PlayerData.gang = gang
    client.gang = gang
    ResetBlips()
end)

RegisterNetEvent('Ascend:Client:SetDuty', function(duty)
    if not PlayerData.job then return end

    PlayerData.job.onduty = duty
    client.job = PlayerData.job
end)

-- Events the ascend resources trigger (their qb-clothing / qb-clothes names, renamed)

RegisterNetEvent('ascend-clothes:client:CreateFirstCharacter', function()
    setClientParams()
    InitializeCharacter(Framework.GetGender(true))
end)

RegisterNetEvent('ascend-clothing:client:openMenu', function()
    local config = GetDefaultConfig()
    config.ped = true
    config.headBlend = true
    config.faceFeatures = true
    config.headOverlays = true
    config.components = true
    config.props = true
    config.tattoos = true
    OpenShop(config, true, 'all')
end)

RegisterNetEvent('ascend-clothing:client:openOutfitMenu', function()
    OpenMenu(nil, 'outfit')
end)

RegisterNetEvent('ascend-clothing:client:loadOutfit', LoadJobOutfit)

-- ascend-multicharacter dresses its preview ped with the saved skin, passed as the playerskins JSON
RegisterNetEvent('ascend-clothing:client:loadPlayerClothing', function(appearance, ped)
    if type(appearance) == 'string' then
        appearance = json.decode(appearance)
    end

    if type(appearance) ~= 'table' then return end

    client.setPedAppearance(ped or cache.ped, appearance)
end)

RegisterNetEvent('ascend-multicharacter:client:chooseChar', function()
    client.setPedTattoos(cache.ped, {})
    ClearPedDecorations(cache.ped)
    TriggerServerEvent('illenium-appearance:server:resetOutfitCache')
    TriggerEvent('illenium-appearance:client:invalidateOutfitCache')
end)

setClientParams()
