---AirShare a song or playlist to a nearby phone. Thin forward into server/music.
RegisterNUICallback('sd-phone:music:share', function(payload, cb)
    cb(lib.callback.await('sd-phone:server:music:share', false, payload) or { success = false, message = 'No response from server' })
end)

-- [VANGUARD] One networked pair follows the listener, independently of the phone in hand.
local HEADPHONES <const> = joaat('ba_prop_battle_headphones_dj')
local HEAD_BONE <const> = 31086
local playing, loading = false, false
local headphones

local function refreshHeadphones()
    if headphones then
        if DoesEntityExist(headphones) and GetEntityModel(headphones) == HEADPHONES then
            DeleteObject(headphones)
        end
        headphones = nil
    end
    if not playing or loading then return end

    -- Playback and the player's ped can both change while the model streams.
    loading = true
    local loaded = pcall(lib.requestModel, HEADPHONES, 3000)
    loading = false
    local ped = PlayerPedId()
    local bone = DoesEntityExist(ped) and GetPedBoneIndex(ped, HEAD_BONE) or -1
    if not loaded or not playing or bone == -1 then
        SetModelAsNoLongerNeeded(HEADPHONES)
        return
    end

    local pos = GetEntityCoords(ped)
    local obj = CreateObjectNoOffset(HEADPHONES, pos.x, pos.y, pos.z, true, true, false)
    SetModelAsNoLongerNeeded(HEADPHONES)
    if not obj or obj == 0 then return end

    headphones = obj
    SetEntityCollision(obj, false, false)
    if NetworkGetEntityIsNetworked(obj) then
        SetNetworkIdCanMigrate(NetworkGetNetworkIdFromEntity(obj), false)
    end
    -- Measured on the freemode head. SKEL_Head's X axis points up, Y points forward.
    AttachEntityToEntity(obj, ped, bone,
        0.108, 0.002, 0.001, 0.0, 90.0, 4.0,
        false, false, false, true, 2, true)
end

local function setPlaying(active)
    if playing == active then return end
    playing = active
    refreshHeadphones()
end

RegisterNUICallback('sd-phone:music:playback', function(data, cb)
    cb('ok')
    setPlaying(data.playing == true)
end)

lib.onCache('ped', function()
    if playing then refreshHeadphones() end
end)

AddEventHandler('QBCore:Client:OnPlayerUnload', function()
    setPlaying(false)
    SendNUIMessage({ action = 'sd-phone:music:stop' })
end)

AddEventHandler('sd-phone:client:wipeFocus', function() setPlaying(false) end)
AddEventHandler('onClientResourceStop', function(resource)
    if resource == cache.resource then setPlaying(false) end
end)

-- ── external now playing ─────────────────────────────────────────────────────
-- Lets a third-party resource with its own audio engine (not the built-in Music app) drive the
-- Control Center card, the dynamic-island mini-player and the Now Playing widget, exactly like
-- Music does. Only one provider holds the slot at a time — the most recent `setExternalNowPlaying`
-- call wins outright, no queueing or priority.

---@type table<string, fun(action: string, value: number?)> appId -> action callback
local nowPlayingProviders = {}

---@type table<string, string> appId -> the resource that claimed it, so one resource can neither
---overwrite nor clear a card another resource owns.
local providerOwners = {}

---@type string? appId currently holding the Now Playing slot, so a stale `clear` from a provider
---that already lost it to a newer one is a no-op rather than wiping the newer card.
local activeProvider = nil

---@param appId string identifies the calling resource's app, e.g. its custom-app id
---@param track table { title, artist?, thumb?, playing, position, duration, canNext?, canPrev? }
---@param onAction fun(action: 'toggle'|'next'|'prev'|'seek', value: number?) called for taps on
---the card/island/widget this pushes to; `action == 'seek'` carries the target position as `value`
exports('setExternalNowPlaying', function(appId, track, onAction)
    if type(appId) ~= 'string' or appId == '' or type(track) ~= 'table' then return false end
    local resource = GetInvokingResource()
    local owner = providerOwners[appId]
    if owner and owner ~= resource then return false end
    providerOwners[appId] = resource
    activeProvider = appId
    nowPlayingProviders[appId] = onAction
    SendNUIMessage({ action = 'sd-phone:nowPlaying:set', data = { appId = appId, track = track } })
    return true
end)

---@param appId string must match the appId passed to setExternalNowPlaying
exports('clearExternalNowPlaying', function(appId)
    if type(appId) ~= 'string' or providerOwners[appId] ~= GetInvokingResource() then return end
    providerOwners[appId], nowPlayingProviders[appId] = nil, nil
    if activeProvider == appId then activeProvider = nil end
    SendNUIMessage({ action = 'sd-phone:nowPlaying:clear', data = { appId = appId } })
end)

---Drops any Now Playing slot a stopping resource still held, so a restarted provider cannot leave
---a dead card (and a dangling onAction) on the Control Center, island, widget and lock screen.
---@param resource string
AddEventHandler('onResourceStop', function(resource)
    if resource == cache.resource then setPlaying(false) end
    for appId, owner in pairs(providerOwners) do
        if owner == resource then
            providerOwners[appId], nowPlayingProviders[appId] = nil, nil
            if activeProvider == appId then activeProvider = nil end
            SendNUIMessage({ action = 'sd-phone:nowPlaying:clear', data = { appId = appId } })
        end
    end
end)

RegisterNUICallback('sd-phone:nowPlaying:action', function(data, cb)
    local onAction = data and nowPlayingProviders[data.appId]
    if onAction then
        local ok = pcall(onAction, data.action, data.value)
        if not ok then
            lib.print.debug(('external now playing: %s\'s onAction errored on %s'):format(data.appId, tostring(data.action)))
        end
    end
    cb('ok')
end)

---Server push: a song / playlist shared to us was accepted server-side. Hands it to the NUI
---and surfaces a notification.
---@param data table { kind: 'track'|'playlist', ... } from server/music/init.lua
RegisterNetEvent('sd-phone:client:music:receive', function(data)
    SendNUIMessage({ action = 'sd-phone:music:receive', data = data })
    SendNUIMessage({ action = 'sd-phone:notification', data = {
        app   = 'music',
        titleKey = 'music.musicTitle', title = 'Music',
        body  = (data and data.kind == 'playlist')
            and 'A playlist was added to your library.'
            or  'A song was added to your library.',
    } })
end)
