---Fields of a completion item that blink.cmp uses to show its kind
---@class cmp_natdat.BlinkKind
---@field kind_name string?
---@field kind_hl string?

---@class CmpNatDatSource
---@field private cmp_completion_extension lsp.internal.CmpCompletionExtension
---@field private blink_kind cmp_natdat.BlinkKind
local CmpNatDatSource = {}
CmpNatDatSource.__index = CmpNatDatSource

---@param cmp_completion_extension lsp.internal.CmpCompletionExtension
---@param blink_kind cmp_natdat.BlinkKind?
function CmpNatDatSource.new(cmp_completion_extension, blink_kind)
	---@type CmpNatDatSource
	local source = {
		cmp_completion_extension = cmp_completion_extension,
		blink_kind = blink_kind or {},
	}

	return setmetatable(source, CmpNatDatSource)
end

function CmpNatDatSource:get_debug_name()
	return "natdat"
end

local prefix = "@"

local natdat = require("natdat")
local natdat_date = require("natdat.date")
local natdat_current_date_time = require("natdat.current_date_time")

---February 29 does not exist if the current year, which is used when the user
---does not provide one, is not a leap year.
---@param current_date_time natdat.CurrentDateTime
---@param item natdat.Item
---@return boolean
local function exists_in_current_year(current_date_time, item)
	local datelike = item.datelike or item

	return getmetatable(datelike) ~= natdat_date.AbsoluteDate or datelike:is_valid(current_date_time.year)
end

---@param current_date_time natdat.CurrentDateTime
---@param item natdat.Item
---@return lsp.CompletionItem
local function natdat_item_to_completion_item(current_date_time, item)
	---@type string?
	local iso_date_time = nil

	-- NOTE: just `Month`s do not resolve to any ISO date time, because the date is not clear
	if getmetatable(item) ~= natdat_date.Month then
		iso_date_time = item:format_iso(current_date_time)
	end

	local label = prefix .. item:format_original()

	---@type lsp.CompletionItem
	local completion_item = {
		label = label,
		data = iso_date_time,
		-- NOTE: extra space to keep the results when the user is still typing
		-- their parts
		filterText = label .. " ",
	}

	return completion_item
end

---@param params cmp.SourceCompletionApiParams
---@param callback fun(response: lsp.CompletionResponse|nil)
function CmpNatDatSource:complete(params, callback)
	local input = string.sub(params.context.cursor_before_line, params.offset)

	if not vim.startswith(input, prefix) then
		return callback({ isIncomplete = true, items = {} })
	end

	local input_without_prefix = string.sub(input, string.len(prefix) + 1)

	local current_date_time = natdat_current_date_time.get_current_date_time()
	local results = vim.tbl_filter(function(item)
		return exists_in_current_year(current_date_time, item)
	end, natdat.parse(input_without_prefix))

	callback({
		isIncomplete = true,
		items = vim.tbl_map(function(item)
			local completion_item = natdat_item_to_completion_item(current_date_time, item)
			completion_item.cmp = self.cmp_completion_extension
			return vim.tbl_extend("error", completion_item, self.blink_kind)
		end, results),
	})
end

---@param completion_item lsp.CompletionItem
---@param callback fun(completion_item: lsp.CompletionItem|nil)
function CmpNatDatSource:resolve(completion_item, callback)
	if completion_item.textEdit ~= nil then
		-- NOTE:: this branch is executed in blink.compat layer, which creates the
		-- `textEdit` itself
		-- https://github.com/Saghen/blink.compat/blob/5ca8848c8cc32abdc980e5db4f0eb7bb8fbf84dc/lua/blink/compat/source.lua#L95
		callback(vim.tbl_deep_extend("force", completion_item, {
			textEdit = {
				newText = completion_item.data,
			},
		}))
	else
		callback(vim.tbl_extend("force", completion_item, {
			insertText = completion_item.data,
		}))
	end
end

function CmpNatDatSource:get_trigger_characters()
	return { prefix }
end

function CmpNatDatSource:get_keyword_pattern()
	-- NOTE: allow spaces in completed text
	return prefix .. [[\(\k\| \|:\)*]]
end

return CmpNatDatSource
