-- INFO: On NixOS, LSP servers/formatters are managed by Nix (neovim.nix home.packages).
-- Mason is kept for its UI but skips ensure_installed — binaries come from PATH.
-- On other systems, Mason installs everything as normal.
local is_nixos = vim.uv.fs_stat("/etc/NIXOS") ~= nil

require("mason").setup()

-- NOTE: mason-lspconfig `ensure_installed` accepts LSP server names ONLY.
-- `stylua` is a formatter, not a server -> it was rejected here. Moved to the
-- mason-registry block below. With mason-lspconfig v2, `automatic_enable`
-- defaults to true, so every installed server is auto-enabled via
-- `vim.lsp.enable()`; explicit enables below are redundant but harmless.
require("mason-lspconfig").setup({
	-- On NixOS every binary is on PATH from Nix, so Mason installs nothing.
	-- Off NixOS, Mason installs this set. The native TS 7 server is not here: it
	-- ships as `tsc` in the `typescript` package, which Mason does not carry, so
	-- off NixOS the TS server is always vtsls.
	ensure_installed = is_nixos and {} or {
		"lua_ls",
		"bashls",
		"pyright",
		"ruff",
		"clangd",
		"vtsls",
		"cssls",
		"jsonls",
		"biome",
		"eslint",
		"tailwindcss",
		"rust_analyzer",
		"html",
	},
	-- vtsls is enabled by hand below, so stop automatic_enable from attaching it
	-- and duplicating diagnostics. `tsc` needs no exclusion: Mason cannot install
	-- it, so automatic_enable never sees it.
	automatic_enable = { exclude = { "vtsls" } },
})

-- Non-LSP tools (formatters/linters) that mason-lspconfig can't install.
-- conform.nvim needs stylua on PATH; mason adds its bin dir to PATH.
if not is_nixos then
	local ensure_tools = { "stylua" }
	local ok_registry, registry = pcall(require, "mason-registry")
	if ok_registry then
		registry.refresh(function()
			for _, name in ipairs(ensure_tools) do
				local ok_pkg, pkg = pcall(registry.get_package, name)
				if ok_pkg and not pkg:is_installed() then
					pkg:install()
				end
			end
		end)
	end
end
-- lsp configs
-- vim.lsp.config("lua_ls", {
-- 	settings = {
-- 		Lua = {
-- 			diagnostics = { globals = { "vim", "require" } },
-- 			workspace = {
-- 				checkThirdParty = true,
-- 				library = vim.api.nvim_get_runtime_file("", true)
-- 			},
-- 			telemetry = { enable = false },
-- 		},
-- 	},
-- })
vim.lsp.config("lua_ls", {
	on_init = function(client)
		client.server_capabilities.documentFormattingProvider = false
		if client.workspace_folders then
			local path = client.workspace_folders[1].name
			if
				path ~= vim.fn.stdpath("config")
				and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc"))
			then
				return
			end
		end
		client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua, {
			runtime = {
				version = "LuaJIT",
				path = { "lua/?.lua", "lua/?/init.lua" },
			},
			workspace = {
				checkThirdParty = false,
				library = vim.tbl_extend("force", vim.api.nvim_get_runtime_file("", true), {
					"${3rd}/luv/library",
					"${3rd}/busted/library",
				}),
			},
		})
	end,
	settings = {
		Lua = {
			format = { enable = false },
			diagnostics = { globals = { "vim", "require" } },
			telemetry = { enable = false },
		},
	},
})

vim.lsp.config("bashls", {
	filetypes = { "sh", "bash", "zsh" },
})
vim.lsp.config("rust_analyzer", {
	settings = {
		["rust-analyzer"] = {
			diagnostics = {
				enable = true,
			},
		},
	},
})

-- TypeScript/JavaScript: vtsls. Inlay hints + auto-complete function calls.
-- Formatting handed to conform (biome/prettier), so disable the server's.
-- One instance serves a whole monorepo, so root at the package manager lockfile
-- and fall back to a tsconfig only when there is no lockfile. Nested tables are
-- priority groups: every marker in a group ranks equally. Shared by both TS
-- servers so they always agree on the root.
local ts_root_markers = {
	{ "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lock", "bun.lockb" },
	{ "tsconfig.json", "jsconfig.json" },
	{ ".git" },
}

local function local_ts_major(root)
	local pkg = vim.fs.joinpath(root, "node_modules/typescript/package.json")
	local ok_read, lines = pcall(vim.fn.readfile, pkg)
	if not ok_read then
		return nil
	end
	local ok_json, data = pcall(vim.json.decode, table.concat(lines, "\n"))
	if not ok_json or type(data) ~= "table" or type(data.version) ~= "string" then
		return nil
	end
	local v = vim.version.parse(data.version)
	return v and v.major or nil
