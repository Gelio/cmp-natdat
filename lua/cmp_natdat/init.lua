local M = {}

local cmp_natdat_common = require("cmp_natdat.common")
local cmp_natdat_config = require("cmp_natdat.config")

---@param highlight_group string
local function set_completion_highlight_group(highlight_group)
	local GLOBAL_HIGHLIGHT_NAMESPACE = 0

	vim.api.nvim_set_hl(
		GLOBAL_HIGHLIGHT_NAMESPACE,
		cmp_natdat_common.COMPLETION_HIGHLIGHT_GROUP,
		{ link = highlight_group }
	)
end

---@param config cmp_natdat.Config?
function M.setup(config)
	config = config or {}

	---@type cmp_natdat.FullConfig
	local full_config = vim.tbl_deep_extend("force", cmp_natdat_config.default, config)

	set_completion_highlight_group(full_config.highlight_group)
	-- NOTE: `:colorscheme` clears highlight groups, so the link has to be restored
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = vim.api.nvim_create_augroup("cmp_natdat", { clear = true }),
		callback = function()
			set_completion_highlight_group(full_config.highlight_group)
		end,
	})

	---@type lsp.internal.CmpCompletionExtension
	local cmp_completion_extension = {
		kind_text = full_config.cmp_kind_text,
		kind_hl_group = cmp_natdat_common.COMPLETION_HIGHLIGHT_GROUP,
	}

	---blink.cmp ignores `cmp_completion_extension` and reads these fields instead.
	---Only options set explicitly are passed, so by default blink.cmp uses its own
	---label and highlight group.
	---@type cmp_natdat.BlinkKind
	local blink_kind = {
		kind_name = config.cmp_kind_text,
		kind_hl = config.highlight_group and cmp_natdat_common.COMPLETION_HIGHLIGHT_GROUP,
	}

	local source = require("cmp_natdat.source").new(cmp_completion_extension, blink_kind, full_config.formatter)
	require("cmp").register_source("natdat", source)
end

return M
