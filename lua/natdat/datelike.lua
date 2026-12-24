local M = {}

local natdat_date = require("natdat.date")
local natdat_day_of_week = require("natdat.day_of_week")
local natdat_relative_day = require("natdat.relative_day")
local natdat_time = require("natdat.time")

local pcharacter = require("pcomb.character")
local pcombinator = require("pcomb.combinator")
local pnil = require("pcomb.nil")
local psequence = require("pcomb.sequence")

---@alias natdat.Datelike
--- | natdat.AbsoluteDate
--- | natdat.DayOfWeek
--- | natdat.RelativeDay

---@class natdat.DatelikeAndTime
---@field datelike natdat.Datelike
---@field time natdat.Time
M.DatelikeAndTime = {}
M.DatelikeAndTime.__index = M.DatelikeAndTime

---@param datelike natdat.Datelike
---@param time natdat.Time
function M.DatelikeAndTime.new(datelike, time)
	---@type natdat.DatelikeAndTime
	local datelike_and_time = {
		datelike = datelike,
		time = time,
	}
	return setmetatable(datelike_and_time, M.DatelikeAndTime)
end

function M.DatelikeAndTime:format_original()
	local formatted_time = ""
	if self.time ~= nil then
		formatted_time = " " .. self.time:format_original()
	end

	return self.datelike:format_original() .. formatted_time
end

---@param current_date_time natdat.CurrentDateTime
function M.DatelikeAndTime:format_iso(current_date_time)
	local formatted_time = ""
	if self.time ~= nil then
		formatted_time = " " .. self.time:format_iso()
	end

	return self.datelike:format_iso(current_date_time) .. formatted_time
end

---Adds `time` to each of the `datelikes`, if there is any time.
---@param datelikes natdat.Datelike[]
---@param time pcomb.NIL | natdat.Time
---@return natdat.Datelike[] | natdat.DatelikeAndTime[]
local function add_opt_time(datelikes, time)
	if pnil.is_NIL(time) then
		return datelikes
	end

	return vim.tbl_map(function(datelike)
		return M.DatelikeAndTime.new(datelike, time)
	end, datelikes)
end

---@param datelikes_parser pcomb.Parser<natdat.Datelike[]>
---@return pcomb.Parser<natdat.Datelike[] | natdat.DatelikeAndTime[]>
local function datelikes_and_opt_time(datelikes_parser)
	return pcombinator.map(
		psequence.sequence({
			datelikes_parser,
			pcombinator.opt(psequence.preceded(pcharacter.multispace0, natdat_time.time_with_opt_colon)),
		}),
		---@param results { [1]: natdat.Datelike[], [2]: pcomb.NIL | natdat.Time }
		function(results)
			return add_opt_time(results[1], results[2])
		end
	)
end

---Month -> (AbsoluteDate + Time?)
---@type pcomb.Parser<natdat.Month[] | natdat.AbsoluteDate[] | natdat.DatelikeAndTime[]>
M.starting_with_month = pcombinator.flat_map(
	natdat_date.month,
	---@param months natdat.Month[]
	function(months)
		return pcombinator.map(
			pcombinator.opt(psequence.sequence({
				natdat_date.absolute_date(months),
				pcombinator.opt(psequence.preceded(pcharacter.multispace1, natdat_time.time)),
			})),
			---@param results pcomb.NIL | { [1]: natdat.AbsoluteDate[], [2]: pcomb.NIL | natdat.Time }
			---@return natdat.Month[] | natdat.AbsoluteDate[] | natdat.DatelikeAndTime[]
			function(results)
				if pnil.is_NIL(results) then
					return months
				end

				return add_opt_time(results[1], results[2])
			end
		)
	end
)

--- DayOfWeek + Time?
---@type pcomb.Parser<natdat.DayOfWeek[] | natdat.DatelikeAndTime[]>
M.day_of_week_and_opt_time = datelikes_and_opt_time(natdat_day_of_week.day_of_week)

--- RelativeDay + Time?
---@type pcomb.Parser<natdat.RelativeDay[] | natdat.DatelikeAndTime[]>
M.relative_day_and_opt_time = datelikes_and_opt_time(natdat_relative_day.relative_day)

return M