end

-- `tsc --lsp` exists only in TS >= 7. A project pinned to TS <= 6 has a local
-- `tsc` that fails the LSP handshake, so it gets vtsls instead, which loads that
-- project's own tsserver.js and so matches its CI diagnostics. `tsc` on PATH only
-- guarantees `--lsp` support when it comes from Nix, hence the is_nixos gate.
local native_tsc = is_nixos and vim.fn.executable("tsc") == 1
local function use_native_tsc(root)
	if not native_tsc then
		return false
	end
	local major = local_ts_major(root)
	return major == nil or major >= 7
end

vim.lsp.config("vtsls", {
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, ts_root_markers)
		if root and not use_native_tsc(root) then
			on_dir(root)
		end
	end,
	settings = {
		vtsls = { autoUseWorkspaceTsdk = true },
		typescript = {
			updateImportsOnFileMove = { enabled = "always" },
			suggest = { completeFunctionCalls = true },
			inlayHints = {
				parameterNames = { enabled = "literals" },
				parameterTypes = { enabled = true },
				variableTypes = { enabled = true },
				propertyDeclarationTypes = { enabled = true },
				functionLikeReturnTypes = { enabled = true },
			},
		},
		javascript = {
			inlayHints = {
				parameterNames = { enabled = "literals" },
				variableTypes = { enabled = true },
			},
		},
	},
	on_init = function(client)
		client.server_capabilities.documentFormattingProvider = false
		client.server_capabilities.documentRangeFormattingProvider = false
	end,
})

-- TypeScript/JavaScript: `tsc` is the PRIMARY server; vtsls above is the fallback
-- (see `use_native_tsc` — only one attaches per buffer). Formatting
-- handed to conform (biome/prettier), so disable the server's.
--
-- TypeScript 7 is the native Go port and serves LSP over `--lsp --stdio`; plain
-- `--stdio` is rejected without `--lsp`. nvim-lspconfig ships no `lsp/tsc.lua` (only
-- the pre-rename `tsgo`), so this is defined in full rather than layered on a
-- shipped default — including the inlay hints that default used to supply.
vim.lsp.config("tsc", {
	cmd = function(dispatchers, config)
		local bin = "tsc"
		local root = (config or {}).root_dir
		if root then
			local local_bin = vim.fs.joinpath(root, "node_modules/.bin", bin)
			if vim.fn.executable(local_bin) == 1 then
				bin = local_bin
			end
		end
		return vim.lsp.rpc.start({ bin, "--lsp", "--stdio" }, dispatchers)
	end,
	filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, ts_root_markers)
		if root and use_native_tsc(root) then
			on_dir(root)
		end
	end,
	settings = {
		typescript = {
			inlayHints = {
				parameterNames = { enabled = "literals", suppressWhenArgumentMatchesName = true },
				parameterTypes = { enabled = true },
				variableTypes = { enabled = true },
				propertyDeclarationTypes = { enabled = true },
				functionLikeReturnTypes = { enabled = true },
				enumMemberValues = { enabled = true },
			},
		},
	},
	on_init = function(client)
		client.server_capabilities.documentFormattingProvider = false
		client.server_capabilities.documentRangeFormattingProvider = false
	end,
})

-- Python: pyright for types, ruff for lint/format. Disable ruff hover so
-- pyright owns hover; let pyright do type-checking only (ruff handles imports).
vim.lsp.config("pyright", {
	settings = {
		pyright = { disableOrganizeImports = true }, -- ruff organizes imports
		python = {
			analysis = {
				typeCheckingMode = "standard",
				autoSearchPaths = true,
				useLibraryCodeForTypes = true,
			},
		},
	},
})

vim.lsp.config("ruff", {
	on_attach = function(client)
		client.server_capabilities.hoverProvider = false
	end,
})

-- ESLint: format-on-command via the server's organizeImports/fixAll if wanted.
vim.lsp.config("eslint", {
	settings = {
		workingDirectories = { mode = "auto" },
	},
})

