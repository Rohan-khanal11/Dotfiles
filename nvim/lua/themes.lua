-- ================================================================
--  Multi-theme palette set (Rosé Pine + others) (lua/themes.lua)
--  Use:  require('themes').setup({ variant = 'moon', transparent = false })
--        require('themes').load()
--  Same group layout as the mono theme, colored with the Rosé Pine palette.
-- ================================================================

local M = {}

M.opts = { transparent = true, variant = 'main' }  -- see M.variants

M.variants = {
    main = {
        base = '#191724', surface = '#1f1d2e', overlay = '#26233a',
        muted = '#6e6a86', subtle = '#908caa', text = '#e0def4',
        love = '#eb6f92', gold = '#f6c177', rose = '#ebbcba',
        pine = '#31748f', foam = '#9ccfd8', iris = '#c4a7e7',
        hl_low = '#21202e', hl_med = '#403d52', hl_high = '#524f67',
    },
    moon = {
        base = '#232136', surface = '#2a273f', overlay = '#393552',
        muted = '#6e6a86', subtle = '#908caa', text = '#e0def4',
        love = '#eb6f92', gold = '#f6c177', rose = '#ea9a97',
        pine = '#3e8fb0', foam = '#9ccfd8', iris = '#c4a7e7',
        hl_low = '#2a283e', hl_med = '#44415a', hl_high = '#56526e',
    },
    dawn = {
        base = '#faf4ed', surface = '#fffaf3', overlay = '#f2e9e1',
        muted = '#9893a5', subtle = '#797593', text = '#575279',
        love = '#b4637a', gold = '#ea9d34', rose = '#d7827e',
        pine = '#286983', foam = '#56949f', iris = '#907aa9',
        hl_low = '#f4ede8', hl_med = '#dfdad9', hl_high = '#cecacd',
    },
    catppuccin = {  -- Mocha
        base = '#1e1e2e', surface = '#181825', overlay = '#313244',
        muted = '#6c7086', subtle = '#a6adc8', text = '#cdd6f4',
        love = '#f38ba8', gold = '#fab387', rose = '#89b4fa',
        pine = '#cba6f7', foam = '#94e2d5', iris = '#f5c2e7',
        hl_low = '#242438', hl_med = '#45475a', hl_high = '#585b70',
    },
    tokyonight = {  -- Night
        base = '#1a1b26', surface = '#16161e', overlay = '#292e42',
        muted = '#565f89', subtle = '#a9b1d6', text = '#c0caf5',
        love = '#f7768e', gold = '#e0af68', rose = '#7aa2f7',
        pine = '#bb9af7', foam = '#7dcfff', iris = '#ff9e64',
        hl_low = '#1f2335', hl_med = '#283457', hl_high = '#3b4261',
    },
    gruvbox = {  -- Dark
        base = '#282828', surface = '#32302f', overlay = '#3c3836',
        muted = '#928374', subtle = '#a89984', text = '#ebdbb2',
        love = '#fb4934', gold = '#fabd2f', rose = '#b8bb26',
        pine = '#fe8019', foam = '#8ec07c', iris = '#d3869b',
        hl_low = '#32302f', hl_med = '#504945', hl_high = '#665c54',
    },
    nord = {
        base = '#2e3440', surface = '#3b4252', overlay = '#434c5e',
        muted = '#616e88', subtle = '#d8dee9', text = '#eceff4',
        love = '#bf616a', gold = '#ebcb8b', rose = '#88c0d0',
        pine = '#81a1c1', foam = '#8fbcbb', iris = '#b48ead',
        hl_low = '#353b49', hl_med = '#434c5e', hl_high = '#4c566a',
    },
    kanagawa = {  -- Wave
        base = '#1f1f28', surface = '#16161d', overlay = '#2a2a37',
        muted = '#727169', subtle = '#c8c093', text = '#dcd7ba',
        love = '#c34043', gold = '#e6c384', rose = '#7e9cd8',
        pine = '#957fb8', foam = '#7fb4ca', iris = '#ffa066',
        hl_low = '#252535', hl_med = '#363646', hl_high = '#54546d',
    },
    everforest = {  -- Dark, medium
        base = '#2d353b', surface = '#343f44', overlay = '#3d484d',
        muted = '#859289', subtle = '#9da9a0', text = '#d3c6aa',
        love = '#e67e80', gold = '#dbbc7f', rose = '#a7c080',
        pine = '#e69875', foam = '#83c092', iris = '#d699b6',
        hl_low = '#323c41', hl_med = '#475258', hl_high = '#56635f',
    },
    dracula = {
        base = '#282a36', surface = '#21222c', overlay = '#343746',
        muted = '#6272a4', subtle = '#a9b0d0', text = '#f8f8f2',
        love = '#ff5555', gold = '#f1fa8c', rose = '#50fa7b',
        pine = '#ff79c6', foam = '#8be9fd', iris = '#ffb86c',
        hl_low = '#2f3140', hl_med = '#44475a', hl_high = '#565a72',
    },
}

