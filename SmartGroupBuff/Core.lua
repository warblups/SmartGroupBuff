-- SmartGroupBuff - Core
-- Addon namespace, secret-value helpers, logging (chat + SavedVariables),
-- event dispatcher, internal callbacks and slash commands.

local ADDON_NAME, ns = ...
ns.name = ADDON_NAME
ns.version = "0.3.0"
ns.ready = false -- true once our SavedVariables are loaded (ADDON_LOADED)

---------------------------------------------------------------------------
-- Secret values (WoW Forever runs the modern engine: some values can be
-- hidden from addons; comparing/concatenating them raises an error).
---------------------------------------------------------------------------

function ns.IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) or false
end

-- The value itself, or nil when it is secret (safe to test/compare after).
function ns.Val(v)
    if ns.IsSecret(v) then return nil end
    return v
end

-- Safe string conversion: never touches a secret value.
function ns.Str(v)
    if ns.IsSecret(v) then return "<secret>" end
    if v == nil then return "nil" end
    return tostring(v)
end

function ns.CanReadTable(t)
    if type(t) ~= "table" or ns.IsSecret(t) then return false end
    if type(canaccesstable) == "function" then return canaccesstable(t) and true or false end
    return true
end

-- Resolve a dotted global path ("C_UnitAuras.GetBuffDataByIndex") without erroring.
function ns.Resolve(path)
    local cur = _G
    for part in string.gmatch(path, "[^%.]+") do
        if type(cur) ~= "table" then return nil end
        cur = cur[part]
    end
    return cur
end

-- Call a function only if it exists; returns ok, results...
function ns.SafeCall(fn, ...)
    if type(fn) ~= "function" then return false, "missing" end
    return pcall(fn, ...)
end

---------------------------------------------------------------------------
-- Logging: chat output + per-character SavedVariables (readable offline in
-- WTF\Account\<account>\<realm>\<character>\SavedVariables\SmartGroupBuff.lua)
---------------------------------------------------------------------------

local MAX_SESSIONS = 30
local MAX_LINES_PER_SESSION = 3000
local CHAT_PREFIX = "|cff33ff99SGB|r "

local session -- current log session

function ns.BeginSession(title)
    if not ns.ready then return end
    local db = SmartGroupBuffDiag
    db.sessions = db.sessions or {}
    session = { title = title, time = date("%Y-%m-%d %H:%M:%S"), lines = {} }
    table.insert(db.sessions, session)
    while #db.sessions > MAX_SESSIONS do table.remove(db.sessions, 1) end
end

-- Log to SavedVariables only.
function ns.Log(msg)
    if not ns.ready then return end
    if not session then ns.BeginSession("misc") end
    local lines = session.lines
    if #lines < MAX_LINES_PER_SESSION then
        lines[#lines + 1] = date("%H:%M:%S ") .. msg
    elseif #lines == MAX_LINES_PER_SESSION then
        lines[#lines + 1] = "... (log truncated)"
    end
end

-- Log + print to chat.
function ns.Out(msg)
    ns.Log(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. msg) end
end

function ns.Error(where, err)
    ns.Out("|cffff4040ERREUR|r [" .. tostring(where) .. "] " .. ns.Str(err))
end

---------------------------------------------------------------------------
-- Event dispatcher (one frame for the whole addon)
---------------------------------------------------------------------------

local frame = CreateFrame("Frame")
ns.frame = frame
local handlers = {}

function ns.RegisterEvent(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        local ok, err = pcall(frame.RegisterEvent, frame, event)
        if not ok then
            ns.Log("Event non disponible: " .. event .. " (" .. ns.Str(err) .. ")")
            return false
        end
    end
    table.insert(handlers[event], fn)
    return true
end

frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], event, ...)
        if not ok then ns.Error(event, err) end
    end
end)

---------------------------------------------------------------------------
-- Internal callbacks between modules
---------------------------------------------------------------------------

local callbacks = {}

function ns.On(name, fn)
    callbacks[name] = callbacks[name] or {}
    table.insert(callbacks[name], fn)
end

function ns.Fire(name, ...)
    local list = callbacks[name]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then ns.Error(name, err) end
    end
end

-- Run fn after a delay; coalesces repeated requests with the same key.
local pending = {}
function ns.Debounce(key, delay, fn)
    if pending[key] then return end
    pending[key] = true
    local function run()
        pending[key] = nil
        local ok, err = pcall(fn)
        if not ok then ns.Error(key, err) end
    end
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay, run)
    else
        run()
    end
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

ns.commands = {}
ns.commandOrder = {}

function ns.AddCommand(name, help, fn)
    ns.commands[name] = { help = help, fn = fn }
    table.insert(ns.commandOrder, name)
end

local function ShowHelp()
    ns.Out("SmartGroupBuff " .. ns.version .. " - commandes :")
    DEFAULT_CHAT_FRAME:AddMessage("  |cffffd100/sgb|r - affiche/masque la fenêtre")
    for _, name in ipairs(ns.commandOrder) do
        DEFAULT_CHAT_FRAME:AddMessage("  |cffffd100/sgb " .. name .. "|r " .. ns.commands[name].help)
    end
end

SLASH_SMARTGROUPBUFF1 = "/sgb"
SLASH_SMARTGROUPBUFF2 = "/smartgroupbuff"
SlashCmdList.SMARTGROUPBUFF = function(msg)
    msg = msg or ""
    local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    if cmd == "" and ns.ToggleWindow then return ns.ToggleWindow() end
    local entry = ns.commands[cmd]
    if not entry then return ShowHelp() end
    local ok, err = pcall(entry.fn, rest or "")
    if not ok then ns.Error("/sgb " .. cmd, err) end
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------

ns.RegisterEvent("ADDON_LOADED", function(_, loaded)
    if loaded ~= ADDON_NAME then return end
    SmartGroupBuffDiag = SmartGroupBuffDiag or {}
    SmartGroupBuffDiag.settings = SmartGroupBuffDiag.settings or { autoProbe = true, traceAuras = true }
    ns.settings = SmartGroupBuffDiag.settings
    ns.ready = true
    ns.Fire("READY")
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    local version, build, _, toc = GetBuildInfo()
    ns.BeginSession("login")
    ns.Out(string.format("v%s chargé - client %s (build %s, interface %s). /sgb : fenêtre, /sgb help : commandes.",
        ns.version, ns.Str(version), ns.Str(build), ns.Str(toc)))
    ns.Fire("LOGIN")
end)
