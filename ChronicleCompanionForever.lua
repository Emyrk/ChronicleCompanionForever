local _, addon = ...

local ADVANCED_COMBAT_LOGGING_CVAR = "advancedCombatLogging"
local RETRY_DELAYS = { 3, 6, 10, 15, 20, 30 }

local frame = CreateFrame("Frame")
local transitionToken = 0
local transitionStarted, currentAttempt
local requesting = false

local debugging, hooked = false, false

local function report(text)
	DEFAULT_CHAT_FRAME:AddMessage("Chronicle: " .. text)
end

local function traceLogging(enabled)
	-- Ignore queries, including the minimap refresh.
	if not debugging or requesting or enabled == nil then return end
	report("LoggingCombat(" .. tostring(enabled) .. "), actual=" .. tostring((C_ChatInfo.IsLoggingCombat())))
	if debugstack then report(debugstack(2, 5, 0)) end
end

function addon.LoggingDebug(arg)
	if arg == "on" and not hooked then
		hooked = pcall(hooksecurefunc, "LoggingCombat", traceLogging)
		if not hooked then report("LoggingCombat hook unavailable; tracing Chronicle requests only.") end
	end
	if arg == "off" then currentAttempt = nil end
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
	local logging, advanced = C_ChatInfo.IsLoggingCombat()
	report(("%s, type=%s, inInstance=%s, expected=%s, logging=%s, advanced=%s, watchdog=%s, debug=%s"):format(
		tostring(GetInstanceInfo()), tostring(kind), tostring(inInstance), managementDisabled() and "unmanaged" or tostring(shouldLogCombat()),
		tostring(logging), advanced and "1" or "0",
		managementDisabled() and "off" or "on", debugging and "on" or "off"))
end

local function enableAdvancedCombatLogging()
	if GetCVar(ADVANCED_COMBAT_LOGGING_CVAR) ~= "1" then
		local ok, err = pcall(SetCVar, ADVANCED_COMBAT_LOGGING_CVAR, 1)
		if debugging and not ok then report("SetCVar failed: " .. tostring(err)) end
	end
end

local function reportState(label, enabled)
	local actual = C_ChatInfo.IsLoggingCombat()
	local mismatch = actual ~= (not not enabled)
	report(("+%.1fs %s: enabled=%s actual=%s%s"):format(GetTime() - transitionStarted,
		label, tostring(enabled), tostring(actual), mismatch and " (mismatch)" or ""))
	return mismatch
end

local function setCombatLogging(enabled, attempt)
	-- Even read-only calls to the legacy API can exhaust its allowance on Forever.
	local alreadySet = C_ChatInfo.IsLoggingCombat() == enabled
	local ok, err = true, nil
	if not alreadySet then
		requesting = true
		ok, err = pcall(LoggingCombat, enabled)
		requesting = false
	end
	if not debugging then return end

	currentAttempt = attempt
	local label = attempt == 0 and "Initial request" or "Retry " .. attempt
	if alreadySet then
		label = label .. " (unchanged)"
	elseif not ok then
		report(("+%.1fs %s: LoggingCombat failed: %s"):format(GetTime() - transitionStarted, label, tostring(err)))
	end
	if reportState(label, enabled) then
		local token = transitionToken
		C_Timer.After(1, function()
			if not debugging or token ~= transitionToken or currentAttempt ~= attempt then return end
			reportState(label .. " verification", enabled)
		end)
	end
end

local function applyCurrentState(token, attempt)
	if token ~= transitionToken or managementDisabled() then
		return
	end

	local enabled = shouldLogCombat()

	if enabled then
		enableAdvancedCombatLogging()
	end

	setCombatLogging(enabled, attempt)
end

local function reconcileCombatLogging()
	transitionToken = transitionToken + 1
	if managementDisabled() then return end
	local token = transitionToken

	transitionStarted = GetTime()
	applyCurrentState(token, 0)

	-- WoW Forever can ignore logging changes briefly after a loading screen.
	-- Recheck the current state before writing on each retry.
	for attempt, delay in ipairs(RETRY_DELAYS) do
		C_Timer.After(delay, function()
			applyCurrentState(token, attempt)
		end)
	end
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:SetScript("OnEvent", reconcileCombatLogging)

addon.ReconcileCombatLogging = reconcileCombatLogging
addon.ShouldLogCombat = shouldLogCombat
