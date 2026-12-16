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
function LoggingCombat(value)
	if value ~= nil then logging = value end
	if hook then hook(value) end
	if not logging then return end -- The client can return zero values when off.
	return logging
end
function hooksecurefunc(name, fn)
	assert(name == "LoggingCombat" and not hook)
	hook = fn
end
function debugstack() return "OtherAddon/Logging.lua:42" end
C_Timer = { After = function() end }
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
function LoggingCombat() return false end
frames[1].OnEvent()
assert(output():find("mismatch"))
print("diagnostic tests passed")
