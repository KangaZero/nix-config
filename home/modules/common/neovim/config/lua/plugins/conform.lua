vim.pack.add({
	"https://github.com/stevearc/conform.nvim",
})

-- Biome first (conform resolves the project's node_modules/.bin/biome, so the
-- repo's pinned version and biome.json apply), Prettier where there is none.
-- A fresh table per filetype, so no two entries share one.
local function web()
	return { "biome", "prettier", stop_after_first = true }
end

---@type conform.setupOpts
local opts = {
	-- Every conform.format() call (save, <leader>fF) falls back to the LSP only
	-- for filetypes with no entry below.
	default_format_opts = { lsp_format = "fallback" },
	formatters_by_ft = {
		lua = { "stylua" },
		python = { "ruff", lsp_format = "fallback" },
		-- Conform will run multiple formatters sequentially
		-- python = { "isort", "black" },
		-- You can customize some of the format options for the filetype (:help conform.format)
		rust = { "rustfmt", lsp_format = "fallback" },
		-- Conform will run the first available formatter
		javascript = web(),
		javascriptreact = web(),
		typescript = web(),
		typescriptreact = web(),
		json = web(),
		jsonc = web(),
		css = web(),
		nix = { "nixfmt" },
	},
}
require("conform").setup(opts)
