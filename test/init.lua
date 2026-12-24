-- Inspired by https://github.com/folke/lazy.nvim/blob/main/tests/init.lua

local M = {}

function M.root(root)
	local f = debug.getinfo(1, "S").source:sub(2)
	return vim.fn.fnamemodify(f, ":p:h:h") .. "/" .. (root or "")
end

---@param plugin string
---@param opts { optional: boolean?, branch: string? }? `optional` plugins are
---downloaded, but only loaded after `:packadd`
function M.load(plugin, opts)
	opts = opts or {}
	local name = plugin:match("[^/]*/(.*)")
	local package_root = M.root(".tests/site/pack/deps/" .. (opts.optional and "opt/" or "start/"))
	if vim.uv.fs_stat(package_root .. name) then
		return
	end

	print("Installing " .. plugin)
	vim.fn.mkdir(package_root, "p")
	local command = { "git", "clone", "--depth=1" }
	if opts.branch then
		vim.list_extend(command, { "--branch", opts.branch })
	end
	vim.list_extend(command, { "https://github.com/" .. plugin .. ".git", package_root .. name })

	local output = vim.fn.system(command)
	if vim.v.shell_error ~= 0 then
		error("Could not install " .. plugin .. ": " .. output)
	end
end

function M.setup()
	vim.cmd([[set runtimepath=$VIMRUNTIME]])
	vim.opt.runtimepath:append(M.root())
	vim.opt.packpath = { M.root(".tests/site") }
	M.load("nvim-lua/plenary.nvim")
	-- NOTE: used in integration tests. They cannot be loaded at the same time,
	-- because blink.compat provides its own `cmp` module.
	M.load("hrsh7th/nvim-cmp", { optional = true })
	M.load("Saghen/blink.cmp", { optional = true, branch = "v1" })
	M.load("Saghen/blink.compat", { optional = true })
	vim.env.XDG_CONFIG_HOME = M.root(".tests/config")
	vim.env.XDG_DATA_HOME = M.root(".tests/data")
	vim.env.XDG_STATE_HOME = M.root(".tests/state")
	vim.env.XDG_CACHE_HOME = M.root(".tests/cache")
end

M.setup()
