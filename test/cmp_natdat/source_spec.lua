local CmpNatDatSource = require("cmp_natdat.source")
local natdat_current_date_time = require("natdat.current_date_time")

local cmp_completion_extension = {
	kind_text = "NatDat",
	kind_hl_group = "CmpItemKindNatDat",
}

---Invokes the source the same way as nvim-cmp and blink.compat do.
---@param source CmpNatDatSource
---@param cursor_before_line string
---@return lsp.CompletionResponse[] responses One for each time the source invoked the callback
local function complete(source, cursor_before_line)
	local pattern = [[\%(]] .. source:get_keyword_pattern() .. [[\)\m$]]
	local keyword_start = vim.regex(pattern):match_str(cursor_before_line)

	local responses = {}
	source:complete({
		context = { cursor_before_line = cursor_before_line },
		offset = (keyword_start or cursor_before_line:len()) + 1,
	}, function(response)
		table.insert(responses, response)
	end)
	return responses
end

describe("CmpNatDatSource", function()
	local source = CmpNatDatSource.new(cmp_completion_extension)
	local original_get_current_date_time = natdat_current_date_time.get_current_date_time

	before_each(function()
		-- A Thursday
		natdat_current_date_time.get_current_date_time = function()
			return { year = 2023, month = 10, day_of_month = 12, hour = 20, minutes = 14 }
		end
	end)

	after_each(function()
		natdat_current_date_time.get_current_date_time = original_get_current_date_time
	end)

	it("is triggered by @", function()
		assert.are.same({ "@" }, source:get_trigger_characters())
	end)

	describe("complete", function()
		it("returns completion items for the text after @", function()
			local responses = complete(source, "Meeting @to 2pm")

			assert.are.same({
				{
					isIncomplete = true,
					items = {
						{
							label = "@today 2pm",
							filterText = "@today 2pm ",
							data = "2023-10-12 14:00",
							cmp = cmp_completion_extension,
						},
						{
							label = "@tomorrow 2pm",
							filterText = "@tomorrow 2pm ",
							data = "2023-10-13 14:00",
							cmp = cmp_completion_extension,
						},
					},
				},
			}, responses)
		end)

		for text, expected_date in pairs({
			["@now"] = "2023-10-12 20:14",
			["@yesterday"] = "2023-10-11",
			["@last Friday 2pm"] = "2023-10-06 14:00",
			["@Oct 8 2021"] = "2021-10-08",
			["@Oct 8"] = "2023-10-08",
			["@today 14:20"] = "2023-10-12 14:20",
			["@7:25"] = "2023-10-12 7:25",
			["@5pm"] = "2023-10-12 17:00",
		}) do
			it("resolves " .. text .. " to " .. expected_date, function()
				local responses = complete(source, text)

				assert.are.equal(1, #responses)
				assert.are.equal(1, #responses[1].items)
				assert.are.equal(expected_date, responses[1].items[1].data)
			end)
		end

		it("does not resolve a month without a day to a date", function()
			local responses = complete(source, "@October")

			assert.are.equal("@October", responses[1].items[1].label)
			assert.is_nil(responses[1].items[1].data)
		end)
	end)

	describe("complete with February 29", function()
		it("does not return a date that does not exist in the current year", function()
			assert.are.same({}, complete(source, "@Feb 29")[1].items)
			assert.are.same({}, complete(source, "@Feb 29 2pm")[1].items)
		end)

		it("returns the date when its year is a leap year", function()
			assert.are.equal("2024-02-29", complete(source, "@Feb 29 2024")[1].items[1].data)
		end)
	end)

	describe("complete without matches", function()
		local empty_response = { isIncomplete = true, items = {} }

		it("responds once when there is no @ before the cursor", function()
			assert.are.same({ empty_response }, complete(source, "today"))
		end)

		it("does not parse text that does not start with @", function()
			local responses = {}
			source:complete({ context = { cursor_before_line = " today" }, offset = 1 }, function(response)
				table.insert(responses, response)
			end)

			assert.are.same({ empty_response }, responses)
		end)

		it("responds once when the text is not a date", function()
			assert.are.same({ empty_response }, complete(source, "@foo"))
		end)

		it("responds once when only @ is typed", function()
			assert.are.same({ empty_response }, complete(source, "@"))
		end)
	end)

	describe("resolve", function()
		---@param completion_item lsp.CompletionItem
		---@return lsp.CompletionItem
		local function resolve(completion_item)
			local resolved_item
			source:resolve(completion_item, function(item)
				resolved_item = item
			end)
			return resolved_item
		end

		it("inserts the date", function()
			assert.are.same(
				{ label = "@today", data = "2023-10-12", insertText = "2023-10-12" },
				resolve({ label = "@today", data = "2023-10-12" })
			)
		end)

		it("replaces the text in an existing textEdit", function()
			local range = { start = { line = 0, character = 0 }, ["end"] = { line = 0, character = 6 } }

			assert.are.same(
				{ label = "@today", data = "2023-10-12", textEdit = { range = range, newText = "2023-10-12" } },
				resolve({ label = "@today", data = "2023-10-12", textEdit = { range = range, newText = "@today" } })
			)
		end)
	end)
end)
