local natdat_date = require("natdat.date")
local Result = require("tluser")

describe("month", function()
	it("matches 'January'", function()
		local text = "January"
		local result = natdat_date.month({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = text:len() + 1,
				},
				output = {
					natdat_date.Month.new(1),
				},
			}),
			result
		)
	end)

	it("matches 'Jan'", function()
		local text = "Jan"
		local result = natdat_date.month({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = text:len() + 1,
				},
				output = {
					natdat_date.Month.new(1),
				},
			}),
			result
		)
	end)

	it("matches 'J and some more'", function()
		local text = "J and some more"
		local result = natdat_date.month({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = 2,
				},
				output = {
					natdat_date.Month.new(1),
					natdat_date.Month.new(6),
					natdat_date.Month.new(7),
				},
			}),
			result
		)
	end)

	it("returns an error when no month can be matched", function()
		local text = "and some more"
		local result = natdat_date.month({
			text = text,
			offset = 1,
		})

		assert.is_true(result:is_err())
	end)
end)

describe("absolute_date", function()
	it("matches '10 2023'", function()
		local text = "10 2023"
		local month = natdat_date.Month.new(10)
		local result = natdat_date.absolute_date({ month })({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = text:len() + 1,
				},
				output = {
					natdat_date.AbsoluteDate.new(10, month, 2023),
				},
			}),
			result
		)
	end)

	it("matches '10'", function()
		local text = "10"
		local month = natdat_date.Month.new(10)
		local result = natdat_date.absolute_date({ month })({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = text:len() + 1,
				},
				output = {
					natdat_date.AbsoluteDate.new(10, month, nil),
				},
			}),
			result
		)
	end)

	it("matches '10 14:' without parsing the '14:' as part of year", function()
		local text = "10 14:"
		local month = natdat_date.Month.new(10)
		local result = natdat_date.absolute_date({ month })({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = 3,
				},
				output = {
					natdat_date.AbsoluteDate.new(10, month, nil),
				},
			}),
			result
		)
	end)

	it("matches '10 14p' without parsing the '14p' as part of year", function()
		local text = "10 14p"
		local month = natdat_date.Month.new(10)
		local result = natdat_date.absolute_date({ month })({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = 3,
				},
				output = {
					natdat_date.AbsoluteDate.new(10, month, nil),
				},
			}),
			result
		)
	end)

	it("matches '10'", function()
		local text = "10"
		local month = natdat_date.Month.new(10)
		local result = natdat_date.absolute_date({ month })({
			text = text,
			offset = 1,
		})

		assert.are.same(
			Result.ok({
				input = {
					text = text,
					offset = text:len() + 1,
				},
				output = {
					natdat_date.AbsoluteDate.new(10, month, nil),
				},
			}),
			result
		)
	end)

	it("does not match '14:'", function()
		local text = "14:"
		local month = natdat_date.Month.new(10)
		local result = natdat_date.absolute_date({ month })({
			text = text,
			offset = 1,
		})

		assert.is_true(result:is_err())
	end)

	---@param text string
	---@param months natdat.Month[]
	local function parse(text, months)
		return natdat_date.absolute_date(months)({ text = text, offset = 1 })
	end

	it("only matches months that have the given day", function()
		local january, june, july = natdat_date.Month.new(1), natdat_date.Month.new(6), natdat_date.Month.new(7)

		assert.are.same({
			natdat_date.AbsoluteDate.new(31, january, nil),
			natdat_date.AbsoluteDate.new(31, july, nil),
		}, parse("31", { january, june, july }).value.output)
	end)

	it("does not match days that do not exist", function()
		local february, october = natdat_date.Month.new(2), natdat_date.Month.new(10)

		assert.is_true(parse("0", { october }):is_err())
		assert.is_true(parse("32", { october }):is_err())
		assert.is_true(parse("30", { february }):is_err())
	end)

	it("matches February 29 only in leap years, or without a year", function()
		local february = natdat_date.Month.new(2)

		assert.is_true(parse("29", { february }):is_ok())
		assert.is_true(parse("29 2024", { february }):is_ok())
		assert.is_true(parse("29 2000", { february }):is_ok())
		assert.is_true(parse("29 2023", { february }):is_err())
		assert.is_true(parse("29 2100", { february }):is_err())
	end)
end)

describe("AbsoluteDate", function()
	describe("is_valid", function()
		it("uses the default year when the date does not have one", function()
			local february_29 = natdat_date.AbsoluteDate.new(29, natdat_date.Month.new(2), nil)

			assert.is_true(february_29:is_valid(2024))
			assert.is_false(february_29:is_valid(2023))
		end)

		it("prefers the year of the date", function()
			local february_29_2024 = natdat_date.AbsoluteDate.new(29, natdat_date.Month.new(2), 2024)

			assert.is_true(february_29_2024:is_valid(2023))
		end)
	end)
end)
