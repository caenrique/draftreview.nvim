-- Test bootstrap, for the test runner and its child Neovims: put the plugin and
-- a pinned mini.nvim on the runtimepath. mini.nvim is cloned into the
-- gitignored deps/ on first run, never into the user's own packages.
-- Tests are always run from the plugin root (just test-lua), so getcwd() is reliable.
local root = vim.fn.getcwd()
local mini_path = root .. "/deps/mini.nvim"
local MINI_TAG = "v0.18.0"

if not vim.uv.fs_stat(mini_path) then
  vim.fn.system({
    "git",
    "clone",
    "--depth",
    "1",
    "--branch",
    MINI_TAG,
    "https://github.com/echasnovski/mini.nvim",
    mini_path,
  })
  if vim.v.shell_error ~= 0 then
    error("cloning mini.nvim " .. MINI_TAG .. " into deps/ failed")
  end
end

vim.opt.rtp:prepend(mini_path)
vim.opt.rtp:prepend(root)

-- CI points the plugin tests at a released CLI through this variable.
local binary = os.getenv("DRAFTREVIEW_TEST_BINARY")
if binary and binary ~= "" then
  vim.g.draftreview_binary = binary
end

require("mini.test").setup()
