local cmp_natdat = require("cmp_natdat")

describe("setup", function()
	local original_cmp = package.loaded.cmp
	local registered_sources

	before_each(function()
		registered_sources = {}
		package.loaded.cmp = {
			register_source = function(name, source)
				registered_sources[name] = source
			end,
		}
	end)

	after_each(function()
		package.loaded.cmp = original_cmp
	end)

	---@return table
	local function get_completion_item()
		local completion_item
		registered_sources.natdat:complete({
			context = { cursor_before_line = "@today" },
			offset = 1,
		}, function(response)
			completion_item = response.items[1]
		end)
		return completion_item
	end

	local function get_highlight()
		return vim.api.nvim_get_hl(0, { name = "CmpItemKindNatDat" })
	end

	it("registers the source with the default options", function()
		cmp_natdat.setup()

		local completion_item = get_completion_item()
		assert.are.same({ kind_text = "Text", kind_hl_group = "CmpItemKindNatDat" }, completion_item.cmp)
		assert.is_nil(completion_item.kind_name)
		assert.is_nil(completion_item.kind_hl)
		assert.are.equal("CmpItemKindText", get_highlight().link)
	end)

	it("uses the provided options", function()
		cmp_natdat.setup({ cmp_kind_text = "NatDat", highlight_group = "BlinkCmpKindText" })

		local completion_item = get_completion_item()
		assert.are.same({ kind_text = "NatDat", kind_hl_group = "CmpItemKindNatDat" }, completion_item.cmp)
		assert.are.equal("NatDat", completion_item.kind_name)
		assert.are.equal("CmpItemKindNatDat", completion_item.kind_hl)
		assert.are.equal("BlinkCmpKindText", get_highlight().link)
	end)

	it("keeps the highlight group after changing the colorscheme", function()
		cmp_natdat.setup({ highlight_group = "BlinkCmpKindText" })

		vim.cmd.colorscheme("habamax")

		assert.are.equal("BlinkCmpKindText", get_highlight().link)
	end)

	it("uses the latest options when called multiple times", function()
		cmp_natdat.setup({ highlight_group = "Red" })
		cmp_natdat.setup({ highlight_group = "Blue" })

		vim.cmd.colorscheme("habamax")

		assert.are.equal("Blue", get_highlight().link)
	end)
end)
