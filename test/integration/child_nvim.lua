---A separate Neovim process, controlled over RPC. Allows testing with a real
---completion plugin and real key presses.
---@class test.ChildNvim
---@field private channel integer
local ChildNvim = {}
ChildNvim.__index = ChildNvim

local TIMEOUT_MS = 5000

---@param packages string[] optional packages to load
---@param setup string Lua code that configures the completion plugin. It must
---define `_G.get_labels`, which returns the labels of the visible completions.
---@return test.ChildNvim
function ChildNvim.start(packages, setup)
	local channel = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "--clean", "-n" }, { rpc = true })
	assert(channel > 0, "Could not start Neovim")
	local child = setmetatable({ channel = channel }, ChildNvim)

	child:lua(
		[[
			local packpath, root, packages = ...
			vim.opt.packpath = { packpath }
			vim.opt.runtimepath:append(root)
			for _, package in ipairs(packages) do
				vim.cmd.packadd(package)
			end
		]],
		vim.o.packpath,
		vim.fn.getcwd(),
		packages
	)
	child:lua(setup)

	return child
end

---@param code string
---@param ... unknown
---@return unknown
function ChildNvim:lua(code, ...)
	return vim.rpcrequest(self.channel, "nvim_exec_lua", code, { ... })
end

---@param keys string
function ChildNvim:input(keys)
	vim.rpcrequest(self.channel, "nvim_input", keys)
end

---Waits until `code` returns `expected`. Fails with a diff if it does not.
---@param expected unknown
---@param code string
function ChildNvim:expect(expected, code)
	local actual
	vim.wait(TIMEOUT_MS, function()
		actual = self:lua(code)
		return vim.deep_equal(expected, actual)
	end, 10)
	assert.are.same(expected, actual)
end

---Types `text` into an empty buffer, one character at a time, as a user would.
---@param text string
function ChildNvim:type(text)
	self:input("<Esc>")
	self:expect("n", "return vim.api.nvim_get_mode().mode")
	self:lua("vim.api.nvim_buf_set_lines(0, 0, -1, true, {})")
	self:input("i")
	for index = 1, text:len() do
		self:input(text:sub(index, index))
		self:expect(text:sub(1, index), "return vim.api.nvim_get_current_line()")
	end
end

---Types `text`, accepts the only completion, and checks the resulting line.
---@param text string
---@param label string
---@param expected_line string
function ChildNvim:expect_completion(text, label, expected_line)
	self:type(text)
	self:expect({ label }, "return get_labels()")
	self:input("<C-y>")
	self:expect(expected_line, "return vim.api.nvim_get_current_line()")
end

function ChildNvim:stop()
	vim.fn.jobstop(self.channel)
end

return ChildNvim
