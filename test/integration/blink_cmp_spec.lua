local ChildNvim = dofile("test/integration/child_nvim.lua")

describe("blink.cmp with blink.compat", function()
	local child

	---@param options string Lua code of the options passed to cmp_natdat
	local function start(options)
		child = ChildNvim.start(
			{ "blink.cmp", "blink.compat" },
			([[
			require("blink.compat").setup({})
			require("cmp_natdat").setup(%s)

			local blink = require("blink.cmp")
			blink.setup({
				-- NOTE: does not require downloading a binary
				fuzzy = { implementation = "lua" },
				completion = {
					menu = { draw = { columns = { { "label" }, { "kind_icon", "kind" } } } },
				},
				sources = {
					default = { "natdat" },
					providers = {
						natdat = { name = "natdat", module = "blink.compat.source" },
					},
				},
			})

			function _G.get_labels()
				return vim.tbl_map(function(item)
					return item.label
				end, blink.is_visible() and blink.get_items() or {})
			end
		]]):format(options)
		)
	end

	before_each(function()
		start([[{ cmp_kind_text = "NatDat", highlight_group = "BlinkCmpKindText" }]])
	end)

	after_each(function()
		child:stop()
	end)

	it("inserts the ISO date", function()
		child:expect_completion("On @Oct 8 2021", "@October 8 2021", "On 2021-10-08")
	end)

	it("inserts the ISO date and time", function()
		child:expect_completion("@Oct 8 2021 2pm", "@October 8 2021 2pm", "2021-10-08 14:00")
	end)

	it("completes a time without a colon", function()
		child:type("@today 725")
		child:expect({ "@today 7:25" }, "return get_labels()")
		child:type("@tomorrow 1420")
		child:expect({ "@tomorrow 14:20" }, "return get_labels()")
	end)

	it("shows completions again once a partially typed date becomes valid", function()
		child:type("@Feb 29 202")
		child:expect({}, "return get_labels()")
		child:input("4")
		child:expect({ "@February 29 2024" }, "return get_labels()")
	end)

	it("shows the configured kind in the menu", function()
		child:type("@tomorrow")
		child:expect({ "@tomorrow" }, "return get_labels()")

		child:expect(
			true,
			[[
				local window = require("blink.cmp.completion.windows.menu").win:get_win()
				if window == nil then
					return false
				end
				local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(window), 0, -1, true)
				return lines[1]:find("NatDat", 1, true) ~= nil
			]]
		)
	end)

	it("inserts text from a custom formatter", function()
		child:stop()
		start([[{
			formatter = {
				format_date = function(date)
					return string.format("%02d/%02d/%d", date.day, date.month, date.year)
				end,
			},
		}]])

		child:expect_completion("On @Oct 8 2021 2pm", "@October 8 2021 2pm", "On 08/10/2021 14:00")
	end)
end)
