-- ================================================================
--  qs_theme.lua  (put it next to themes.lua, in ~/.config/nvim/lua/)
--  Makes themes.lua follow the quickshell theme switcher:
--    * reads ~/.local/state/qs-theme-name when nvim starts
--    * watches that file, so every open nvim recolours when you apply a theme
--  Usage in init.lua (replaces require('themes').setup/load):
--    require('qs_theme').setup({ transparent = true })
-- ================================================================

local themes = require('themes')
local uv = vim.uv or vim.loop

local M = {}

local state = (vim.env.HOME or '') .. '/.local/state/qs-theme-name'

-- variants themes.lua does not have yet (existing ones are left alone)
local extra = {
    mono = {
        base = '#101010', surface = '#161616', overlay = '#252525',
        muted = '#6e6a67', subtle = '#9a9794', text = '#dad7d2',
        love = '#d98c8c', gold = '#bdb9b2', rose = '#e8e4de',
        pine = '#9a9794', foam = '#b5bcc6', iris = '#8f949a',
        hl_low = '#161616', hl_med = '#252525', hl_high = '#3a3a3a',
    },
    crimson = {
        base = '#1a1114', surface = '#21161a', overlay = '#2c1c22',
        muted = '#7d6a6e', subtle = '#a8949a', text = '#ecd9dc',
        love = '#ff8a8a', gold = '#f2c14e', rose = '#e5484d',
        pine = '#c9638a', foam = '#7fa9d6', iris = '#f2a65a',
        hl_low = '#241519', hl_med = '#3a1d24', hl_high = '#55303a',
    },
    teal = {
        base = '#0f1b1c', surface = '#132326', overlay = '#1b3236',
        muted = '#5f8081', subtle = '#9bbdb9', text = '#cfe8e5',
        love = '#ef6f6c', gold = '#f2c14e', rose = '#2ec4b6',
        pine = '#6fb1e0', foam = '#7bdff2', iris = '#c58bd9',
        hl_low = '#142225', hl_med = '#1d3a3b', hl_high = '#2c5456',
    },
    amber = {
        base = '#0a0700', surface = '#120d00', overlay = '#1f1700',
        muted = '#8a6200', subtle = '#c99a3a', text = '#ffcf66',
        love = '#ff5f1f', gold = '#ffd24d', rose = '#ffb000',
        pine = '#e69500', foam = '#d9a441', iris = '#ff8800',
        hl_low = '#140e00', hl_med = '#2a1f00', hl_high = '#4a3500',
    },
    paper = {  -- light
        base = '#f4ecd8', surface = '#faf4e6', overlay = '#e9dfc6',
        muted = '#8a7d6a', subtle = '#6b5e4b', text = '#3b3228',
        love = '#b91c1c', gold = '#b45309', rose = '#c2410c',
        pine = '#0f766e', foam = '#1d6fa5', iris = '#86198f',
        hl_low = '#efe5cd', hl_med = '#e0d3b5', hl_high = '#cdbf9f',
    },
}
for name, p in pairs(extra) do
    themes.variants[name] = themes.variants[name] or p
end
themes.light.paper = true

-- quickshell theme name -> variant in themes.lua (same name unless listed)
local map = { rosepine = 'main' }

-- themes where you would rather use your own colourscheme than a themes.lua variant
-- (each function returns true when it managed to load it)
local custom = {
    mono = function()
        if pcall(vim.cmd.colorscheme, 'stormbound-mono') then return true end
        local ok, m = pcall(require, 'mono')          -- your lua/mono.lua
        if ok and type(m) == 'table' and type(m.load) == 'function' then
            m.load()
            return true
        end
    end,
}

local function read()
    local f = io.open(state, 'r')
    if not f then return nil end
    local s = vim.trim(f:read('*a') or '')
    f:close()
    if custom[s] or themes.variants[map[s] or s] then return s end
end

local current
local want_transparent = themes.opts.transparent   -- your preference; light themes ignore it

function M.apply()
    local s = read()
    if not s or s == current then return end
    current = s
    if custom[s] and custom[s]() then
        -- your own colourscheme is loaded (it fires ColorScheme itself)
    else
        local v = map[s] or s
        -- light themes get a solid background, so they never depend on the terminal's colours
        themes.setup({ variant = v, transparent = want_transparent and not themes.light[v] })
        themes.load()
        vim.api.nvim_exec_autocmds('ColorScheme', {})
    end
end

local watcher
local function watch()
    if watcher then watcher:stop() end
    if not uv.fs_stat(state) then return end
    watcher = watcher or uv.new_fs_event()
    watcher:start(state, {}, vim.schedule_wrap(function()
        M.apply()
        watch()   -- re-arm in case the file was replaced
    end))
end

function M.setup(opts)
    if opts then
        themes.setup(opts)
        want_transparent = themes.opts.transparent
    end
    if not read() then themes.load() end   -- no state file yet: use themes.lua defaults
    M.apply()
    watch()
end

return M
