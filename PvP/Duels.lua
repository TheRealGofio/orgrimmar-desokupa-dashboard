local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Duels = {}
ODD.PvP = ODD.PvP or {}
ODD.PvP.Duels = Duels

local function EnsureStorage()
    local globalDB = ODD.Database and ODD.Database:GetGlobal()
    if not globalDB then return nil end
    globalDB.duels = globalDB.duels or {
        records = {},
        stats = {},
    }
    globalDB.duels.records = globalDB.duels.records or {}
    globalDB.duels.stats = globalDB.duels.stats or {}
    return globalDB.duels
end

local function NormalizeName(name)
    if not name then return nil end
    return (name:gsub("^%s*(.-)%s*$", "%1"))
end

function Duels:RecordDuel(winner, loser, isSync)
    local store = EnsureStorage()
    if not store or not winner or not loser then return end
    winner = NormalizeName(winner)
    loser = NormalizeName(loser)
    if winner == "" or loser == "" or winner == loser then return end

    local now = time()
    -- Evitar duplicados en una ventana de 10 segundos (por si varios testigos reportan el mismo duelo)
    local last = store.records[1]
    if last and last.winner == winner and last.loser == loser and (now - (last.ts or 0)) < 10 then
        return
    end

    table.insert(store.records, 1, {
        winner = winner,
        loser = loser,
        ts = now,
    })
    while #store.records > 50 do
        table.remove(store.records)
    end

    local ws = store.stats[winner] or { wins = 0, losses = 0, streak = 0, bestStreak = 0 }
    ws.wins = (ws.wins or 0) + 1
    ws.streak = (ws.streak or 0) + 1
    if ws.streak > (ws.bestStreak or 0) then
        ws.bestStreak = ws.streak
    end
    store.stats[winner] = ws

    local ls = store.stats[loser] or { wins = 0, losses = 0, streak = 0, bestStreak = 0 }
    ls.losses = (ls.losses or 0) + 1
    ls.streak = 0
    store.stats[loser] = ls

    local gDB = ODD.Database and ODD.Database:GetGlobal()
    if gDB then _G["ODDDB"] = gDB end

    if ODD.UI and ODD.UI.DuelsTab and ODD.UI.DuelsTab.Refresh then
        ODD.UI.DuelsTab:Refresh()
    end

    if not isSync and ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastDuel then
        ODD.Network.Sync:BroadcastDuel(winner, loser)
    end
end

function Duels:GetLeaderboard()
    local store = EnsureStorage()
    local list = {}
    if not store then return list end
    for name, st in pairs(store.stats or {}) do
        local w = st.wins or 0
        local l = st.losses or 0
        local total = w + l
        local wr = total > 0 and math.floor((w / total) * 100 + 0.5) or 0
        table.insert(list, {
            name = name,
            wins = w,
            losses = l,
            winRate = wr,
            streak = st.streak or 0,
            bestStreak = st.bestStreak or 0,
        })
    end
    table.sort(list, function(a, b)
        if a.wins ~= b.wins then return a.wins > b.wins end
        if a.winRate ~= b.winRate then return a.winRate > b.winRate end
        return a.name < b.name
    end)
    return list
end

function Duels:GetRecentDuels()
    local store = EnsureStorage()
    return (store and store.records) or {}
end

function Duels:Initialize()
    if not ODD.Events or not ODD.Events.Register then return end
    ODD.Events:Register("CHAT_MSG_SYSTEM", function(_, msg)
        if type(msg) ~= "string" then return end
        local winner, loser = msg:match("^(.+) ha derrotado a (.+) en un duelo%.?$")
        if not winner then
            winner, loser = msg:match("^(.+) has defeated (.+) in a duel%.?$")
        end
        if winner and loser then
            Duels:RecordDuel(winner, loser)
        end
    end)
end

if ODD.Events and ODD.Events.Register then
    ODD.Events:Register("PLAYER_LOGIN", function()
        Duels:Initialize()
    end)
end
