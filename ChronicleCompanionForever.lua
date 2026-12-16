local _, addon = ...

local ADVANCED_COMBAT_LOGGING_CVAR = "advancedCombatLogging"
local RETRY_DELAYS = { 3, 6, 10, 15, 20, 30 }

local frame = CreateFrame("Frame")
local transitionToken = 0

local debugging, hooked = false, false

local function report(text)
	DEFAULT_CHAT_FRAME:AddMessage("Chronicle: " .. text)
end

local function traceLogging(enabled)
	-- Ignore queries, including the minimap refresh.
	if not debugging or enabled == nil then return end
	report("LoggingCombat(" .. tostring(enabled) .. "), actual=" .. tostring(not not LoggingCombat()))
	if debugstack then report(debugstack(2, 5, 0)) end
end

function addon.LoggingDebug(arg)
	if arg == "on" and not hooked then
		hooked = pcall(hooksecurefunc, "LoggingCombat", traceLogging)
		if not hooked then report("LoggingCombat hook unavailable; tracing Chronicle requests only.") end
	end
	if arg ~= "" then debugging = arg == "on" end
	report("Logging debug is " .. (debugging and "on" or "off") .. ".")
end

local function shouldLogCombat()
	local inInstance, instanceType = IsInInstance()

	-- Battlegrounds report "pvp". Other instanced content, including arenas,
	-- dungeons, raids, and scenarios, should be logged.
	return inInstance and instanceType ~= "pvp"
end

local function managementDisabled()
	return ChronicleCompanionForeverDB and ChronicleCompanionForeverDB.raidWatchdog == false
end

function addon.LoggingStatus()
	local inInstance, kind = IsInInstance()
	report(("%s, type=%s, inInstance=%s, expected=%s, logging=%s, advanced=%s, watchdog=%s, debug=%s"):format(
		tostring(GetInstanceInfo()), tostring(kind), tostring(inInstance), managementDisabled() and "unmanaged" or tostring(shouldLogCombat()),
		tostring(not not LoggingCombat()), tostring(GetCVar(ADVANCED_COMBAT_LOGGING_CVAR)),
		managementDisabled() and "off" or "on", debugging and "on" or "off"))
end

local function enableAdvancedCombatLogging()
	if GetCVar(ADVANCED_COMBAT_LOGGING_CVAR) ~= "1" then
		local ok, err = pcall(SetCVar, ADVANCED_COMBAT_LOGGING_CVAR, 1)
		if debugging and not ok then report("SetCVar failed: " .. tostring(err)) end
	end
end

local function setCombatLogging(enabled)
	local ok, err = pcall(LoggingCombat, enabled)
	if not debugging then return end
	if not ok then
		report("LoggingCombat failed: " .. tostring(err))
	elseif (not not LoggingCombat()) ~= (not not enabled) then
		report("Logging state mismatch after requesting " .. tostring(enabled))
	elseif not hooked then
		report("Requested logging=" .. tostring(enabled))
	end
end

local function applyCurrentState(token)
	if token ~= transitionToken or managementDisabled() then
		return
	end

	local enabled = shouldLogCombat()

	if enabled then
		enableAdvancedCombatLogging()
	end

	setCombatLogging(enabled)
end

local function reconcileCombatLogging()
	transitionToken = transitionToken + 1
	if managementDisabled() then return end
	local token = transitionToken

	applyCurrentState(token)

	-- WoW Forever can ignore logging changes briefly after a loading screen.
	-- Repeating the explicit desired state is safe and never toggles it backward.
	for _, delay in ipairs(RETRY_DELAYS) do
		C_Timer.After(delay, function()
			applyCurrentState(token)
		end)
	end
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:SetScript("OnEvent", reconcileCombatLogging)

addon.ReconcileCombatLogging = reconcileCombatLogging
addon.ShouldLogCombat = shouldLogCombat
