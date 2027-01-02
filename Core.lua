-- SmartGroupBuff - Core
-- Addon namespace, secret-value helpers, logging (chat + SavedVariables),
-- event dispatcher, internal callbacks and slash commands.

local ADDON_NAME, ns = ...
ns.name = ADDON_NAME
ns.version = "0.10.0"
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
-- Logging: chat output, plus an optional debug log kept in SavedVariables
-- (SmartGroupBuffDB.log, only while "/sgb debug" is on), readable offline in
-- WTF\Account\<account>\<realm>\<character>\SavedVariables\SmartGroupBuff.lua
---------------------------------------------------------------------------

local MAX_LOG_LINES = 1000
local CHAT_PREFIX = "|cff33ff99SGB|r "

-- Log to SavedVariables only (debug mode).
function ns.Log(msg)
    local db = ns.ready and ns.db
    if not (db and db.debug) then return end
    db.log = db.log or {}
    local log = db.log
    log[#log + 1] = date("%Y-%m-%d %H:%M:%S ") .. msg
    while #log > MAX_LOG_LINES do table.remove(log, 1) end
end

-- Log + print to chat.
function ns.Out(msg)
    ns.Log(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. msg) end
end

function ns.Error(where, err)
    ns.Out("|cffff4040" .. ns.L["ERROR"] .. "|r [" .. tostring(where) .. "] " .. ns.Str(err))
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

-- name: English command; frName: optional French alias (shown in the help on
-- a frFR client). Both always work.
function ns.AddCommand(name, help, fn, frName)
    local entry = { help = help, fn = fn }
    ns.commands[name] = entry
    if frName then ns.commands[frName] = entry end
    table.insert(ns.commandOrder, (frName and ns.locale == "frFR") and frName or name)
end

local function ShowHelp()
    ns.Out(string.format(ns.L["SmartGroupBuff %s - commands:"], ns.version))
    DEFAULT_CHAT_FRAME:AddMessage("  |cffffd100/sgb|r " .. ns.L["- show/hide the window"])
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
    ns.ready = true
    ns.Fire("READY")
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    local version, build, _, toc = GetBuildInfo()
    if not (ns.db and ns.db.loginMessage == false) then
        ns.Out(string.format(ns.L["v%s loaded - client %s (build %s, interface %s). /sgb: window, /sgb help: commands."],
            ns.version, ns.Str(version), ns.Str(build), ns.Str(toc)))
    end
    ns.Fire("LOGIN")
end)

-- "Interface action failed because of an AddOn": the game does not say which
-- one. Say it when it is this addon, and keep every case in the debug log.
-- The event fires synchronously from the blocked call: the stack says where.
-- One chat line per function until combat ends (no spam).
local reported = {}
local function ActionBlocked(event, addon, func)
    addon, func = ns.Val(addon), ns.Val(func)
    local stack = type(debugstack) == "function" and debugstack(2, 6, 0) or ""
    ns.Log(string.format("[blocked] %s addon=%s func=%s combat=%s %s", event, tostring(addon), tostring(func),
        tostring(InCombatLockdown and InCombatLockdown()), (tostring(stack):gsub("\n", " | "))))
    if addon == ADDON_NAME and not reported[tostring(func)] then
        reported[tostring(func)] = true
        ns.Out("|cffff4040" .. string.format(ns.L["Blocked action: %s (please report it)"], tostring(func)) .. "|r")
    end
end
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() reported = {} end)
ns.RegisterEvent("ADDON_ACTION_BLOCKED", ActionBlocked)
ns.RegisterEvent("ADDON_ACTION_FORBIDDEN", ActionBlocked)
