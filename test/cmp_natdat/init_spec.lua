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
	---@param text string?
	local function get_completion_item(text)
		text = text or "@today"
		local completion_item
		registered_sources.natdat:complete({
			context = { cursor_before_line = text },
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

	describe("formatter", function()
		local function format_date(date)
			return string.format("%02d/%02d/%d", date.day, date.month, date.year)
		end

		local function format_time(time)
			return string.format("%02dh%02d", time.hour, time.minutes)
		end

		it("formats the date and time", function()
			cmp_natdat.setup({ formatter = { format_date = format_date, format_time = format_time } })

			assert.are.equal("08/10/2021", get_completion_item("@Oct 8 2021").data)
			assert.are.equal("08/10/2021 07h25", get_completion_item("@Oct 8 2021 7:25").data)
			assert.are.equal("08/10/2021 14h00", get_completion_item("@Oct 8 2021 2pm").data)
			assert.are.equal("@October 8 2021 2pm", get_completion_item("@Oct 8 2021 2pm").label)
		end)

		it("is used for every kind of item", function()
			cmp_natdat.setup({
				formatter = {
					format_date = function()
						return "DATE"
					end,
					format_time = function()
						return "TIME"
					end,
				},
			})

			for text, expected in pairs({
				["@tomorrow"] = "DATE",
				["@last Monday"] = "DATE",
				["@last Monday 2pm"] = "DATE TIME",
				["@now"] = "DATE TIME",
				["@7:25"] = "DATE TIME",
			}) do
				assert.are.equal(expected, get_completion_item(text).data)
			end
			assert.is_nil(get_completion_item("@October").data)
		end)

		it("uses the default format for missing functions", function()
			cmp_natdat.setup({ formatter = { format_date = format_date } })
			assert.are.equal("08/10/2021 7:25", get_completion_item("@Oct 8 2021 7:25").data)

			cmp_natdat.setup({ formatter = { format_time = format_time } })
			assert.are.equal("2021-10-08 07h25", get_completion_item("@Oct 8 2021 7:25").data)
		end)
	end)
end)
