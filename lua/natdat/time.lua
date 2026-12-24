local pbranch = require("pcomb.branch")
local pcombinator = require("pcomb.combinator")
local psequence = require("pcomb.sequence")
local pcharacter = require("pcomb.character")
local pnil = require("pcomb.nil")

local natdat_prefix = require("natdat.prefix")

local Result = require("tluser")

local M = {}

---@alias natdat.AMPM
---| "am"
---| "pm"

---@type pcomb.Parser<natdat.AMPM>
M.am_pm = pcombinator.map(
	pcombinator.map_res(pcharacter.alpha1, natdat_prefix.prefixes({ "am", "pm" })),
	---@param am_or_pm (natdat.AMPM)[]
	function(am_or_pm)
		assert(#am_or_pm == 1, "There is no shared prefix between 'am' and 'pm', so only one should be matched.")

		return am_or_pm[1]
	end
)

---@alias natdat.Time natdat.Time24H | natdat.TimeAMPM

---@class natdat.Time24H
---@field type "24h"
---@field hour integer Between 0 and 24
---@field minutes integer?
M.Time24H = {}
M.Time24H.__index = M.Time24H

---@param hour integer
---@param minutes integer?
function M.Time24H.new(hour, minutes)
	---@type natdat.Time24H
	local time = {
		type = "24h",
		hour = hour,
		minutes = minutes,
	}
	return setmetatable(time, M.Time24H)
end

function M.Time24H:format_iso()
	return string.format("%d:%02d", self.hour, self.minutes or 0)
end

function M.Time24H:to_24h_time()
	return self
end

function M.Time24H:format_original()
	return self:format_iso()
end

---@class natdat.TimeAMPM
---@field type "am/pm"
---@field hour integer Between 0 and 12
---@field minutes integer?
---@field am_pm natdat.AMPM
M.TimeAMPM = {}
M.TimeAMPM.__index = M.TimeAMPM

---@param hour integer
---@param minutes integer?
---@param am_pm natdat.AMPM
function M.TimeAMPM.new(hour, minutes, am_pm)
	---@type natdat.TimeAMPM
	local time = {
		type = "am/pm",
		hour = hour,
		minutes = minutes,
		am_pm = am_pm,
	}
	return setmetatable(time, M.TimeAMPM)
end

function M.TimeAMPM:format_original()
	local minutes_part = ""
	if self.minutes ~= nil then
		minutes_part = string.format(":%02d", self.minutes)
	end

	return self.hour .. minutes_part .. self.am_pm
end

---@param hour number
---@return number
local function to_pm_hour(hour)
	if hour == 12 then
		return 12
	else
		return hour + 12
	end
end

---@param hour number
---@return number
local function to_am_hour(hour)
	if hour == 12 then
		return 0
	else
		return hour
	end
end

function M.TimeAMPM:to_24h_time()
	local hour_24h = self.am_pm == "am" and to_am_hour(self.hour) or to_pm_hour(self.hour)

	return M.Time24H.new(hour_24h, self.minutes)
end

function M.TimeAMPM:format_iso()
	return self:to_24h_time():format_iso()
end

---@param hour integer
---@param minutes integer | pcomb.NIL
---@param am_pm natdat.AMPM | pcomb.NIL
---@return tluser.Result<natdat.Time24H | natdat.TimeAMPM, string>
local function create_time(hour, minutes, am_pm)
	if hour >= 24 then
		return Result.err("Hour " .. hour .. " is too large. It must be less than 24")
	end

	if not pnil.is_NIL(minutes) and minutes >= 60 then
		return Result.err("Minutes " .. minutes .. " is too large. It must be less than 60")
	end

	if pnil.is_NIL(am_pm) then
		local time_24h = M.Time24H.new(hour, pnil.NIL_to_nil(minutes))
		return Result.ok(time_24h)
	end

	if hour > 12 then
		return Result.err("Hour " .. hour .. " is too large for an AM/PM hour. It must be at most 12")
	end

	local time_am_pm = M.TimeAMPM.new(hour, pnil.NIL_to_nil(minutes), am_pm)
	return Result.ok(time_am_pm)
end

local opt_am_pm = pcombinator.opt(psequence.preceded(pcharacter.multispace0, M.am_pm))

---@type pcomb.Parser<natdat.Time24H | natdat.TimeAMPM>
M.time = pcombinator.map_res(
	psequence.sequence({
		pcharacter.integer,
		pcombinator.opt(psequence.preceded(pcharacter.tag(":"), pcharacter.integer)),
		opt_am_pm,
	}),
	---@param results { [1]: integer, [2]: integer | pcomb.NIL, [3]: natdat.AMPM | pcomb.NIL }
	function(results)
		return create_time(results[1], results[2], results[3])
	end
)

---@type pcomb.Parser<natdat.Time24H | natdat.TimeAMPM>
local time_without_colon = pcombinator.map_res(
	psequence.sequence({
		-- 3 or 4 digits, not followed by another digit or a colon
		pcharacter.regexp("%d%d?%d%d%f[^%d:]"),
		opt_am_pm,
	}),
	---@param results { [1]: string, [2]: natdat.AMPM | pcomb.NIL }
	function(results)
		local digits = results[1]
		local hour = assert(tonumber(digits:sub(1, -3)))
		local minutes = assert(tonumber(digits:sub(-2)))

		return create_time(hour, minutes, results[2])
	end
)

---Like `M.time`, but the colon can be skipped, e.g. `725` is 7:25.
---
---Use only where a time is expected. After an absolute date, a number without a
---colon could also be a year.
---@type pcomb.Parser<natdat.Time24H | natdat.TimeAMPM>
M.time_with_opt_colon = pbranch.alt({ time_without_colon, M.time })

return M
