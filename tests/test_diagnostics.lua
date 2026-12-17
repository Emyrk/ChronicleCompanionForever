local addon, messages, frames = {}, {}, {}
local logging, hook = false, nil
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) table.insert(messages, text) end }
SlashCmdList = {}
function CreateFrame()
	local frame = setmetatable({}, { __index = function() return function() end end })
	function frame:CreateTexture() return self end
	function frame:SetScript(name, fn) self[name] = fn end
	table.insert(frames, frame)
	return frame
end
function IsInInstance() return true, "raid" end
function GetInstanceInfo() return "Molten Core" end
function GetCVar() return "0" end
function SetCVar() error("cvar blocked") end
C_ChatInfo = { IsLoggingCombat = function() return logging, false end }
function LoggingCombat(value)
	if value ~= nil then logging = value end
	if hook then hook(value) end
	if value == nil then return end -- Simulate an exhausted legacy query allowance.
	return logging
end
function hooksecurefunc(name, fn)
	assert(name == "LoggingCombat" and not hook)
	hook = fn
end
function debugstack() return "OtherAddon/Logging.lua:42" end
local now, timers = 100, {}
function GetTime() return now end
C_Timer = { After = function(delay, callback) timers[delay] = callback end }
for _, file in ipairs({ "ChronicleCompanionForever.lua", "MinimapButton.lua" }) do
	assert(loadfile(file))("ChronicleCompanionForever", addon)
end
ChronicleCompanionForeverDB = {}
local command = SlashCmdList.CHRONICLEFOREVER
local function output() return table.concat(messages, "\n") end
command("status")
assert(output():find("Molten Core") and output():find("raid") and not logging, "read-only status")
assert(not hook)
command("debug on")
messages = {}
LoggingCombat()
assert(#messages == 0, "ignore read-only calls")
LoggingCombat(false)
assert(output():find("OtherAddon") and output():find("false"))
assert(output():find("actual=false"))
messages = {}
command("status")
assert(output():find("logging=false"))
frames[1].OnEvent()
assert(output():find("cvar blocked") and output():find("Chronicle") and logging)
assert(output():find("+0.0s Initial request: enabled=true actual=true", 1, true), "label the initial request")
assert(not timers[1], "successful requests need no follow-up")
command("status")
assert(output():find("logging=true"), "status must ignore legacy throttling")
command("watchdog off")
assert(logging, "opting out should not stop a recording")
LoggingCombat(false)
frames[1].OnEvent()
assert(not logging, "zone events must respect the opt-out")
command("watchdog on")
assert(logging, "re-enabling should apply the current zone")
command("debug off")
messages = {}
LoggingCombat(false)
assert(#messages == 0)
command("debug on")
function LoggingCombat(value)
	if value ~= nil then error("logging blocked") end
	return false
end
frames[1].OnEvent()
assert(output():find("logging blocked"))
local writes = 0
logging = false
function LoggingCombat(value)
	if value ~= nil then writes = writes + 1 end
	if logging then return true end
end
messages, timers = {}, {}
frames[1].OnEvent()
assert(output():find("mismatch"))
logging = true
now = 101
timers[1]()
assert(output():find("+1.0s Initial request verification: enabled=true actual=true", 1, true))
assert(writes == 1, "verification must be read-only")
logging = false
now = 103.5
timers[3]()
assert(output():find("+3.5s Retry 1: enabled=true actual=false", 1, true))
now = 104.5
timers[1]()
assert(output():find("+4.5s Retry 1 verification: enabled=true actual=false", 1, true))
assert(writes == 2)
timers[6]()
local stale = timers[1]
frames[1].OnEvent()
messages = {}
stale()
assert(#messages == 0, "ignore checks from a previous transition")
command("debug off")
messages = {}
timers[1]()
assert(#messages == 0, "turning debug off cancels verification")
print("diagnostic tests passed")