M.light = { dawn = true }

M.palette = M.variants.main

local function groups(p, transparent)
    local bg = transparent and 'none' or p.base

    return {
        -- ── Base UI ──────────────────────────────────────────
        Normal       = { fg = p.text, bg = bg },
        NormalNC     = { fg = p.text, bg = bg },
        NormalFloat  = { fg = p.text, bg = transparent and 'none' or p.surface },
        FloatBorder  = { fg = p.hl_high, bg = transparent and 'none' or p.surface },
        FloatTitle   = { fg = p.rose, bg = transparent and 'none' or p.surface, bold = true },
        EndOfBuffer  = { fg = p.base },
        SignColumn   = { fg = p.muted, bg = bg },
        FoldColumn   = { fg = p.muted, bg = bg },
        Folded       = { fg = p.subtle, bg = p.surface },
        ColorColumn  = { bg = p.hl_low },
        Conceal      = { fg = p.muted },
        Cursor       = { fg = p.text, bg = p.hl_high },
        lCursor      = { fg = p.text, bg = p.hl_high },
        CursorLine   = { bg = p.hl_low },
        CursorColumn = { bg = p.hl_low },
        LineNr       = { fg = p.muted },
        CursorLineNr = { fg = p.text, bold = true },
        WinSeparator = { fg = p.overlay },
        VertSplit    = { fg = p.overlay },
        Visual       = { bg = p.hl_med },
        VisualNOS    = { bg = p.hl_med },
        Whitespace   = { fg = p.hl_med },
        NonText      = { fg = p.hl_med },
        SpecialKey   = { fg = p.hl_high },
        MatchParen   = { fg = p.text, bg = p.hl_med, bold = true },
        Directory    = { fg = p.foam, bold = true },
        Title        = { fg = p.iris, bold = true },

        -- ── Search ───────────────────────────────────────────
        Search     = { fg = p.text, bg = p.hl_med },
        CurSearch  = { fg = p.base, bg = p.rose, bold = true },
        IncSearch  = { fg = p.base, bg = p.rose, bold = true },
        Substitute = { fg = p.base, bg = p.love },

        -- ── Messages ─────────────────────────────────────────
        ErrorMsg   = { fg = p.love, bold = true },
        WarningMsg = { fg = p.gold, bold = true },
        MoreMsg    = { fg = p.pine },
        ModeMsg    = { fg = p.subtle, bold = true },
        Question   = { fg = p.foam },

        -- ── Popup menu ───────────────────────────────────────
        Pmenu      = { fg = p.subtle, bg = p.surface },
        PmenuSel   = { fg = p.text,   bg = p.overlay },
        PmenuSbar  = { bg = p.overlay },
        PmenuThumb = { bg = p.hl_high },
        PmenuKind  = { fg = p.foam, bg = p.surface },
        WildMenu   = { fg = p.text, bg = p.overlay },

        -- ── Tabline ──────────────────────────────────────────
        TabLine     = { fg = p.subtle, bg = p.surface },
        TabLineSel  = { fg = p.rose, bg = p.overlay, bold = true },
        TabLineFill = { bg = p.surface },

        -- ── Spell ────────────────────────────────────────────
        SpellBad   = { undercurl = true, sp = p.love },
        SpellCap   = { undercurl = true, sp = p.gold },
        SpellRare  = { undercurl = true, sp = p.iris },
        SpellLocal = { undercurl = true, sp = p.foam },

        -- ── Diff ─────────────────────────────────────────────
        DiffAdd    = { fg = p.pine, bg = p.hl_low },
        DiffChange = { bg = p.hl_low },
        DiffDelete = { fg = p.love, bg = p.hl_low },
        DiffText   = { fg = p.text, bg = p.hl_med, bold = true },
        Added      = { fg = p.foam },
        Changed    = { fg = p.gold },
        Removed    = { fg = p.love },

        -- ── Syntax (vim) ─────────────────────────────────────
        Comment        = { fg = p.muted, italic = true },
        SpecialComment = { fg = p.subtle, bold = true },
        Todo           = { fg = p.base, bg = p.gold, bold = true },
        Constant       = { fg = p.gold },
        String         = { fg = p.gold },
        Character      = { fg = p.gold },
        Number         = { fg = p.gold },
        Boolean        = { fg = p.rose },
        Float          = { fg = p.gold },
        Identifier     = { fg = p.rose },
        Function       = { fg = p.rose },
        Statement      = { fg = p.pine, bold = true },
        Conditional    = { fg = p.pine },
        Repeat         = { fg = p.pine },
        Label          = { fg = p.foam },
        Operator       = { fg = p.subtle },
        Keyword        = { fg = p.pine },
        Exception      = { fg = p.pine },
        PreProc        = { fg = p.iris },
        Include        = { fg = p.pine },
        Define         = { fg = p.iris },
        Macro          = { fg = p.iris },
        Type           = { fg = p.foam },
        StorageClass   = { fg = p.foam },
        Structure      = { fg = p.foam },
        Typedef        = { fg = p.foam },
        Special        = { fg = p.rose },
        SpecialChar    = { fg = p.rose },
        Delimiter      = { fg = p.subtle },
        Underlined     = { underline = true },
        Error          = { fg = p.love },

        -- ── Treesitter ───────────────────────────────────────
        ['@variable']                  = { fg = p.text },
        ['@variable.builtin']          = { fg = p.love },
        ['@variable.parameter']        = { fg = p.iris },
        ['@variable.member']           = { fg = p.foam },
        ['@property']                  = { fg = p.iris },
        ['@field']                     = { fg = p.foam },
        ['@constant']                  = { fg = p.gold },
        ['@constant.builtin']          = { fg = p.gold },
        ['@module']                    = { fg = p.text },
        ['@namespace']                 = { fg = p.text },
        ['@function']                  = { fg = p.rose },
        ['@function.call']             = { fg = p.rose },
        ['@function.builtin']          = { fg = p.love },
        ['@function.method']           = { fg = p.rose },
        ['@function.method.call']      = { fg = p.rose },
        ['@constructor']               = { fg = p.foam },
        ['@keyword']                   = { fg = p.pine },
        ['@keyword.function']          = { fg = p.iris },
        ['@keyword.return']            = { fg = p.pine },
        ['@keyword.operator']          = { fg = p.subtle },
        ['@keyword.import']            = { fg = p.iris },
        ['@string']                    = { fg = p.gold },
        ['@string.escape']             = { fg = p.pine },
        ['@string.regexp']             = { fg = p.iris },
        ['@character']                 = { fg = p.gold },
        ['@number']                    = { fg = p.gold },
        ['@boolean']                   = { fg = p.rose },
        ['@type']                      = { fg = p.foam },
        ['@type.builtin']              = { fg = p.foam, italic = true },
        ['@attribute']                 = { fg = p.iris },
        ['@operator']                  = { fg = p.subtle },
        ['@punctuation.delimiter']     = { fg = p.subtle },
        ['@punctuation.bracket']       = { fg = p.subtle },
        ['@punctuation.special']       = { fg = p.subtle },
        ['@comment']                   = { fg = p.muted, italic = true },
        ['@comment.todo']              = { fg = p.base, bg = p.gold, bold = true },
        ['@comment.note']              = { fg = p.base, bg = p.pine, bold = true },
        ['@comment.warning']           = { fg = p.base, bg = p.gold, bold = true },
        ['@comment.error']             = { fg = p.base, bg = p.love, bold = true },
        ['@tag']                       = { fg = p.foam },
        ['@tag.attribute']             = { fg = p.iris },
        ['@tag.delimiter']             = { fg = p.subtle },

        -- ── Markup / Markdown ────────────────────────────────
        ['@markup.heading']            = { fg = p.iris, bold = true },
        ['@markup.heading.1.markdown'] = { fg = p.love,  bold = true },
        ['@markup.heading.2.markdown'] = { fg = p.gold,  bold = true },
        ['@markup.heading.3.markdown'] = { fg = p.rose,  bold = true },
        ['@markup.heading.4.markdown'] = { fg = p.pine,  bold = true },
        ['@markup.heading.5.markdown'] = { fg = p.foam,  bold = true },
        ['@markup.heading.6.markdown'] = { fg = p.iris,  bold = true },
        ['@markup.strong']             = { fg = p.text, bold = true },
        ['@markup.italic']             = { fg = p.text, italic = true },
        ['@markup.strikethrough']      = { fg = p.muted, strikethrough = true },
        ['@markup.underline']          = { underline = true },
        ['@markup.raw']                = { fg = p.gold, bg = p.surface },
        ['@markup.link']               = { fg = p.iris },
        ['@markup.link.label']         = { fg = p.foam, underline = true },
        ['@markup.link.url']           = { fg = p.iris, underline = true },
        ['@markup.quote']              = { fg = p.subtle, italic = true },
        ['@markup.list']               = { fg = p.pine },
        ['@markup.list.checked']       = { fg = p.foam },
        ['@markup.list.unchecked']     = { fg = p.muted },

        RenderMarkdownH1 = { fg = p.love, bold = true },
        RenderMarkdownH2 = { fg = p.gold, bold = true },
        RenderMarkdownH3 = { fg = p.rose, bold = true },
        RenderMarkdownH4 = { fg = p.pine, bold = true },
        RenderMarkdownH5 = { fg = p.foam, bold = true },
        RenderMarkdownH6 = { fg = p.iris, bold = true },
        RenderMarkdownH1Bg = { fg = p.love, bg = p.overlay },
        RenderMarkdownH2Bg = { fg = p.gold, bg = p.overlay },
        RenderMarkdownH3Bg = { fg = p.rose, bg = p.surface },
        RenderMarkdownH4Bg = { fg = p.pine, bg = p.surface },
        RenderMarkdownH5Bg = { fg = p.foam, bg = p.hl_low },
        RenderMarkdownH6Bg = { fg = p.iris, bg = p.hl_low },
        RenderMarkdownCode       = { bg = p.surface },
        RenderMarkdownCodeInline = { fg = p.gold, bg = p.overlay },
        RenderMarkdownBullet     = { fg = p.pine },
        RenderMarkdownQuote      = { fg = p.subtle },
        RenderMarkdownDash       = { fg = p.hl_high },
        RenderMarkdownLink       = { fg = p.iris },
        RenderMarkdownTableHead  = { fg = p.rose, bold = true },
        RenderMarkdownTableRow   = { fg = p.subtle },
        RenderMarkdownChecked    = { fg = p.foam },
        RenderMarkdownUnchecked  = { fg = p.muted },

        -- ── Diagnostics ──────────────────────────────────────
        DiagnosticError = { fg = p.love },
        DiagnosticWarn  = { fg = p.gold },
        DiagnosticInfo  = { fg = p.rose },
        DiagnosticHint  = { fg = p.iris },
        DiagnosticOk    = { fg = p.foam },

        DiagnosticVirtualTextError = { fg = p.love, bg = 'none' },
        DiagnosticVirtualTextWarn  = { fg = p.gold, bg = 'none' },
        DiagnosticVirtualTextInfo  = { fg = p.rose, bg = 'none' },
        DiagnosticVirtualTextHint  = { fg = p.iris, bg = 'none' },

        DiagnosticUnderlineError = { undercurl = true,   sp = p.love },
        DiagnosticUnderlineWarn  = { undercurl = true,   sp = p.gold },
        DiagnosticUnderlineInfo  = { underdotted = true, sp = p.rose },
        DiagnosticUnderlineHint  = { underdashed = true, sp = p.iris },

        DiagnosticSignError = { fg = p.love, bg = bg },
        DiagnosticSignWarn  = { fg = p.gold, bg = bg },
        DiagnosticSignInfo  = { fg = p.rose, bg = bg },
        DiagnosticSignHint  = { fg = p.iris, bg = bg },

        -- ── LSP ──────────────────────────────────────────────
        LspReferenceText  = { bg = p.hl_med },
        LspReferenceRead  = { bg = p.hl_med },
        LspReferenceWrite = { bg = p.hl_med, underline = true },
        LspInlayHint      = { fg = p.muted, italic = true },
        LspSignatureActiveParameter = { fg = p.gold, bold = true, underline = true },

        -- ── Telescope ────────────────────────────────────────
        TelescopeNormal         = { fg = p.subtle, bg = bg },
        TelescopeBorder         = { fg = p.hl_high, bg = bg },
        TelescopeTitle          = { fg = p.iris, bold = true },
        TelescopePromptNormal   = { fg = p.text, bg = bg },
        TelescopePromptBorder   = { fg = p.hl_high, bg = bg },
        TelescopePromptPrefix   = { fg = p.rose, bold = true },
        TelescopePromptTitle    = { fg = p.base, bg = p.pine, bold = true },
        TelescopeResultsTitle   = { fg = p.base, bg = p.foam, bold = true },
        TelescopePreviewTitle   = { fg = p.base, bg = p.iris, bold = true },
        TelescopeSelection      = { fg = p.text, bg = p.hl_med, bold = true },
        TelescopeSelectionCaret = { fg = p.rose, bg = p.hl_med },
        TelescopeMatching       = { fg = p.rose, bold = true },
        TelescopeMultiSelection = { fg = p.iris },

        -- ── Oil ──────────────────────────────────────────────
        OilDir        = { fg = p.foam, bold = true },
        OilDirIcon    = { fg = p.foam },
        OilFile       = { fg = p.text },
        OilLink       = { fg = p.iris, italic = true },
        OilLinkTarget = { fg = p.muted },
        OilCreate     = { fg = p.pine, bold = true },
        OilDelete     = { fg = p.love, strikethrough = true },
        OilMove       = { fg = p.gold },
        OilCopy       = { fg = p.gold },
        OilChange     = { fg = p.rose, italic = true },
        OilHidden     = { fg = p.muted },
        OilSize       = { fg = p.muted },
        OilMtime      = { fg = p.muted },

        -- ── Gitsigns / Git ───────────────────────────────────
        GitSignsAdd       = { fg = p.foam },
        GitSignsChange    = { fg = p.gold },
        GitSignsDelete    = { fg = p.love },
        GitSignsCurrentLineBlame = { fg = p.muted, italic = true },

        -- ── nvim-cmp / blink.cmp ─────────────────────────────
        CmpItemAbbr           = { fg = p.subtle },
        CmpItemAbbrMatch      = { fg = p.text, bold = true },
        CmpItemAbbrMatchFuzzy = { fg = p.text, bold = true },
        CmpItemAbbrDeprecated = { fg = p.muted, strikethrough = true },
        CmpItemMenu           = { fg = p.muted },
        CmpItemKindFunction   = { fg = p.rose },
        CmpItemKindMethod     = { fg = p.rose },
        CmpItemKindVariable   = { fg = p.text },
        CmpItemKindKeyword    = { fg = p.pine },
        CmpItemKindClass      = { fg = p.foam },
        CmpItemKindSnippet    = { fg = p.iris },
        BlinkCmpMenu          = { fg = p.subtle, bg = p.surface },
        BlinkCmpMenuSelection = { bg = p.overlay },
        BlinkCmpMenuBorder    = { fg = p.hl_high, bg = p.surface },
        BlinkCmpLabelMatch    = { fg = p.rose, bold = true },
        BlinkCmpDoc           = { fg = p.text, bg = p.surface },

        -- ── which-key ────────────────────────────────────────
        WhichKey          = { fg = p.rose },
        WhichKeyGroup     = { fg = p.iris },
        WhichKeyDesc      = { fg = p.text },
        WhichKeySeparator = { fg = p.muted },
        WhichKeyFloat     = { bg = p.surface },

        -- ── lazy.nvim ────────────────────────────────────────
        LazyH1           = { fg = p.base, bg = p.rose, bold = true },
        LazyButton       = { fg = p.subtle, bg = p.overlay },
        LazyButtonActive = { fg = p.base, bg = p.iris, bold = true },
        LazyReasonPlugin = { fg = p.foam },
        LazySpecial      = { fg = p.pine },

        -- ── Indent guides (indent-blankline / snacks) ────────
        IblIndent = { fg = p.hl_med },
        IblScope  = { fg = p.iris },
        SnacksIndent      = { fg = p.hl_med },
        SnacksIndentScope = { fg = p.iris },

        -- ── Flash / Leap / hop ───────────────────────────────
        FlashLabel    = { fg = p.base, bg = p.love, bold = true },
        FlashMatch    = { fg = p.text, bg = p.hl_med },
        FlashCurrent  = { fg = p.base, bg = p.gold },
        LeapLabel     = { fg = p.base, bg = p.love, bold = true },
        LeapMatch     = { fg = p.base, bg = p.gold },
        LeapBackdrop  = { fg = p.muted },

        -- ── Neo-tree / nvim-tree ─────────────────────────────
        NeoTreeNormal       = { fg = p.subtle, bg = bg },
        NeoTreeNormalNC     = { fg = p.subtle, bg = bg },
        NeoTreeDirectoryName = { fg = p.foam },
        NeoTreeRootName     = { fg = p.iris, bold = true },
        NeoTreeGitAdded     = { fg = p.foam },
        NeoTreeGitModified  = { fg = p.gold },
        NeoTreeGitDeleted   = { fg = p.love },
        NvimTreeNormal      = { fg = p.subtle, bg = bg },
        NvimTreeFolderName  = { fg = p.foam },
        NvimTreeRootFolder  = { fg = p.iris, bold = true },
        NvimTreeIndentMarker = { fg = p.hl_med },

        -- ── Noice / notify ───────────────────────────────────
        NotifyERRORBorder = { fg = p.love },
        NotifyWARNBorder  = { fg = p.gold },
        NotifyINFOBorder  = { fg = p.rose },
        NotifyDEBUGBorder = { fg = p.muted },
        NotifyTRACEBorder = { fg = p.iris },
        NotifyERRORTitle  = { fg = p.love },
        NotifyWARNTitle   = { fg = p.gold },
        NotifyINFOTitle   = { fg = p.rose },
        NoiceCmdlinePopupBorder = { fg = p.hl_high },
        NoiceCmdlineIcon        = { fg = p.iris },

        -- ── Statusline ───────────────────────────────────────
        StatusLine   = { fg = p.subtle, bg = p.overlay },
        StatusLineNC = { fg = p.muted,  bg = p.surface },

        StatusNormal   = { fg = p.base, bg = p.rose,   bold = true },
        StatusInsert   = { fg = p.base, bg = p.foam,   bold = true },
        StatusVisual   = { fg = p.base, bg = p.iris,   bold = true },
        StatusReplace  = { fg = p.base, bg = p.love,   bold = true },
        StatusCommand  = { fg = p.base, bg = p.gold,   bold = true },
        StatusTerminal = { fg = p.base, bg = p.pine,   bold = true },
    }
end

local function terminal_colors(p)
    local t = {
        p.overlay, p.love, p.pine, p.gold, p.foam, p.iris, p.rose, p.text,
        p.muted,   p.love, p.pine, p.gold, p.foam, p.iris, p.rose, p.text,
    }
    for i, col in ipairs(t) do
        vim.g['terminal_color_' .. (i - 1)] = col
    end
end

function M.load()
    vim.cmd('highlight clear')
    if vim.fn.exists('syntax_on') == 1 then vim.cmd('syntax reset') end

    vim.o.termguicolors = true
    vim.o.background    = M.light[M.opts.variant] and 'light' or 'dark'
    vim.g.colors_name   = 'theme-' .. M.opts.variant

    for name, spec in pairs(groups(M.palette, M.opts.transparent)) do
        vim.api.nvim_set_hl(0, name, spec)
    end
    terminal_colors(M.palette)
end

function M.setup(opts)
    M.opts = vim.tbl_deep_extend('force', M.opts, opts or {})
    M.palette = M.variants[M.opts.variant] or M.variants.main
end

return M
