---cmp_natdat configuration accepted by the .setup() function.
---@class cmp_natdat.Config
---An existing highlight group to use for the cmp_natdat completions in the
---nvim-cmp popup
---@field highlight_group string?
---Text to use for the labels of cmp_natdat completions in the nvim-cmp popup
---@field cmp_kind_text string?
---Functions that format the inserted text. Missing ones use the default format.
---@field formatter cmp_natdat.PartialFormatter?

---@class cmp_natdat.Date
---@field year integer
---@field month integer From 1 to 12
---@field day integer

---@class cmp_natdat.Time
---@field hour integer From 0 to 23
---@field minutes integer

---@class cmp_natdat.PartialFormatter
---@field format_date (fun(date: cmp_natdat.Date): string)?
---@field format_time (fun(time: cmp_natdat.Time): string)?

---@class cmp_natdat.Formatter
---@field format_date fun(date: cmp_natdat.Date): string
---@field format_time fun(time: cmp_natdat.Time): string

---Full cmp_natdat configuration
---@class cmp_natdat.FullConfig
---@field highlight_group string
---@field cmp_kind_text string
---@field formatter cmp_natdat.Formatter

---@type cmp_natdat.FullConfig
local default_config = {
	highlight_group = "CmpItemKindText",
	cmp_kind_text = "Text",
	formatter = {
		format_date = function(date)
			return string.format("%d-%02d-%02d", date.year, date.month, date.day)
		end,
		format_time = function(time)
			return string.format("%d:%02d", time.hour, time.minutes)
		end,
	},
}

return {
	default = default_config,
}
