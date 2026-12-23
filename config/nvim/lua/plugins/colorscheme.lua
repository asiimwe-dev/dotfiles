-- ~/.config/nvim/lua/plugins/colorscheme.lua
local P = require("config.palette")

return {
	-- Tell LazyVim which colorscheme to apply. Without this it loads tokyonight
	-- first and only then gets overridden by the plugin below.
	{ "LazyVim/LazyVim", opts = { colorscheme = "solarized-osaka" } },

	{
		"craftzdog/solarized-osaka.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			transparent = true,
			terminal_colors = true,
			styles = {
				comments = { italic = true },
				keywords = { italic = false }, -- comments stay italic; keywords upright
				functions = {},
				variables = {},
				sidebars = "dark",
				floats = "transparent",
			},
			on_highlights = function(hl)
				-- ─────────────────────────────────────────────────────────────
				-- Readability: lift only the neutral text/comment/selection
				-- colours. Syntax hues stay exactly as Solarized Osaka ships.
				-- LineNr follows P.comment via config/line_number_hl.lua.
				-- ─────────────────────────────────────────────────────────────
				hl.Normal = { fg = P.fg }
				hl.Comment = { fg = P.comment, italic = true }
				hl.Visual = { bg = P.selection }

				-- Search: orange again, but clearer than the old burnt orange.
				-- IncSearch is a bright orange fill as you type, Search keeps a
				-- dimmer orange tint for all matches, CurSearch picks the
				-- current one out in yellow.
				hl.Search = { fg = P.orange, bg = P.tint(P.orange, 0.22), bold = true }
				hl.IncSearch = { fg = P.bg_base, bg = P.orange, bold = true }
				hl.CurSearch = { fg = P.bg_base, bg = P.yellow, bold = true }

				-- Diagnostics undercurl (keep as-is)
				hl.DiagnosticUnderlineError = { undercurl = true, sp = P.red }
				hl.DiagnosticUnderlineWarn = { undercurl = true, sp = P.yellow }
				hl.DiagnosticUnderlineInfo = { undercurl = true, sp = P.sky }
				hl.DiagnosticUnderlineHint = { undercurl = true, sp = P.teal }

				-- Base diagnostic groups (floats, statusline integrations and
				-- anything linking to them) use the bright palette accents.
				hl.DiagnosticError = { fg = P.red }
				hl.DiagnosticWarn = { fg = P.yellow }
				hl.DiagnosticInfo = { fg = P.sky }
				hl.DiagnosticHint = { fg = P.teal }

				-- Gutter signs use the same accent as the inline text and
				-- undercurl (the colorscheme ships darker shades of its own).
				hl.DiagnosticSignError = { fg = P.red }
				hl.DiagnosticSignWarn = { fg = P.yellow }
				hl.DiagnosticSignInfo = { fg = P.sky }
				hl.DiagnosticSignHint = { fg = P.teal }

				-- Inline diagnostic text: coloured + italic on the normal
				-- background. The colorscheme ships tinted backgrounds here
				-- (red900/yellow900/…) which read as loud blocks; a diagnostic
				-- only needs to be legible, not shout.
				hl.DiagnosticVirtualTextError = { fg = P.red, bg = "NONE", italic = true }
				hl.DiagnosticVirtualTextWarn = { fg = P.yellow, bg = "NONE", italic = true }
				hl.DiagnosticVirtualTextInfo = { fg = P.sky, bg = "NONE", italic = true }
				hl.DiagnosticVirtualTextHint = { fg = P.teal, bg = "NONE", italic = true }

				-- Inlay hints: transparent (no chip), but a distinct violet so
				-- server annotations read as metadata instead of typed code.
				hl.LspInlayHint = { fg = P.inlay_fg, bg = "NONE", italic = true }

				-- Transparent glass structure: quiet teal edges and guides instead
				-- of the stock near-invisible base02 lines and indigo scope.
				hl.WinSeparator = { fg = P.window_separator }
				hl.SnacksIndent = { fg = P.indent, nocombine = true }
				hl.SnacksIndentScope = { fg = P.indent_scope, nocombine = true }

				-- Sticky Treesitter context is an overlay, so it needs a surface to
				-- hide the lines beneath it: the palette's dark surface rather than
				-- an indigo band, with a thin teal rule along the bottom.
				hl.TreesitterContext = { bg = P.bg_alt }
				hl.TreesitterContextBottom = { sp = P.indent_scope, underline = true }

				-- Reference highlights: a faint accent tint over the background
				-- instead of an underline, which read like a hover link. The
				-- tint is ~14% of the accent over bg_base (see palette.lua),
				-- so the role colour stays legible without becoming a block.
				hl.LspReferenceText = { bg = P.ref_text }
				hl.LspReferenceRead = { bg = P.ref_read }
				hl.LspReferenceWrite = { bg = P.ref_write }

				-- vim-illuminate (editor.illuminate extra) owns the highlights
				-- actually used for references; give them the same treatment.
				hl.IlluminatedWordText = { bg = P.ref_text }
				hl.IlluminatedWordRead = { bg = P.ref_read }
				hl.IlluminatedWordWrite = { bg = P.ref_write }

				-- ─────────────────────────────────────────────────────────────
				-- Floating windows: pickers, LSP hovers, diagnostic floats
				-- ─────────────────────────────────────────────────────────────
				-- The colorscheme's base02 border disappears over the blurred,
				-- transparent background. Teal at 75% keeps the glass card
				-- readable without competing with the sky primary accent.
				hl.FloatBorder = { fg = P.float_border, bg = "NONE" }
				hl.FloatTitle = { fg = P.teal, bg = "NONE", bold = true }
				hl.NormalFloat = { fg = P.fg, bg = "NONE" }

				-- Snacks pickers use their own chrome groups, so mirror the
				-- float border/title there instead of relying on links.
				hl.SnacksPickerBorder = { fg = P.float_border, bg = "NONE" }
				hl.SnacksPickerTitle = { fg = P.teal, bg = "NONE", bold = true }
				hl.SnacksPickerPreviewTitle = { fg = P.teal, bg = "NONE", bold = true }

				-- Picker rows: calm typography, with the icons carrying the
				-- colour. Shared by every picker (including the explorer drawer)
				-- so there is no special explorer palette.
				hl.SnacksPickerFile = { fg = P.fg }
				hl.SnacksPickerDirectory = { fg = P.sky, bold = true }
				hl.SnacksPickerDir = { fg = P.comment }
				hl.SnacksPickerTree = { fg = P.indent }
				hl.SnacksPickerPathHidden = { fg = P.comment }
				hl.SnacksPickerPathIgnored = { fg = P.muted, italic = true }
				hl.SnacksPickerListCursorLine = { fg = P.soft, bg = P.selection }
				hl.SnacksPickerMatch = { fg = P.teal, bold = true }
				hl.SnacksPickerPrompt = { fg = P.teal }
				hl.SnacksPickerInputSearch = { fg = P.soft }
				hl.SnacksPickerTotals = { fg = P.comment }
				hl.SnacksPickerDesc = { fg = P.comment }
				hl.SnacksPickerComment = { fg = P.comment }

				-- Git badges in the picker: semantic hues, kept to the small
				-- status glyph instead of tinting the whole filename.
				hl.SnacksPickerGitStatus = { fg = P.slate }
				hl.SnacksPickerGitStatusAdded = { fg = P.green }
				hl.SnacksPickerGitStatusModified = { fg = P.yellow }
				hl.SnacksPickerGitStatusDeleted = { fg = P.red }
				hl.SnacksPickerGitStatusRenamed = { fg = P.purple }
				hl.SnacksPickerGitStatusCopied = { fg = P.purple }
				hl.SnacksPickerGitStatusStaged = { fg = P.teal }
				hl.SnacksPickerGitStatusUntracked = { fg = P.slate }
				hl.SnacksPickerGitStatusIgnored = { fg = P.comment }
				hl.SnacksPickerGitStatusUnmerged = { fg = P.red, bold = true }

				-- blink.cmp draws the completion menu, its documentation popup
				-- and signature help. LSP only supplies the items; the boxes
				-- themselves are client-side and use BlinkCmp*Border groups,
				-- not FloatBorder.
				hl.BlinkCmpMenuBorder = { fg = P.float_border, bg = "NONE" }
				hl.BlinkCmpDocBorder = { fg = P.float_border, bg = "NONE" }
				hl.BlinkCmpSignatureHelpBorder = { fg = P.float_border, bg = "NONE" }
				hl.BlinkCmpDoc = { fg = P.fg, bg = "NONE" }

				-- Completion/command popups keep the glass look too: no fill,
				-- just the teal edge and bright item text. Pmenu covers Noice's
				-- popupmenu (and any non-blink fallback); BlinkCmp* covers
				-- blink's menu and the cmdline completion menu.
				--
				-- The active item deliberately keeps the same faint
				-- selection tint as Visual. Without it neither menu shows
				-- which row is selected (blink only signals selection via
				-- the CursorLine background). It reads as a row, not a box.
				hl.Pmenu = { fg = P.fg, bg = "NONE" }
				hl.PmenuSel = { fg = P.teal, bg = P.selection, bold = true }
				hl.PmenuKind = { fg = P.slate, bg = "NONE" }
				hl.PmenuExtra = { fg = P.comment, bg = "NONE" }
				hl.BlinkCmpMenu = { fg = P.fg, bg = "NONE" }
				hl.BlinkCmpMenuSelection = { fg = P.teal, bg = P.selection, bold = true }
				hl.BlinkCmpLabel = { fg = P.fg, bg = "NONE" }
				hl.BlinkCmpLabelMatch = { fg = P.teal, bg = "NONE", bold = true }
				hl.BlinkCmpKind = { fg = P.slate, bg = "NONE" }

				-- ─────────────────────────────────────────────────────────────
				-- Modern transparent notifications – Solarized Osaka palette
				-- ─────────────────────────────────────────────────────────────

				-- Base transparent background for all notify windows
				hl.NotifyBackground = { bg = "NONE" }

				-- ERROR  → Coral / Rose
				hl.NotifyERRORBorder = { fg = P.red, bg = "NONE" }
				hl.NotifyERRORIcon = { fg = P.red, bg = "NONE" }
				hl.NotifyERRORTitle = { fg = P.red, bg = "NONE", bold = true }
				hl.NotifyERRORBody = { fg = P.soft, bg = "NONE" } -- soft white

				-- WARN   → Amber / Gold
				hl.NotifyWARNBorder = { fg = P.yellow, bg = "NONE" }
				hl.NotifyWARNIcon = { fg = P.yellow, bg = "NONE" }
				hl.NotifyWARNTitle = { fg = P.yellow, bg = "NONE", bold = true }
				hl.NotifyWARNBody = { fg = P.soft, bg = "NONE" }

				-- INFO   → Sky / Cyan
				hl.NotifyINFOBorder = { fg = P.sky, bg = "NONE" }
				hl.NotifyINFOIcon = { fg = P.sky, bg = "NONE" }
				hl.NotifyINFOTitle = { fg = P.sky, bg = "NONE", bold = true }
				hl.NotifyINFOBody = { fg = P.soft, bg = "NONE" }

				-- HINT / SUCCESS → Teal / Emerald
				hl.NotifyHINTBorder = { fg = P.teal, bg = "NONE" }
				hl.NotifyHINTIcon = { fg = P.teal, bg = "NONE" }
				hl.NotifyHINTTitle = { fg = P.teal, bg = "NONE", bold = true }
				hl.NotifyHINTBody = { fg = P.soft, bg = "NONE" }

				-- DEBUG / TRACE (subtle)
				hl.NotifyDEBUGBorder = { fg = P.slate, bg = "NONE" }
				hl.NotifyDEBUGIcon = { fg = P.slate, bg = "NONE" }
				hl.NotifyDEBUGTitle = { fg = P.slate, bg = "NONE", bold = true }
				hl.NotifyDEBUGBody = { fg = P.mist, bg = "NONE" }

				hl.NotifyTRACEBorder = { fg = P.violet, bg = "NONE" }
				hl.NotifyTRACEIcon = { fg = P.violet, bg = "NONE" }
				hl.NotifyTRACETitle = { fg = P.violet, bg = "NONE", bold = true }
				hl.NotifyTRACEBody = { fg = P.text, bg = "NONE" }

				-- Command-line messages (also transparent + bright)
				hl.ErrorMsg = { fg = P.red, bg = "NONE", bold = true }
				hl.WarningMsg = { fg = P.yellow, bg = "NONE", bold = true }
			end,
		},
		config = function(_, opts)
			require("solarized-osaka").setup(opts)
			vim.cmd([[colorscheme solarized-osaka]])
			require("config.line_number_hl").setup()
		end,
	},
}