-- CSS: cssls keeps completion, hover and diagnostics, but its formatter (VS
-- Code's) ignores biome.json and indents with the editor's tab setting. The
-- server only offers formatting when init_options.provideFormatter is true
-- (lspconfig's default), so switch that off and let conform run biome.
vim.lsp.config("cssls", {
	init_options = { provideFormatter = false },
})

--INFO: official config schema
-- https://github.com/nix-community/nixd/blob/main/nixd/docs/configuration.md
--
-- Flake attr names track networking.hostName (hosts/*/default.nix + the nixos-wsl
-- default), so the live hostname is the config key. Strip any DNS/mDNS suffix
-- (macOS can hand back "host.local") before using it as an attr path.
local nixd_host = vim.uv.os_gethostname():gsub("%..*$", "")
local nixd_ref = string.format('(builtins.getFlake "%s")', vim.fn.expand("~/.config/multi-nix"))

-- home-manager is used as a NixOS / nix-darwin *module* here, not standalone — that's
-- case "B" in nixd's docs. The per-user option tree therefore sits behind the `users`
-- submodule type: `options.home-manager.users.<username>` does NOT exist (that node only
-- carries _type/type/value/declarations/...), so it evaluated to
-- `error: attribute '<username>' missing` and nixd silently served zero HM completions.
-- `.users.type.getSubOptions []` unwraps the submodule into real option declarations.
local function nixd_hm_expr(flake_attr)
	return string.format("%s.%s.%s.options.home-manager.users.type.getSubOptions []", nixd_ref, flake_attr, nixd_host)
end

-- nvf's option tree, for packages/nvf/*.nix. neovimConfiguration returns the raw
-- evalModules result, so `.options` is the declaration tree nixd wants; the empty
-- `modules` list is deliberate — we want declarations, not our own values.
local function nixd_nvf_expr()
	return string.format(
		"(%s.inputs.nvf.lib.neovimConfiguration { pkgs = import %s.inputs.nixpkgs { }; modules = [ ]; }).options",
		nixd_ref,
		nixd_ref
	)
end

-- `options` keys are arbitrary labels (nixd merges every entry for completion), but each
-- entry is one lazy full-config eval — nixpkgs alone is 200~300MB of names per nixd's
-- docs — so keep the map minimal: the dropped `nixos_wsl` entry pointed at `options.wsl`,
-- which the `nixos` entry's option tree already contains.
local function nixd_settings(label, flake_attr)
	return {
		nixpkgs = { expr = string.format("import %s.inputs.nixpkgs { }", nixd_ref) },
		formatting = { command = { "nixfmt" } },
		options = {
			[label] = { expr = string.format("%s.%s.%s.options", nixd_ref, flake_attr, nixd_host) },
			["home-manager"] = { expr = nixd_hm_expr(flake_attr) },
			["nvf"] = { expr = nixd_nvf_expr() },
		},
	}
end

-- Local nixpkgs checkout. A different workspace entirely: completion must resolve
-- against that tree, not this flake's pinned nixpkgs, or every `lib.`/`stdenv.`
-- lookup answers from the wrong revision. nixd 2.x ignores .nixd.json (v1 legacy,
-- "nixd won't even read such files anymore"), so this has to arrive as LSP settings.
local nixpkgs_checkout = vim.fs.normalize("~/Documents/nixpkgs")

local function nixd_nixpkgs_checkout_settings()
	return {
		nixpkgs = { expr = string.format("import %s { }", nixpkgs_checkout) },
		formatting = { command = { "nixfmt" } },
		options = {
			-- eval-config.nix defaults `system` to builtins.currentSystem, so this
			-- stays correct on both x86_64-linux and aarch64-darwin.
			nixos = {
				expr = string.format(
					"(import %s/nixos/lib/eval-config.nix { modules = [ ]; }).options",
					nixpkgs_checkout
				),
			},
		},
	}
end

local nixd_opts
if is_nixos then
	-- NixOS (WSL or bare metal)
	nixd_opts = nixd_settings("nixos", "nixosConfigurations")
elseif vim.fn.has("mac") == 1 then
	-- macOS: nix-darwin flake, home-manager embedded as a darwin module
	nixd_opts = nixd_settings("darwin", "darwinConfigurations")
end

vim.lsp.config("nixd", {
	cmd = { "nixd" },
	filetypes = { "nix" },
	root_markers = { "flake.nix", ".git" },
	settings = { nixd = nixd_opts },
	-- Make the static `settings` table root-aware. before_init runs per client, after
	-- root_dir resolves. It must mutate the existing table IN PLACE: the client
	-- snapshots `settings = config.settings` at construction (vim/lsp/client.lua),
	-- and before_init fires later, so reassigning `config.settings` to a fresh table
	-- silently has no effect — only the shared reference's contents are seen.
	before_init = function(_, config)
		if config.root_dir and vim.fs.normalize(config.root_dir) == nixpkgs_checkout then
			config.settings.nixd = nixd_nixpkgs_checkout_settings()
		end
	end,
})

vim.lsp.enable("nixd")
vim.lsp.enable("lua_ls")
vim.lsp.enable("pyright")
vim.lsp.enable("sourcekit")

-- TS/JS: both enabled; each root_dir rejects the roots `use_native_tsc` gives
-- the other, so exactly one attaches per buffer (no duplicate diagnostics).
vim.lsp.enable({ "tsc", "vtsls" })
