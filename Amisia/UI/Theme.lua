-- Amisia's design tokens: the sizes, gaps, fonts, colours and atlases the windows, the widgets and
-- the pages share, in one place (the look of Forever's own windows, the profession window). A value
-- here changes every place that uses it; a page's own column positions stay in the page.
-- The layout rules of tools/ui_layout.py check the pages against these (padding, atlases).
local ADDON, ns = ...
ns.Load(function()

local T = {}
ns.Theme = T

-- Colours
T.GOLD = { 0.89, 0.72, 0.34 }               -- frames of the flat fallbacks, a chip's text when on
T.BG = { 0.055, 0.04, 0.08, 0.96 }          -- the flat window ground without the client's template
T.TEXT_OFF = { 0.6, 0.6, 0.6 }              -- a chip's text when off
T.TEXT_DISABLED = { 0.45, 0.45, 0.45 }      -- a chip's text when disabled
T.TEXT_FREE = { 0.56, 0.53, 0.64 }          -- the free-text entry of a picker, the muted slot name
T.CHIP_OFF = 0.45                           -- vertex shade of a chip that is off
-- colour codes inside texts
T.GREY = "|cff8f86a3"
T.ORANGE = "|cffe0a344"
T.GREEN = "|cff4fbf7a"
T.RED = "|cffe0574a"                        -- a shortfall below the minimum
T.LABEL = "|cffe2b857"
T.GOLD_TEXT = "|cffe3b857"
-- the client's item quality colours (0 poor to 6 artifact)
T.QUALITY_HEX = { [0] = "ff9d9d9d", "ffffffff", "ff1eff00", "ff0070dd", "ffa335ee", "ffff8000", "ffe6cc80" }
T.QUALITY_RGB = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 },
    { 1, 0.5, 0 }, { 0.9, 0.8, 0.5 } }

-- Fonts (the client's font objects)
T.FONT = {
    text = "GameFontHighlightSmall",   -- list cells, labels, chips
    hint = "GameFontDisableSmall",     -- grey help and status lines
    head = "GameFontNormalSmall",      -- gold column heads
    title = "GameFontNormal",          -- gold titles, the window title
    body = "GameFontHighlight",        -- white lines of a card, the status
    big = "GameFontNormalLarge",       -- the empty state's title
    dim = "GameFontDisable",           -- the empty state's text
}

-- Sizes and gaps (px)
T.TITLE_H = 24        -- the client's title bar: content starts at least this far below the top
T.BUTTON_W = 120      -- W.Button without a width
T.BUTTON_H = 22       -- the red button (SharedButtonSmallTemplate)
T.ROW_BUTTON_H = 20   -- a red button inside a list row or a field row
T.CHIP_W = 60         -- W.Chip without a width
T.CHIP_H = 20
T.CHIP_PAD = 8        -- a chip's or button's text keeps this much room on each side (W.FitChip)
T.CHIP_GAP = 4        -- between chips of a row
-- the quiet text tab (W.Tab, D-67): views and filters as gold words
T.TAB_PAD = 4         -- room left and right of a tab's word
-- the framed link
T.FRAMED = { PAD = 10, BG = { 0, 0, 0, 0.45 }, BG_ON = { 0.35, 0.27, 0.08, 0.55 }, EDGE = 0.55, EDGE_OVER = 1, EDGE_OFF = 0.25 }
T.TAB_GAP = 12        -- between two tabs of a row
T.TAB_LINE = 2        -- the chosen tab's line under its word
T.TAB_CHECK = 14      -- a filter tab's check box
T.TAB_CHECK_GAP = 3   -- between the check box and the word
T.TAB_OFF = { 0.89, 0.72, 0.34 }   -- a tab's word when not chosen (gold, as the client's GameFontNormal)
T.TAB_ON = { 1, 1, 1 }             -- the chosen tab's word
T.CHOICE_W = 120      -- W.Choice without a width
T.FIELD_H = 20        -- edit boxes, search boxes, pickers, steppers
T.FIELD_CAP = 8       -- the input border's end caps
T.TEXT_INSET = 6      -- text inside an edit box or a picker, from its left edge
T.ARROW = 22          -- the dropdown arrow button
T.ARROW_SMALL = 20    -- the stepper's arrows
T.STEPPER_W = 120
T.TOGGLE = 18         -- the check box
T.RESET = 18          -- the red reset circle
T.HEADER_H = 25       -- the section header (ListHeaderVisualTemplate)
T.HEADER_TEXT_X = 8   -- its text from the left edge (and the collapse mark's room on the right: 24)
T.SECTION_GAP = 12    -- after a section of rows (settings)
T.WINDOW_PAD = 18     -- content of a side window from its left and right edge
-- the client's window frame (D-242): the x of its left metal in its own portrait window
T.METAL_LEFT = -13
-- the least height of a window in the client's metal where its corners cannot be measured (W.MetalMinHeight): the upper corner reaches 58 below the top, the lower 29 above the bottom
T.WINDOW_MIN_H = 88
T.GROUND_LEFT = 2
T.INSET_GROUND = 3    -- the ground of an inset ends under its gold line, not at the art's outer edge
-- the grip in a window's lower right corner (F-322), inside the metal, SIZE square
T.GRIP = { SIZE = 12, X = -6, Y = 3, SCALE_MIN = 0.6, SCALE_MAX = 1.6, TEX = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-" }
-- the tint of a green button (W.GreenButton) over the client's red one made grey
T.GREEN_BUTTON = { 0.45, 0.95, 0.35 }
T.YELLOW_BUTTON = { 1, 0.85, 0.25 }   -- the SR window's button
T.SCROLLBAR_GAP = 4   -- between a list and its bar
T.SCROLL_ROOM = 12    -- what a list leaves free at its right for the bar
T.HOVER_ALPHA = 0.5   -- the recipe list's hover glow on rows
T.ROW_SHADE = { 0.025, 0.045 }   -- the faint shade of odd and even list rows
T.ROW_ACTION_TICK = 0.05   -- how often the row actions (W.RowAction) follow the mouse, seconds
T.EDIT_W = 60         -- W.TimeBox without a width
T.LINE_W = 150        -- W.LineEdit, W.SearchBox, W.Picker without a width

-- the width of the page area of the main window (D-71)
T.PAGE_W = 602
T.PAGE_W_NOW = 602
T.PAGE_H = 478   -- the page area under the window's head
                 -- the main window sets it to its dragged height less 120 (D-68, D-69), W.FitLists follows

-- The page scaffold (W.Page): every page is built of the same parts
T.LAYOUT = {
    ROW_H = 22,       -- a band of controls: as high as the red button
    LINE_H = 16,      -- a band of text: the hint or counts line under the head row, a footer line
    GAP = 4,          -- between two bands, after the last band, and before the bottom row or the footer
    ITEM_GAP = 6,     -- between two controls of a band (between two chips: T.CHIP_GAP)
    TEXT_X = 6,       -- a line's text from the page's edges (as the cells of a list and a picker's text)
    COLHEAD_H = 18,   -- the column heads over a list (gold, T.FONT.head)
    SPLIT_X = 306,    -- a list with a detail inset beside it: the list 290 wide, its bar, then the inset
    SPLIT_LIST_W = 290,
    EMPTY_Y = 36,     -- the empty state's top below the top of the list it stands for
    DETAIL = { PAD = 8, ICON = 32, TITLE_X = 44, TITLE_H = 18, SUB_Y = 28, BODY_Y = 46, BUTTONS = 32 },
}

-- the main window (D-68, D-70)
T.MAIN = {
    -- the hub (D-73) in the client's own window frame (D-84, D-69)
    W = 806, H = 667, FRAME_TOP = 22, FRAME_X = 3, FRAME_BOTTOM = 3,
    -- the client's minimize button (UIPanelHideButtonNoScripts) left of its close button (D-71)
    MIN_SIZE = 24, MIN_SIZE_OLD = 20,
    -- the opacity slider in the title bar left of the minimize button (F-208)
    ALPHA = { LABEL_W = 64, GAP = 6, W = 90, H = 16, TRACK = 0.45, THUMB_W = 6, THUMB_H = 12, GAP_R = 6 },
    -- the size the player can drag (D-68, D-71)
    H_MIN = 667, H_MAX = 967, GRIP = 16,
    W_MIN = 806, W_MAX = 1440,
    -- the bar the minimize button leaves (D-71)
    MINI = { W = 214, H = 36, LOGO = 22, LOGO_X = 9, TEXT_X = 38, NAME_Y = 7, PAGE_Y = -7, X = 20, X_R = 6, TEXT_W = 140 },
    -- the head (D-73), HEAD_H high over the whole width (D-84)
    HEAD_H = 60, LOGO = 44, LOGO_X = 12, HEAD_TEXT_X = 66, NAME_Y = 12, HEAD_SUB_Y = 38, NAME_FONT = "GameFontNormalHuge",
    BANNER_X = 200, SEARCH_W = 180, HBTN = 24, HBTN_GAP = 6, HBTN_R = 10, HBTN_Y = 18,
    -- the tabs (D-73) under the head: TAB_H high from TAB_X
    TAB_H = 26, TAB_X = 6, TAB_GAP = 3, TAB_PAD = 10, TAB_ICON = 16, TAB_ICON_GAP = 5, TAB_LINE = 2, GEAR_W = 34,
    -- the side bar of the open tab (D-73) (D-49)
    NAV_HEAD = 40, NAV_HEAD_ICON = 28, NAV_HEAD_X = 38, HEAD_RULE_Y = 38, NAV_GAP = 4,
    NAV_W = 164, NAV_LIST_H = 474, NAV_SUB_X = 28, NAV_SUB2_X = 34, NAV_SUB3_X = 46, SEL_W = 2,
    NAV_ROW_H = 24, NAV_LABEL_X = 8, NAV_ICON = 16, NAV_ICON_X = 7, FOLD = 14, FOLD_R = 6,
    -- the search (in the head): typing turns the side bar into the results
    SEARCH_GAP = 6, SEARCH_MIN = 2, RES_ROWS = 22, RES_ROW_H = 21, RES_MAX = 8, RES_HIT_X = 18,
    MARGIN = 6,           -- the side bar and the page from the window's edge
    TOP = 112,            -- they start this far below the top (the title bar, the head and the tabs)
    BOTTOM = 25,          -- and end this far above the bottom (the footer and the frame)
    FOOT_H = 22,          -- the footer's height
    LIST_W = 176,         -- the side bar
    CONTENT_X = 184,      -- the page's field's left edge
    INNER = 6,            -- the side bar's parts inside it
    PAGE_PAD = 7,         -- the page inside its field
    -- the footer (D-73), BOTTOM high: the recording state from FOOT_X
    FOOT_X = 10, MENU_SIZE = 16,
    -- the author's channels (T.LINKS, D-108) at the footer's right end
    LINK = 16, LINK_GAP = 6, LINK_TEXT_GAP = 10,
    -- the page head (D-69, D-73) at the top of the page's field, PAGE_HEAD high (D-49)
    PAGE_HEAD = 38, TITLE_Y = 2, SUB_Y = 21, RULE_Y = 35, RULE_ALPHA = 0.7, ICON_Y = 4, PAGE_ICON = 30, PAGE_ICON_GAP = 8,
    ICON_SIZE = 22, ICON_GAP = 6,
}

-- The hub's colours (D-73): the window dark brown-black with a thin gold edge
T.HUB = {
    BG = { 0.065, 0.05, 0.035, 0.97 },
    EDGE = { 0.78, 0.6, 0.27, 0.9 },
    LINE = { 0.78, 0.6, 0.27, 0.35 },    -- the lines between head, tabs, side bar, page and footer
    HEAD_BG = { 0.11, 0.075, 0.045, 1 },
    SIDE_BG = { 0.09, 0.07, 0.045, 0.9 },
    TAB_BG = { 0.12, 0.09, 0.06, 0.95 },
    TAB_ON = { 0.25, 0.18, 0.09, 1 },
    TAB_EDGE = { 0.78, 0.6, 0.27, 0.45 },
    BTN_BG = { 0.07, 0.05, 0.03, 0.95 },
    ROW_HOVER = { 1, 0.85, 0.5, 0.07 },
    ROW_ON = { 0.85, 0.62, 0.2, 0.2 },
    -- the client's picture behind the head
    BANNER = { file = "Interface\\Glues\\LoadingScreens\\LoadScreenKalimdor", coords = { 0, 1, 0.36, 0.47 }, alpha = 0.6, FADE = 160 },
}

-- The symbol of each page and side window in the side bar and of each tab (D-81, before it the client's marks of D-70)
local function own(key) return { file = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\" .. key, own = true } end
T.NAV_ICONS = {
    overview = own("overview"),
    lineup = own("lineup"),
    raidcheck = own("raidcheck"),
    softres = own("softres"),
    raidnote = own("raidnote"),
    rolls = own("rolls"),
    awards = own("awards"),
    raidlog = own("raidlog"),
    points = own("points"),
    stats = own("stats"),
    lootlog = own("lootlog"),
    lootgrid = own("lootgrid"),
    raids = own("raids"),
    planner = own("planner"),
    gear = own("gear"),
    talents = own("talents"),
    professions = own("professions"),
    scrolls = own("scrolls"),
    dungeons = own("dungeons"),
    raidjournal = own("raidjournal"),
    quests = own("quests"),
    map = own("map"),
    members = own("members"),
    calls = own("calls"),
    versions = own("versions"),
    calendar = own("calendar"),
    bank = own("bank"),
    duels = own("duels"),
    tools = own("tools"),
    settings = own("settings"),
    about = own("about"),
    feedback = own("feedback"),
    characters = own("characters"),
    charitems = own("charitems"),
    charlocks = own("charlocks"),
    charrep = own("charrep"),
    characcounts = own("characcounts"),
    auras = own("auras"),
    ["win:talents"] = own("win_talents"),
    ["win:rolls"] = own("win_rolls"),
    ["win:softres"] = own("win_softres"),
}

-- The symbol of each tab (D-73, D-81), the same gold line art as the side bar's.
T.TAB_ICONS = {
    gear = own("tab_gear"), dungeons = own("tab_dungeons"), prof = own("tab_prof"), talents = own("tab_talents"),
    raid = own("tab_raid"), guild = own("tab_guild"), characters = own("tab_characters"), auras = own("tab_auras"), amisia = own("tab_amisia"),
}

-- A bar of the auction house's category list
T.NAVBAR = {
    TEX_H = 32, BAR_H = 21,
    TOP = { X = -2, R = 2, HL_X = 0 },
    SUB = { X = 1, R = 1, HL_X = 10 },
}

-- the calendar page (UI/Pages/Calendar.lua, the tab "Kalender")
T.CALPAGE = {
    TITLE_W = 160,        -- the month's title between the arrows (T.FONT.big, gold, centred)
    GRID_Y = 26,          -- the grid below the page's top (under the head row)
    CELL_W = 56, CELL_H = 64,
    HEAD_H = 20,          -- the weekday bar (the client calendar's weekday art)
    PAD = 4,              -- a cell's texts from its edges
    DAY_Y = 3,            -- the day's number below the cell's top (T.FONT.body)
    EVENT_Y = 20,         -- the first date's time below the cell's top, its title LINE_H under it
    LINE_H = 12,          -- one line of a date in a cell (T.FONT.text)
    DOT = 8,              -- the own state's dot at the cell's top right
    DARK = 0.45,          -- a day of another month: its ground this bright
    TODAY = 2,            -- the gold frame round today
    -- the day's inset on the right
    RIGHT_X = 400, RIGHT_W = 202,
    RIGHT_TOP = 6,        -- the day's inset starts this far below the grid's top
    INNER = 6,            -- its texts from its edges
    TERM_Y = 26,          -- the day's dates (TERM_H each, TERMS at most) under the day's title
    TERM_H = 18, TERMS = 2,
    TOTALS_Y = 64,        -- the totals of the chosen date
    LIST_Y = 84,          -- the participants (rows ROW_H high)
    ROW_H = 18, ROWS = 17,
    LIST_W = 178,         -- RIGHT_W - 2 x INNER - T.SCROLL_ROOM
    CELL_ICON = 14,
    -- the participant columns, as the raid calendar window's (T.RAIDCAL.COLS)
    COLS = { { "r", 2, 34 }, { "class", 38, 14 }, { "name", 54, 90 }, { "src", 146, 30 } },
    ROLE_LETTER_X = 17,
    COMPACT_HEAD = true,  -- the groups' heads as flat one-line bars in the small gold font
    BUTTON_W = 110,       -- "Anmelden ..." / "Ändern ..." and "Zur Aufstellung" (at least; FitChip)
    -- the new event's form in the day's inset (F-217)
    FORM_LABEL_H = 14, FORM_GAP = 6, TIME_W = 60, DESC_H = 70, FORM_BUTTON_W = 90,
    DISCORD_H = 150,      -- the Discord text to copy
}

-- the round class icons (W.SetClassIcon: the members page, the duels page): the client's class circles
T.CLASS_ICON = {
    TEXTURE = "Interface\\TargetingFrame\\UI-Classes-Circles",
    -- the class's part of TEXTURE when the client's CLASS_ICON_TCOORDS lacks it
    COORDS = {
        WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
        DRUID = { 0.7421875, 0.98828125, 0, 0.25 }, HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
        PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 }, WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 },
        PALADIN = { 0, 0.25, 0.5, 0.75 },
    },
}

-- the members page (F-104, F-210)
T.MEMBERS = {
    ROWS = 9, ROW_H = 46,
    CLASS_W = 130, PROF_W = 130, SEARCH_W = 140,   -- the head row's dropdowns and the search box
    ICON = 36, ICON_X = 6,                         -- the round class icon (T.CLASS_ICON), centred on the row
    LINE1_Y = -8, LINE2_Y = -26,                   -- the two lines of text below the row's top
    GAP = 8,                                       -- between two columns (was 4)
    NAME_X = 48, NAME_W = 112,                     -- the name (T.FONT.body), under it class and rank
    INDENT = 14,                                   -- an alt under its main: class icon and name this far right (F-210)
    LEVEL_X = 168, LEVEL_W = 26,                   -- the level, its own column on the first line
    IL_X = 202, IL_W = 28, IL_COLOR = "|cffffffff", -- the item level, its own column on the first line
    ZONE_X = 238, ZONE_W = 100,                    -- the zone and the time column
    SMALL_ICON = 12, SMALL_GAP = 3,                -- the map and clock icons before their texts
    MAP_ICON = "Interface\\Icons\\INV_Misc_Map_01",
    CLOCK_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    -- the professions from PROF_X to 588: two main ones of 2 x 119 + 4 = 242, under them three secondary ones of 3 x 78 + 2 x 4 = 242
    PROF_X = 346, MAIN_BOXES = 2, MAIN_BOX_W = 119, BOXES = 3,
    BOX_W = 78, BOX_H = 18, BOX_GAP = 4, BOX_Y = -4, BOX_ROW_GAP = 3,
    BOX_ICON = 18, BAR_H = 14, BAR_GAP = 2, BAR_PAD = 3,
    BAR_COLOR = { 0.25, 0.42, 0.85 },              -- the bar's fill (the classic profession window's blue)
    NUM_FONT = "NumberFontNormalSmall",            -- the skill on the icon
    -- the column heads (sort on click; Berufe sorts by the skill), x and width on the list
    COLS = { { "name", 48, 112 }, { "level", 168, 26 }, { "ilvl", 202, 28 }, { "zone", 238, 34 }, { "last", 274, 68 },
        { "prof", 346, 120 } },
}

-- the page Aufrufe (UI/Pages/Calls.lua, tab Gilde, F-211)
T.CALLS = {
    ROWS = 5, ROW_H = 80, PAD = 8,
    LINE1_Y = -8, LINE2_Y = -28, LINE3_Y = -44, LINE4_Y = -60,
    TITLE_W = 400, WHEN_W = 160, INFO_W = 440, NOTE_W = 560,
    ACTION_Y = -42,                                -- the action's centre below the row's top
    FULL = "|cff4fbf7a",                           -- "voll"
    -- the form: field widths
    ART_W = 130, DUNGEON_W = 280, LEVEL_W = 100, TIME_MODE_W = 110, TIME_W = 60, ROLE_W = 90, LABEL_GAP = 6,
    -- the creator's view: column heads (x, width on the list) and rows
    MINE_ROWS = 14, MINE_ROW_H = 22,
    COLS = { { "name", 6, 170 }, { "level", 180, 44 }, { "role", 228, 80 }, { "il", 312, 50 }, { "status", 366, 110 } },
    ACTION_GAP = 10,                               -- between the row actions "Einladen" and "Ablehnen"
}

-- the page Amisia-Versionen (F-237, F-253)
T.VERSIONS = {
    ROWS = 18, ROW_H = 20,
    DOT = 12, DOT_X = 4,                           -- the online mark (the friends list's), from the row's left edge
    ONLINE_ICON = "Interface\\FriendsFrame\\StatusIcon-Online",
    MOD_ICON = 12, MOD_GAP = 2,                    -- a module's symbol and the room between two
    MOD_ART = { quests = own("quests"), professions = own("tab_prof") },   -- a module without a tab of its own, or with a tab of another key
    -- the columns: key, x, width on the list (the name's text starts at NAME_X, after the mark)
    -- mods: room for the symbols of all seven modules and one more (8 x MOD_ICON + 7 x MOD_GAP = 110)
    COLS = { { "name", 20, 136 }, { "ver", 160, 46 }, { "mods", 208, 110 }, { "lang", 322, 62 }, { "view", 388, 62 },
        { "where", 454, 44 }, { "last", 502, 88 } },
    VERSIONS = 3,                                  -- the summary names the most common versions, the rest as a count
}

-- the page Karte (tab Ausrüstung, F-045)
T.MAPPAGE = {
    ROWS = 13, ROW_H = 24,
    PICKER_W = 240, OPEN_W = 130,
    CARD_LINES = 2, ARROW = 16, ARROW_X = 6, TEXT_X = 28, TEXT_Y = 2,
    CARD_SHADE = 0.045,
    ARROW_TEX = "Interface\\AddOns\\Amisia\\Media\\Icons\\arrow",
    -- the place list: kind, source, place, items, the button "Karte"; the zone head over the whole row
    COLS = { { "kind", 4, 66 }, { "src", 74, 186 }, { "where", 264, 100 }, { "items", 368, 164 }, { "go", 540, 46, cell = false } },
    GO_X = 536, GO_W = 54, HEAD_X = 4, HEAD_W = 528,
    -- the view "Ohne Ort": the item, the reason
    NP_COLS = { { "name", 4, 220 }, { "why", 230, 350 } },
}

-- the quest journal of a dungeon (F-138), whose run planner (F-139) still uses these
T.DJOURNAL = {
    ART_Y = 26, CONTENT_Y = 78,
    ROWS = 9, ROW_H = 37, LIST_W = 232, DETAIL_X = 248,
    -- a card of the list: the state mark, title
    MARK = 16, MARK_X = 6, MARK_Y = -4, TEXT_X = 26, LINE1_Y = -5, LINE2_Y = -21, RIGHT_PAD = 6,
    -- the inset: its mark, title and info line; the scrolling body below BODY_Y
    PAD = 8, ICON = 20, TITLE_X = 34, TITLE_Y = -8, INFO_Y = -28, BODY_Y = 46,
    SECTION_GAP = 8,           -- between the parts of the body
    LABEL_H = 16,              -- a gold label line ("Belohnung:", "Questweg:")
    BOX_PAD = 6,               -- the next step's text inside its box
    TILE_H = 34, TILE_ICON = 28, TILE_GAP = 4, TILE_TEXT_X = 34,
    -- the run planner (F-139): the run's sum in the image
    RUN_W = 200, RUN_X = 6, RUN_Y = -8, BAR_H = 6, BAR_Y = 10,
    XP_COLOR = { 0.58, 0.0, 0.55 }, GAIN_COLOR = { 0.0, 0.39, 0.88 }, BAR_BG = { 0, 0, 0, 0.6 },
    WORTH_H = 2, WORTH_Y = 3,
    LVL_W = 110, LVL_H = 6, LVL_ROW = 16, LVL_GAP = 8,
    LVL_LOW = { 0.75, 0.3, 0.2, 0.9 }, LVL_OK = { 0.31, 0.82, 0.42, 0.9 }, LVL_GREY = { 0.5, 0.5, 0.5, 0.9 },
    STOP_X = 10, NODE = 14, NODE_TEXT_X = 20, LINK_W = 2, DONE_H = 20,
    PLAN_W = 96,               -- "Lauf planen" in the planner's image, left of "Alle auf Karte"
}

-- The part Quests of a dungeon (F-350, Pages/Dungeons.lua), a list over the whole width
T.DQUESTS = {
    HEAD_H = 40, COUNT_Y = -24, BAR_W = 320, PCT_W = 100, BAR_H = 14, BAR_Y = -20,
    OWN = { 0.36, 0.05, 0.34, 1 }, GAIN = { 0.93, 0.45, 0.85, 1 }, BAR_BG = { 0, 0, 0, 0.6 },
    ROW_H = 32, GROUP_BG = { 0, 0, 0, 0.35 }, FOLD = 14, FOLD_X = 8,
    PLUS = "Interface\\Buttons\\UI-PlusButton-Up", MINUS = "Interface\\Buttons\\UI-MinusButton-Up",
    DISC = 24, DISC_X = 8, MARK = 16, STRIPE = 3, LOG = { 0.25, 0.55, 1, 1 },
    TEXT_X = 40, LINE1_Y = -3, LINE2_Y = -18, RIGHT_W = 270,
    ICONS = 6, ICON = 18, ICON_GAP = 3, UP = { 0.12, 1, 0, 1 },
    XP = "|cffff8ad8", XP_W = 52, GROUP_W = 30, GROUP_ICON = "Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon",
    BTN = 18, BTN_GAP = 4, RIGHT_PAD = 6,
    INDENT = 40, LABEL_W = 96, STEP = 14, TILE_GAP = 4, TILE_ICON = 24, COLLECT = 10, TEXT_MAX = 140,
}

-- The loot toast (F-152, D-79): its lines W wide in a holder H high
T.LOOTTOAST = {
    W = 360, H = 240, X = -120, Y = 110, SPACE = 2, GAP = 4, FONT = "GameFontNormalLarge",
    SIZE = 16, SIZE_MIN = 10, SIZE_MAX = 32, LINE_PAD = 6, ICON_PAD = 4,
    SHOW = 3, FADE_IN = 0.2, FADE_OUT = 0.8, RISE = 30, MAX = 6,
    -- the settings of F-158: the time shown (s), the lines at once, the opacity (%)
    SHOW_MIN = 1, SHOW_MAX = 10, MAX_MIN = 1, MAX_MAX = 12, ALPHA_MIN = 20,
    -- the client's own fonts to choose ("default": the font object's)
    FONTS = { friz = "Fonts\\FRIZQT__.TTF", arial = "Fonts\\ARIALN.TTF", skurri = "Fonts\\SKURRI.TTF",
              morpheus = "Fonts\\MORPHEUS.TTF" },
    -- while it is moved: a dark ground with a gold edge, the hint, "Fertig" (F-158)
    MOVE_BG = { 0, 0, 0, 0.55 }, MOVE_EDGE = { 0.78, 0.6, 0.27, 0.9 }, DONE_W = 70,
}

-- The start of Dungeons and Raids as a table (F-148, D-74, F-251)
T.DTABLE = {
    ROW_H = 38, ART_X = 2, ART_W = 84, ART_H = 32, NAME_X = 92, NAME_Y = 8, SUB_Y = -9, GAP = 6, MIN_ROWS = 4,
    SIGN = 14, SIGN_X = 6, GROUP_X = 26, SIDE = 22, ACT = 22, ACCESS = 16,
    WIDTH = { level = 50, side = 42, zone = 100, access = 50, quests = 54, act = 44, size = 46 },
    BADGE_H = 15, BADGE_PAD = 5, BADGE_GAP = 5,
    NEW_BG = { 0.10, 0.30, 0.10, 0.95 }, NEW_EDGE = { 0.31, 0.82, 0.42, 0.9 }, NEW_TEXT = { 0.55, 1, 0.55 },
    DAY_BG = { 0.25, 0.18, 0.05, 0.95 }, DAY_EDGE = { 1, 0.82, 0, 0.8 }, DAY_TEXT = { 1, 0.82, 0 },
    ACCESS_TEX = { ok = "Interface\\RaidFrame\\ReadyCheck-Ready", missing = "Interface\\RaidFrame\\ReadyCheck-NotReady",
        unknown = "Interface\\RaidFrame\\ReadyCheck-Waiting" },
    SIZE = { [10] = { 0.12, 1, 0 }, [20] = { 0.25, 0.6, 1 }, [40] = { 0.73, 0.4, 1 } },
    GROUP_BG = { 0.18, 0.13, 0.07, 0.9 }, EDGE = 0.45, HERE = { 0.31, 0.82, 0.42 },
}

-- The dungeon cards (F-265, Pages/Dungeons.lua)
T.DCARD = {
    MIN_W = 180, COLS_MAX = 5, H = 96, GAP = 8, HEAD_H = 22, PAD = 6, KEY = 20, KEY_GAP = 3, COIN = 18,
    QUEST_H = 16, QUEST_PAD = 5, BOTTOM_H = 52, SHADE = { 0, 0, 0, 0.62 }, TOP_SHADE = { 0, 0, 0, 0.35 },
    QUEST_BG = { 0.25, 0.18, 0.05, 0.95 }, QUEST_EDGE = { 1, 0.82, 0, 0.8 }, QUEST_TEXT = { 1, 0.82, 0 },
    COIN_GLOW = { 1, 0.82, 0.2, 0.9 }, LABEL = { 0.82, 0.8, 0.86 },
}

-- The dungeon picker of the detail's head row (F-265)
T.DPICK = {
    FIELD_W = 230, COLS = 3, COL_W = 230, GAP = 8, PAD = 8, HEAD_H = 34, ROW_H = 24, ART_W = 36, ART_H = 18,
    COIN = 14, LEGEND_H = 20, RANGES = { { 1, 30 }, { 31, 50 }, { 51, 60 } },
    ORANGE = { 1, 0.55, 0.15 }, ORANGE_BG = { 1, 0.55, 0.15, 0.12 }, CHOSEN = { 1, 0.82, 0, 0.22 },
}

-- The journal's detail parts (D-72, Pages/Dungeons.lua and RaidJournal.lua) (F-266)
T.DPART = {
    RUN = { W = 124, H = 14, TEXT_W = 40, BAR_W = 80, BAR_H = 6 },
    MAP = { BAR_H = 22, ARROW = 18, GAP = 4, ZOOM_MAX = 6, WHEEL = 1.25, PIN = 16, HINT_W = 220,
        SPOT = 18 },   -- SPOT: a boss spot or the entrance on a tile map (F-270)
    ACCESS = { ROW_H = 46, ICON = 32, STEP_ICON = 16, TEXT_X = 40, STEP_X = 26, BTN = 20, BTN_GAP = 4, BADGE_H = 15,
        BADGE_PAD = 5, LINE_Y = { -4, -18, -31 }, HAVE = { 0.31, 0.82, 0.42 }, MISS = { 1, 0.4, 0.4 }, NEXT = { 1, 0.82, 0 },
        MISS_BG = { 0.30, 0.06, 0.06, 0.95 }, MISS_EDGE = { 1, 0.4, 0.4, 0.8 }, OPT_BG = { 0.15, 0.15, 0.15, 0.95 },
        OPT_EDGE = { 0.6, 0.6, 0.6, 0.7 }, OPT_TEXT = { 0.75, 0.75, 0.75 },
        ARROW = "Interface\\Minimap\\MiniMap-QuestArrow", MAP = "Interface\\WorldMap\\UI-World-Icon", DIAMOND = "QuestNormal" },
    -- the part Zeiten (F-166): rows ROW_H high, four cells at X with widths W (the first from TEXT_X)
    TIMES = { ROW_H = 22, X = { 4, 220, 330, 440 }, W = { 210, 104, 104, 130 } },
    -- the part Notiz (F-212): the note's field EDIT_H high
    NOTE = { EDIT_H = 120, GAP = 6, BAR_H = 20, ROW_H = 28, PORT = 24, PORT_X = 4, NAME_X = 34, NAME_W = 170, EDIT_X = 210 },
}

-- The run timer window (F-166, Gear/RunTimer.lua, AmisiaRunTimer) (F-167)
T.ROUTE = {
    BAR_H = 28, PAD = 6, BAR_X = 8, BAR_Y = 8, NAME_W = 110, MENU_W = 260, BAR_SHADE = 0.78,
    LAYER_LEVEL = 290, OVERLAY_LEVEL = 340, STOP = 18, HIT = 14, LINE = 3,
    DOT = 4, DOT_STEP = 6, MAX_DOTS = 1500,
    JOIN = { 0.89, 0.72, 0.34, 0.95 }, STROKE = { 0.35, 0.75, 1, 0.9 }, LIVE = { 0.65, 0.9, 1, 1 },
    STOP_COLOR = { 0.89, 0.72, 0.34 }, NOW = { 0.3, 0.9, 0.3 }, DONE = { 0.5, 0.5, 0.5 },
}

-- the dungeon quest givers on the world map (F-179, Gear/QuestGiverPins.lua)
T.GIVER_PIN = {
    SIZE = 16, BADGE = 11, OFFSET = 9, SOON = 0.43,
    LEVEL = { red = { 1, 0.13, 0.13 }, orange = { 1, 0.5, 0.25 }, yellow = { 1, 1, 0 }, green = { 0.25, 0.75, 0.25 },
        grey = { 0.5, 0.5, 0.5 } },
}

-- The window "Lauf-Zeiten" (F-166, F-180, D-166)
T.RUNTIMER = { W = 300, PAD = 14, TOP = 30, COL_W = { 84, 80, 108 }, LABEL_H = 14, VALUE_H = 20, GAP = 4, LINE_H = 14,
    RULE_GAP = 8, PORT = 32, PORT_GAP = 6, COLS = 7, SECTION_GAP = 8, HEAD_H = 16, RESULT_W = 170, RESULT_Y = 4,
    BOTTOM_H = 32, TICK = 0.2,
    -- the red cross CROSS square over the portrait of a boss killed or a rare seen dead
    CROSS = 22, CROSS_TEX = "Interface\\RaidFrame\\ReadyCheck-NotReady", COIN = 14,
    COINS = { { 10000, "Interface\\MoneyFrame\\UI-GoldIcon" }, { 100, "Interface\\MoneyFrame\\UI-SilverIcon" },
        { 1, "Interface\\MoneyFrame\\UI-CopperIcon" } },
    GRIP_ROOM = 8, SCALE_MIN = 0.6, SCALE_MAX = 1.2 }

-- The dungeon bar (F-168, F-173)
T.QUESTITEMS = { W = 472, PAD = 18, TOP = 30, HEAD_H = 24, LIST_GAP = 6, ROWS = 10, ROW_H = 34, ICON = 24, ICON_X = 4,
    TEXT_X = 34, LINK_W = 70, SCROLL = 16, BOTTOM_H = 30, SET_W = 100,
    MIN_W = 472, MIN_H = 200, MAX_W = 800, MAX_H = 1000 }   -- the grip

-- The target window (F-203, F-404, Gear/Map.lua, AmisiaArrow): a round dial, under it a card as wide as its text, DIAL to TEXT_MAX;
-- compact a smaller dial and the distance. LETTERS: how far out the compass letters stand, as a share of the dial.
T.TARGETWIN = { DIAL = 104, COMPACT_DIAL = 88, HEAD = 18, COMPACT_HEAD = 6, MARK = 10, MARK_IN = 4, ARROW = 34, LETTERS = 0.34, GAP = 6,
    CARD_H = 58, COMPACT_CARD_H = 20, TEXT_MAX = 200, PAD = 8, TOP = 7, LINE_GAP = 2, ETA_GAP = 6, SHADE = 0.72, EDGE = 0.3, CLOSE = 14,
    LETTER = { 0.94, 0.92, 0.86 }, NORTH = { 0.94, 0.31, 0.24 } }
-- The window "Abfahrten" at a dock (F-267, Gear/TransportWindow.lua, AmisiaTransportTimer), the target window's kind
T.TRANSPORT = { W = 250, MAX_W = 400, SHADE = 0.78, PAD = 10, TOP = 8, HEAD_H = 14, GAP = 4, ROW_H = 16, TIME_W = 86,
    NOTE_GAP = 4, NOTE_H = 24 }

-- The pictures in the raid check's list (F-362): a flask's, an elixir's, food's; so many elixirs side by side, then "+n"
T.RAIDCHECK = { ICON = 16, STEP = 17, ELIXIRS = 6 }

-- The bar of a running break (F-361, UI/BreakBar.lua)
T.BREAKBAR = { W = 260, H = 58, Y = -150, PAD = 10, TOP = 8, TITLE_H = 18, BAR_Y = -29, BAR_H = 6, NOTE_Y = -39, NOTE_H = 12, TIME_W = 70,
    SHADE = 0.78, FILL = { 0.89, 0.72, 0.34, 1 }, LAST = { 0.88, 0.34, 0.29, 1 }, EMPTY = { 1, 1, 1, 0.12 }, LAST_S = 60 }

-- The light over the map pin (F-206)
T.BEACON = { BEAM_H = 220, BEAM_W = 14, GLOW_W = 56, GLOW_ALPHA = 0.4, COLOR = { 1, 0.78, 0.3 },
    RING_W = 84, RING_H = 28, BOX_GAP = 6, BOX_H = 40, BOX_MIN = 80, BOX_MAX = 220, PAD = 10, PAD_Y = 5,
    SHADE = 0.8, TICK = 0.1, REFOLLOW = 0.5,
    -- sized like a thing in the world (2026-11-15)
    FOV = 60, BEAM_YD = 16, BEAM_MIN = 60, BEAM_MAX = 360, THIN = 0.4, WIDE = 1.5, NEAR = 8, FAR = 100,
    FOOT = 0.25, FOOT_LOW = 0.1 }

-- The own position in instances (F-290, D-218, Gear/PosTrack.lua): no sizes but the limits of the measurement
T.POS = {
    REF_H = 1080,
    -- which flight masters: up to ANCHORS at a time, AWAY outside the instance's rectangle, mixed over SECTORS directions
    ANCHORS = 24, AWAY = 500, SECTORS = 8, MIN_ANCHORS = 6,
    -- switching: at most one per SWITCH; a marker counts after FRAMES frames
    SWITCH = 1 / 30, FRAMES = 2, WAIT_FRAMES = 4, TAKE = 0.5, NAV_WAIT = 0.5, SILENT = 36,
    SAME_PX = 0.5,        -- a marker this near the last one's place may still be the last one's
    JUMP_PX = 3,          -- without a place yet, a marker that moves more than this in a frame
    -- the search (Gear/PosSolve.lua): how long a marker counts
    AGE_STILL = 0.6, AGE_WALK = 0.35, EVERY = 0.1, CHECK = 2, BUDGET = 1.5,
    MIN_FREE = 4, MIN_EDGE = 8, MAX_RMS = 2, MAX_RMS_EDGE = 1, MAX_R = 8,
    -- a search that says another place than the one followed
    JUMP_YD = 80, JUMP_HITS = 3, DOUBT_HITS = 2, AGREE = 4, AGREE_Z = 10, MIN_R = 1,
    -- the filter that follows the player. A marker is off by FREE_SD or EDGE_SD pixels (inside the picture, held at the edge)
    FREE_SD = 0.5, EDGE_SD = 1, GATE = 3.3, STEP_YD = 3, FAR_PX = 30, TURNS = 3, SURE = 1.5, SHOW_R = 12, GONE = 80,
    -- the camera (radians, seconds): the first error of its direction and turning rate
    AIM = 0.006, RATE = 0.02, TURN_CALM = 0.02, TURN_BUSY = 3, CALM = 0.02, CALM_AFTER = 0.5, KICK = 4, SETTLE = 0.15,
    -- BAD refused in a row: the direction is searched anew from the markers of AIM_AGE
    BAD = 4, GOOD = 15, AIM_AGE = 0.2, AIM_EVERY = 0.06, AIM_SLOW = 0.2, AIM_SPIN = 0.8, AIM_SD = 0.08, AIM_RATE = 1,
    TRUST_N = 20,         -- over so many markers those at the edge have to fit, else they count no more
    -- walking: yards a second, how far off the first guess may be
    SPEED = 7, SPEED_SD = 5, SPEED_NOISE = 4, STEER = 0.5, SLOPE = 1,
    PREFER = 3,           -- a marker inside the picture comes so many times as often
    -- states: LOST without a marker that fits
    LOST = 3, LOST_AIM = 1, SEARCH = 20, NAP = 10, REST_AFTER = 1, REST_LATE = 8, REST_LOOK = 0.25, REST_PX = 1.5,
    -- another choice of the tracked target: YIELD, or YIELD_LONG after YIELD_MANY within YIELD_SPAN
    YIELD = 5, YIELD_LONG = 60, YIELD_MANY = 3, YIELD_SPAN = 60,
    IDLE = 0.25,                    -- how often a waiting session looks whether it may begin
    LOGIN_WAIT = 3,                 -- after a login before a target left lent by a /reload goes back
    -- the client's own opacity of its arrow by Enum.NavigationState, where it does not tell it
    ARROW = { Occluded = 0.6, InRange = 1 },
}

-- The instance map (F-291, UI/DungeonMapView.lua): its marks keep their size on screen at every zoom (F-294)
T.DMAP = {
    BOSS = 30, NEXT = 36, RIM = 2, GLOW = 3, ENTRANCE = 24, PASSAGE = 22, LABEL_GAP = 4, PLATE = { 0.05, 0.04, 0.03, 0.75 }, PLATE_PAD = 3,
    SMALL = { BOSS = 24, NEXT = 28, ENTRANCE = 20, PASSAGE = 18, BADGE = 12 },
    SPREAD = 0.95, SHIFT = 0.9, ROUNDS = 12, CLICK = 4,
    RIM_COLOR = { 0, 0, 0, 0.65 }, NEXT_COLOR = { 1, 0.82, 0 }, GLOW_A = 0.9, OVER = { 1, 0.96, 0.7 },
    DOT = 12, DOT_RIM = 2, CIRCLE = 0.22, PALE = 0.45, WEDGE = 36, GLIDE = 0.12, SNAP = 15, LOOK = 0.1,
    WANTED = 0.6, WANTED_IN = 3,
    -- a boss's marks (F-351): its number in the game's order on a bubble BADGE px high
    BADGE = 14, BADGE_PAD = 3, BADGE_IN = 2, BADGE_RIM = 1, BADGE_BG = { 0.06, 0.05, 0.04, 0.92 }, BADGE_EDGE = { 1, 0.82, 0 },
    NUM_FONT = "NumberFontNormalSmall", LEVEL_GAP = 2, LEVEL_PAD = 1,
    DONE = 0.6, DONE_IN = 3, DONE_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready",
    -- the way (F-308): the whole of it WAY thick, to the next boss WAY_NEXT in gold with a dark rim and arrows
    WAY = 2, WAY_COLOR = { 0.95, 0.90, 0.75, 0.38 }, WAY_NEXT = 3, WAY_NEXT_COLOR = { 1, 0.82, 0, 0.95 }, WAY_RIM = 1,
    WAY_RIM_COLOR = { 0, 0, 0, 0.6 }, WAY_ARROW = 18, WAY_ARROW_EVERY = 110, WAY_ARROWS = 12,
    WAY_GAP = 60,          -- yards between two pieces that still belong together
    TRAIL_STEP = 20,       -- floor pixels between the points of a way that tell its floor (PosFloor)
    LABEL_W = 320,         -- the floor's name after the arrows
    STATUS_H = 16,         -- the line under the map (the small window; a view with chips)
    GROUND = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal", GROUND_TINT = { 0.42, 0.37, 0.30 },
    GROUND_BG = { 0.13, 0.10, 0.07 }, SHADE = 28, SHADE_A = 0.6,
    -- a drawn map (F-320): DESK the colour round its parchment
    DESK = { 0.102, 0.075, 0.047 }, WAY_INK = { 0.27, 0.15, 0.05, 0.6 }, MAP_FONT = "Fonts\\MORPHEUS.TTF",
    TITLE = 56, TITLE_W = 780, TITLE_Y = 76, TITLE_MIN = 8, TITLE_COLOR = { 0.27, 0.15, 0.05 },
    NAME = 32, NAME_W = 280, NAME_MIN = 10, NAME_MAX = 20, NAMES_FROM = 0.22, NAME_COLOR = { 1, 0.90, 0.62 },
}

-- The small dungeon map (F-291, Gear/DungeonMapWindow.lua, AmisiaDungeonMap)
T.DMAPWIN = { W = 360, H = 330, MIN_W = 290, MIN_H = 220, MAX_W = 1000, MAX_H = 800, EDGE_X = 60, EDGE_Y = 120,
    PAD = 12, TOP = 28, FOOT_Y = 8, GRIP_ROOM = 8 }

-- The window "Raid-Notiz" (F-196, F-198, D-166)
T.RAIDNOTE = { W = 300, H = 220, OWN_WIN_H = 120, OWN_WIN_GAP = 10, HOVER = 0.1, EDGE_X = 220, MIN_W = 180, MIN_H = 90, MAX_W = 900, MAX_H = 800, GRIP = 16,
    TOP = 24, FROM_H = 16, PAD = 10, BAR = 10, LOCK = 16, LOCK_GAP = 2, LINK_W = 90,
    EDIT_H = 174, OWN_H = 64, GAP = 6, SET_W = 150, NAME_W = 120, COUNT_W = 140, MARK = 20, MARK_GAP = 4 }

-- The window "Gilden-Warteschlange" (F-227, D-166)
T.BGQUEUE = { W = 240, MIN_H = 90, EDGE_X = -360, TOP = 30, PAD = 12, BOTTOM = 14, BAR_H = 20, BAR_SHADE = 0.08, ROW_H = 16,
    INDENT = 25, FOOT_H = 18, RIGHT_W = 82, ROWS = 40, FOLD_H = 30, MIN = 24, MIN_OLD = 32, ICON = 16, ICON_X = 3,
    ICON_GAP = 6, MINE_W = 2, GEAR = 16, GEAR_GAP = 2, FOLD_TEXT_X = 10, FOLD_PAD = 4 }

-- The window of an item that starts a quest (F-181, F-179)
T.QUESTSTART = { W = 260, PAD = 18, TOP = 32, ICON = 44, MARK = 22, MARK_X = 10, MARK_Y = 4, GAP = 10, LINE_H = 14,
    BOTTOM = 14, MARK_ART = "Interface\\GossipFrame\\AvailableQuestIcon" }

-- The quest view of the page Quests (F-349, Amisia_Quests/UI/Pages/Quests.lua)
T.QUESTVIEW = { ROW_H = 34, LINE_Y = { -3, -18 }, ONE_Y = -10, TEXT_X = 32, MARK = 18, MARK_X = 8, ICON = 24, BTN = 20,
    BTN_GAP = 4, NOW = { 1, 0.82, 0 }, DONE = { 0.31, 0.82, 0.42 }, LOCK = { 1, 0.38, 0.25 }, NEXT_GO_W = 96,
    STATUS_W = 320, MIN_ROWS = 5,
    ART = { accept = "Interface\\GossipFrame\\AvailableQuestIcon", turnin = "Interface\\GossipFrame\\ActiveQuestIcon",
        kill = "Interface\\Cursor\\Attack", item = "Interface\\Cursor\\Pickup", object = "Interface\\Cursor\\Interact",
        explore = "Interface\\WorldMap\\UI-World-Icon", carry = "Interface\\Buttons\\Button-Backpack-Up",
        goal = "Interface\\GossipFrame\\ActiveQuestIcon", done = "Interface\\RaidFrame\\ReadyCheck-Ready",
        no = "Interface\\RaidFrame\\ReadyCheck-NotReady" } }

-- The list of the page Quests (F-353, Amisia_Quests/UI/Pages/Quests.lua)
T.QUESTPAGE = { BOX_LINES = 6, PAD = 8, LINE = 20, NEAR_COLS = 3, NEAR_ROWS = 2, NEAR_W = 190, NEAR_X = 14,
    ICONS = 3, ICON = 16, ICON_GAP = 3, UP = { 0.12, 1, 0, 1 }, XP = "|cffff8ad8", BTN = 18, BTN_GAP = 4,
    GROUP_X = 4 }

T.DUNGEONBAR = { H = 26, PAD = 6, GAP = 10, NAME_W = 130, CLOSE = 14, SHADE = 0.78, LIST_GAP = 2, LIST_W = 300, ROW_H = 18,
    ROW_NAME_W = 196, ROW_NOTE_W = 84, MAX_ROWS = 20, TICK = 0.5, NOTE_INDENT = 14 }

-- the part Übersicht of the detail views of Dungeons and Raids (F-154, D-85, F-250)
T.DBOSS = {
    LIST_W = 212, GAP = 8, MIN_ROWS = 3,
    ROW_H = 44, PORTRAIT = 36, PORT_X = 4, TEXT_X = 46, NAME_Y = -7, SUB_Y = -24,
    HEAD_H = 70, HEAD_PORT = 54, HEAD_PORT_X = 6, HEAD_TEXT_X = 72, HEAD_NAME_Y = -9, HEAD_SUB_Y = -32, HEAD_PLACE_Y = -49,
    PLATE_W = 26, PLATE_H = 14, PLATE_Y = 2, PLATE_BG = { 0.05, 0.04, 0.03, 0.92 }, HEAD_LINE_A = 0.7,
    LOOT_H = 40, ICON = 32, ICON_X = 4, LOOT_TEXT_X = 44, LOOT_NAME_Y = -5, LOOT_SUB_Y = -22,
    RATE_W = 40, GAIN_W = 32, STAR = 16, END = 6,
    SIGN = 14, SIGN_X = 8, GROUP_X = 28, GROUP_BG = { 0.16, 0.1, 0.04, 0.85 },
    ABILITY_RING = { 0.55, 0.55, 0.6 },   -- a boss's ability: the spell's icon in this ring (F-352)
    PIECE_X = 22, FOLD_OUT = 3,   -- a set token's pieces stand in by PIECE_X
    ZOOM = 0.9,                -- the model's portrait zoom (head and shoulders; only a client without pictures)
    FACE_INSET = 2,            -- the round picture inside the ring (D-193)
    ART_PORT_GAP = 3,          -- the boss's portrait on a dungeon's header image: its margin there
    MODEL_INSET = 0.15,        -- a model's margin per side as a share of the size
    PROBE_STEP = 0.2, PROBE_TRIES = 15, -- asking a creature's display id: every PROBE_STEP s, at most PROBE_TRIES times
    RETRY_AFTER = 8, RETRY_MAX = 3, -- a creature the client named no id
    LOG_MAX = 60,              -- the display ids the self-test can name (W.PortraitLog)
    DIM_ALPHA = 0.45,          -- the model's (or skull's) alpha in a portrait stepped back (W.DimPortrait)
    RING_DIM = { 0.45, 0.45, 0.45 },
    RING = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\boss_ring",
    NO_MODEL = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
    -- the quest log's signs of a group that folds (as the tables of Dungeons and Raids, F-148)
    PLUS = "Interface\\Buttons\\UI-PlusButton-Up", MINUS = "Interface\\Buttons\\UI-MinusButton-Up",
    HEAD_BG = { 0, 0, 0, 0.35 },
}

T.PROFPAGE = {
    SEARCH_W = 190, RANK_W = 120,
    STEP_ROWS = 9, STEP_H = 36, OUT_Y = 4, OUT_WAIT = 0.5, SKIP_ROWS = 20, TICK = 14, MARK_X = 4, TEXT_X = 22, LINE1_Y = -4, LINE2_Y = -19, COST_W = 80,
    TICK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready",
    SHOP_ROWS = 14, SHOP_H = 22,
    -- material, need, have, the other own characters, missing, price of one, source
    SHOP_COLS = { { "name", 4, 170 }, { "need", 178, 40, justify = "RIGHT" }, { "have", 222, 40, justify = "RIGHT" },
                  { "twinks", 266, 44, justify = "RIGHT" }, { "miss", 314, 40, justify = "RIGHT" },
                  { "price", 358, 64, justify = "RIGHT" }, { "src", 430, 148 } },
    -- the overview (F-151, D-78): section heads SEC_H high
    CARD_H = 44, CARD_MIN_W = 140, CARD_COLS_MIN = 4, CARD_COLS_MAX = 6, CARD_GAP = 6, WIDE_COLS = 2,
    CARD_ICON = 26, CARD_PAD = 6, CARD_TEXT_X = 38, CARD_NAME_Y = -9, CARD_SUB_Y = -24,
    CARD_NAME_FONT = "GameFontNormalSmall", CARD_SUB_FONT = "GameFontHighlightSmall",
    -- the thin bar at the foot of an own profession's tile: how many of its recipes one knows (F-367)
    CARD_BAR = { H = 3, BG = { 0, 0, 0, 0.6 }, COLOR = { 1, 0.82, 0, 0.75 } },
    -- the cards of "Alle Berufe" in a guild (F-233)
    CARD_GUILD_H = 58, CARD_GUILD_MIN_W = 180, CARD_GUILD_COLS_MIN = 2, CARD_GUILD_Y = -37, CARD_GUILD_LINE_Y = -40,
    -- the cards of "Deine Berufe": a third line, what one can learn now (D-284)
    CARD_OWN_H = 60, CARD_TODO_Y = -39,
    -- "Nächste Lehrer" (D-78): a framed table of TRAINER_COLS cells a row
    TRAINER_COLS = 3, TRAINER_H = 36, TRAINER_ICON = 24, TRAINER_PAD = 6, TRAINER_TEXT_X = 36, TRAINER_BTN = 18,
    TRAINER_NAME_Y = -5, TRAINER_LINE_Y = -20, TRAINER_EDGE = { 0.85, 0.7, 0.35, 0.5 },
    MAP_ART = "Interface\\WorldMap\\UI-World-Icon",
    -- the recipe view (D-82). The head band (HEAD_LINES lines)
    HEAD_LINES = 3, HEAD_ICON = 40, HEAD_TEXT_X = 48, LEGEND_W = 150, DOT = 8, DOT_GAP = 4, LEGEND_GAP = 10,
    DOT_ME = "Interface\\COMMON\\Indicator-Yellow", DOT_GUILD = "Interface\\COMMON\\Indicator-Green",
    -- the filter menu's button (Amisia's own funnel, D-81) and its flyout (FLY_PAD inside, FLY_GAP under it)
    FILTER_BTN = 20, FILTER_ICON = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\prof_filter", FLY_PAD = 6, FLY_GAP = 2,
    -- the chip "Von: <Name>" of the member mode (F-182)
    MEMBER_CHIP_W = 150, BACK_GAP = 32,
    -- the tab Abklingzeiten (F-232): character, cooldown, ready or time left, the recipe that started it
    CD_ROWS = 15, CD_H = 22,
    CD_COLS = { { "name", 4, 176 }, { "what", 184, 146 }, { "state", 334, 98 }, { "recipe", 436, 142 } },
    -- the tab Aufträge (F-231): rows ORDER_H high
    ORDER_ROWS = 9, ORDER_MAKERS = 8, ORDER_TIP_X = 16, ORDER_CAN = { 0.31, 0.75, 0.48, 0.12 }, ORDER_H = 34, ORDER_ACT_GAP = 4, ORDER_ACT_W = 250,
    -- Kisten, Handwerksaufträge, Spezialisierung (F-345)
    FAVOR_ACT_W = 70,
    -- "Auftrag stellen" beside "Fragen" in the recipe's guild box, ORDER_BTN_GAP after it
    ORDER_BTN_GAP = 4,
    -- the list LIST_W wide, rows ROW_H high (at least ROWS)
    LIST_W = 318, DETAIL_X = 334, ROW_H = 34, ROWS = 8, ROW_EDGE = { 0.4, 0.36, 0.28, 0.55 }, ROW_BAR_W = 3,
    ROW_ICON = 24, ROW_ICON_X = 8, ROW_TEXT_X = 38, ROW_RANK_W = 30, DOT_ME_R = 52, DOT_GUILD_R = 40,
    ROW_MARK_W = 60, ROW_MARK_R = 64,   -- "unbestätigt" fits
    -- a row of two lines ("Aus Material", "Gesucht", F-233): the name at ROW_LINE1_Y, the second line at ROW_LINE2_Y
    ROW_LINE1_Y = -4, ROW_LINE2_Y = -19,
    -- the recipe's detail: the icon RD_ICON at RD_PAD
    RD_PAD = 8, RD_ICON = 32, RD_TITLE_X = 46, RD_TITLE_Y = -9, RD_SUB_Y = -28, RD_BODY_Y = 46,
    STAR = 18, STAR_ICON = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\prof_star", STAR_OFF = 0.3,
    -- the recipe wish's bell (F-233, Amisia's own like the star, STAR square, STAR_OFF while off) BELL_GAP left of the star
    BELL_ICON = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\prof_bell", BELL_GAP = 4,
    RD_BOX_GAP = 6, RD_BOX_PAD = 6, RD_HEAD_H = 16, RD_LINE_H = 12, RD_CTRL_H = 22, RD_REAG_H = 18, RD_REAG_ICON = 16,
    RD_COUNT_W = 70, RD_HAVE_W = 64, RD_BOX_BG = { 0, 0, 0, 0.3 }, RD_GUILD_BG = { 0.25, 0.75, 0.25, 0.1 },
    -- the crafting list: its list LIST_W wide
    NEED_H = 34, NEED_HAVE_W = 70, QUEUE_N_W = 40,
    -- the menu "Woher?" of a reagent (F-160): wide enough for "Händler: name, zone 42, 65 · 1g 20s"
    WHERE_W = 360,
    ICON_COORDS = { 0.07, 0.93, 0.07, 0.93 },   -- a profession's icon without the client's icon frame
    CARD_BG = { 0, 0, 0, 0.45 }, CARD_EDGE = { 0.45, 0.4, 0.3, 0.6 }, CARD_HOVER = 0.08,
    SEC_H = 22, SEC_GAP = 10, SEC_LINE_GAP = 8, SEC_LINE_A = 0.6,
    -- the marks of the side bar besides the professions (their own client icons, D-75)
    MARK_ICONS = { overview = { file = "Interface\\GossipFrame\\TrainerGossipIcon" },
        camp = { file = "Interface\\GossipFrame\\BinderGossipIcon" }, favor = { file = "Interface\\Icons\\INV_Misc_Coin_02" },   -- favor: where the client has no picture of its currency
        orders = { file = "Interface\\GossipFrame\\PetitionGossipIcon" },
        cooldowns = { file = "Interface\\Icons\\INV_Misc_PocketWatch_01" },
        scrolls = { file = "Interface\\Icons\\INV_Scroll_03" } },
}

-- the page Duelle (tab PvP, F-106): three lists on the page's 590 px (F-169)
T.UNITINFO = { WORDS = { 0.56, 0.53, 0.64 }, ILVL = "ffffffff", SCORE = "ffffd100", ICON = 14 }
-- the button "Amisia" at the game's guild window (F-210, UI/GuildButton.lua)
T.GUILDBUTTON = { W = 80, H = 22, X = 0, Y = -2, TAB_GAP = 4 }

T.DUELS = {
    CLASS_W = 130, SEARCH_W = 140, RANGE_W = 110,  -- the second head row's class and time pickers, search box
    -- the card under the client's duel request (UI/DuelInfo.lua)
    CARD_GAP = 6, CARD_Y = -140, CARD_TIME = 60,
    HIST_ROWS = 12, HIST_ROW_H = 32, LINE1_Y = -3, LINE2_Y = -17,
    -- { key, x, width } of the history: time
    HIST_COLS = { { "t", 6, 66 }, { "w", 76, 166 }, { "l", 246, 166 }, { "k", 416, 50 }, { "z", 470, 114 } },
    HIST_ICON = 24, ICON_GAP = 4,
    ROWS = 19, ROW_H = 20,
    -- the leaderboard: rank, class icon (BOARD_ICON at the name column's x) and name
    BOARD_COLS = { { "rank", 6, 26, justify = "RIGHT" }, { "name", 38, 164, cx = 58, cw = 144 }, { "class", 206, 150 },
                   { "games", 360, 52, justify = "RIGHT" }, { "wins", 418, 76, justify = "CENTER" },
                   { "rate", 500, 70, justify = "RIGHT" } },
    BOARD_ICON = 16,
    -- the classes: class icon (BOARD_ICON) with rank and class, games, players, wins-losses, win rate
    CLASS_COLS = { { "class", 6, 200, cx = 26, cw = 180 }, { "games", 214, 60, justify = "RIGHT" }, { "players", 288, 60, justify = "RIGHT" },
                   { "wins", 366, 90, justify = "CENTER" }, { "rate", 470, 70, justify = "RIGHT" } },
}

-- The module Charaktere (F-292, F-293), on the page's 590 px.
T.CHARS = {
    -- the item tooltip's lines "Deine Charaktere" and their counts: a light blue that stands out (user 2026-12-19)
    TIP = { 0.4, 0.7, 1 },
    -- the pictures that choose a part of a page (F-398)
    TAB = 22, TAB_GAP = 5, TAB_DIM = 0.55, TAB_EDGE = { 0.25, 0.22, 0.18 }, TAB_NAME_GAP = 10, TAB_NAME_W = 150,
    -- the overview: one row per character, few columns for each picture over it
    ROWS = 10, ROW_H = 34, ICON = 26, ICON_X = 6, LINE1_Y = 7, LINE2_Y = -7,
    NAME = { "name", 42, 178 },
    COLS = {
        main = { { "level", 230, 84 }, { "rest", 320, 90 }, { "il", 414, 36, justify = "RIGHT" }, { "gold", 456, 68, justify = "RIGHT" }, { "marks", 536, 50 } },
        bags = { { "free", 230, 70 }, { "bank", 306, 70 }, { "dur", 382, 44 }, { "mail", 432, 114 }, { "ah", 546, 36, justify = "RIGHT" } },
        profs = { { "prof1", 230, 64 }, { "prof2", 300, 64 }, { "cooking", 376, 60 }, { "firstaid", 442, 60 }, { "fishing", 508, 60 } },
        place = { { "zone", 230, 130 }, { "home", 366, 124 }, { "last", 496, 92 } },
    },
    VIEW_ICONS = { main = "Interface\\Icons\\INV_Misc_GroupLooking", bags = "Interface\\Icons\\INV_Misc_Bag_08",
        profs = "Interface\\Icons\\Trade_BlackSmithing", place = "Interface\\Icons\\INV_Misc_Map_01" },
    PROF = 18, PROF_GAP = 5, MARK = 14, MARK_W = 17,
    LOW = 30,                                      -- durability below this percent is red
    -- one character: the class icon in the head row, the pictures under it; the facts as tiles with the worn gear under them, the items as
    -- a grid of icons, professions, mail and IDs as rows with an icon
    HEAD_ICON = 20, TILE_COLS = 3, TILE_W = 194, TILE_H = 46, TILE_GAP = 6, TILE_ICON = 28, TILE_X = 6, TILE_TEXT_X = 42, TILE_LABEL_Y = 7, TILE_VALUE_Y = -7,
    TILES = 15, WORN = 28, WORN_GAP = 3,
    GRID = 34, GRID_GAP = 6, GRID_X = 4, GRID_ROWS = 6, LINE_ROWS = 8, LINE_H = 34, LINE_ICON = 26, LINE_X = 6, LINE_TEXT_X = 42, LINE_W = 420, LINE_RIGHT_W = 110,
    TAB_ICONS = { info = "Interface\\Icons\\INV_Misc_Note_01", items = "Interface\\Icons\\INV_Misc_Bag_08", profs = "Interface\\Icons\\Trade_BlackSmithing",
        mail = "Interface\\Icons\\INV_Letter_15", ids = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
        rep = "Interface\\Icons\\INV_Jewelry_Talisman_07", ah = "Interface\\Icons\\INV_Misc_Coin_02", coins = "Interface\\Icons\\INV_Misc_Coin_01" },
    FACT_ICONS = { level = "Interface\\Icons\\INV_Misc_Book_09", rest = "Interface\\Icons\\Spell_Nature_Sleep", il = "Interface\\Icons\\INV_Chest_Chain_05",
        gold = "Interface\\Icons\\INV_Misc_Coin_01", free = "Interface\\Icons\\INV_Misc_Bag_08", bank = "Interface\\Icons\\INV_Box_01",
        dur = "Interface\\Icons\\INV_Misc_ArmorKit_17", zone = "Interface\\Icons\\INV_Misc_Map_01", home = "Interface\\Icons\\INV_Misc_Rune_01",
        guild = "Interface\\Icons\\INV_BannerPVP_02", realm = "Interface\\Icons\\INV_Misc_GroupNeedMore", account = "Interface\\Icons\\INV_Misc_GroupLooking",
        last = "Interface\\Icons\\INV_Misc_PocketWatch_01" },
    -- the items: the icon, the name, how many, whose
    ITEM_ROWS = 14, ITEM_H = 24, ITEM_ICON = 20, SEARCH_W = 170, PICK_W = 136, COUNT_W = 200,
    PLACE_ICONS = { all = "Interface\\Icons\\INV_Misc_GroupLooking", bags = "Interface\\Icons\\INV_Misc_Bag_08", bank = "Interface\\Icons\\INV_Box_01",
        mail = "Interface\\Icons\\INV_Letter_15", ah = "Interface\\Icons\\INV_Misc_Coin_02", worn = "Interface\\Icons\\INV_Chest_Chain_05" },
    ITEM_COLS = { { "name", 30, 176 }, { "n", 208, 40, justify = "RIGHT" }, { "who", 258, 326 } },
    -- bags, bank, mail and all places as icons by the items' kind (F-414): rows of GRID wide icons as in a character's details, at least BAG_ROWS
    BAG_ROWS = 8, BAG_DIM = 0.45, BAG_K = 10000,
    -- the worn gear as a grid (F-410): a row per slot EQ_H high with its name EQ_LABEL_W wide, a column per character EQ_COL wide
    -- with the item's icon in its quality's frame and the item level on a dark plate; an empty slot is a dark square
    EQ_ROWS = 10, EQ_H = 32, EQ_ICON = 28, EQ_COL = 34, EQ_LABEL_W = 96, EQ_HEAD_ICON = 16, EQ_LVL_H = 11,
    EQ_EMPTY = { 0, 0, 0, 0.45 }, EQ_EDGE = { 0.25, 0.22, 0.18 }, EQ_PLATE = { 0, 0, 0, 0.7 },
    -- raid IDs and cooldowns: the instance INST_W wide
    INST_W = 140, COL_W = 74, REP_W = 210, REP_SUM_W = 60, REP_ROWS = 14, REP_H = 24, REP_ICON = 18,
    -- the standings 1 hated to 8 exalted
    REP_COLORS = { "|cffcc4a3a", "|cffcc4a3a", "|cffd98a4a", "|cffd8c860", "|cff5fbf5a", "|cff45c08a", "|cff4ab0d0", "|cffc08cf0" },
    LOCK_ROWS = 5, LOCK_H = 30, CD_ROWS = 6, CD_H = 20,
    CD_COLS = { { "who", 6, 160 }, { "what", 172, 190 }, { "when", 368, 216 } },
    -- the accounts (F-305): one row per account or request
    ACC_ROWS = 12, ACC_H = 24,
    ACC_COLS = { { "name", 6, 170 }, { "n", 182, 70, justify = "RIGHT" }, { "gold", 258, 80, justify = "RIGHT" },
        { "via", 354, 120 }, { "at", 480, 104 } },
    LINK_W = 460, LINK_H = 340, LINK_TEXT_Y = -32, LINK_TEXT_H = 58, LINK_BOX_Y = -96, LINK_BOX_H = 150,
    LINK_NOTE_Y = 44, LINK_NOTE_H = 40, LINK_LINE_H = 196, LINK_BUTTON_Y = 12, LINK_BUTTON_W = 110,
    COIN = 12,                                     -- the coins after an amount (T.RUNTIMER.COINS)
    REST = "|cff5f9be8",                           -- the rested experience, as the client's bar
    CRESTS = { A = "|TInterface\\TargetingFrame\\UI-PVP-Alliance:14:14:0:0:64:64:0:40:0:40|t",
        H = "|TInterface\\TargetingFrame\\UI-PVP-Horde:14:14:0:0:64:64:0:40:0:40|t" },
    MARKS = { lock = own("mark_lock"), ready = own("mark_ready"), mail = own("mark_mail") },
}

-- the own auras (F-393, the module Auras): the displays on the screen (text sizes as shares of the icon's or bar's height) and the page
T.AURAS = {
    FONT_MIN = 6, TIME = 0.42, COUNT = 0.36, BAR_TEXT = 0.52, BAR_COUNT = 0.5, PAD = 4, TIME_W = 2.2, PUSH = 8, ROOM = 60, CHECK = 1, SOUND_MAX = 40,
    LEVEL = 20, COVER = 30, GLOW = 0.12, PULSE = 0.6, ENTER = 0.25, ZOOM_FROM = 1.7, SHADOW = { none = 0, soft = 1, strong = 2 },
    OUTLINE = { none = "", thin = "OUTLINE", thick = "THICKOUTLINE" }, EDGE = { 0.89, 0.72, 0.34, 0.9 },
    GLOW_TEX = "Interface\\Buttons\\ButtonHilight-Square",
    BARS = { classic = "Interface\\TargetingFrame\\UI-StatusBar", flat = "Interface\\Buttons\\WHITE8X8",
        smooth = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill", relief = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar",
        raid = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", raidlow = "Interface\\RaidFrame\\Raid-Bar-Resource-Fill" },
    COLOR = { buff = "408ce6", debuff = "cc4033", cd = "d9a633", boss = "c0451f", item = "7a5cc0", weapon = "3f9e8f", cast = "d98a1f",
        power = "3f9a50", combo = "e0b030", swing = "b8b8b8", gcd = "e8e0c0", totem = "3a78c8", spell = "d9a633", state = "c0a060", list = "408ce6" }, TEXT = 0.8,
    -- F-405: the power of a unit by the client's number (mana, rage, focus, energy); the width of a value in letters' heights; what stands on a bar
    POWER = { [0] = "3f6fe0", [1] = "c8342c", [2] = "d08038", [3] = "e0c838" }, VALUE_W = { percent = 2.6, number = 3.2, both = 6.4 }, SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark",
    RANGE = { 1, 0.25, 0.2 }, POOR = { 0.35, 0.5, 1 }, TYPED_MIN = 2, TYPED_STYLE = 3, TYPED_PATTERN = { 0.2, 0.6, 1 }, SLIDE = 40, UNITS = { { 60, "m" }, { 3600, "h" }, { 86400, "d" } },
    MOVE = { SCALE = 1.15, BOB = 8, WOBBLE = 10, BLINK = 0.25 }, SNAP = 6,
    SAMPLE = { percent = "73 %", number = "4210", both = "4210 (73 %)" },
    PROC = { ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook", ROWS = 6, COLS = 5, FRAMES = 30, TIME = 1, OUT = 0.2 },
    -- the page: the list of auras, the inset with an aura's fields or the spells to choose from
    CROP = 0.07, ROWS = 11, ROW_H = 34, ICON = 24, ICON_X = 5, TEXT_X = 36, INDENT = 14, LINE1_Y = 7, LINE2_Y = -8, EYE = 16, FOLD = 14, SEARCH_W = 160,
    PLUS = "Interface\\Buttons\\UI-PlusButton-Up", MINUS = "Interface\\Buttons\\UI-MinusButton-Up", EYE_ICON = own("aura_eye").file,
    INSET_X = 306, INSET_PAD = 10, HEAD_ICON = 28, TABS_Y = 46, TABS_GAP = 3, FIELDS_Y = 72, FIELDS_BOTTOM = 54, FIELD_ROW = 23, LABEL_W = 92, FIELD_W = 168, PLACE_W = 81, SEEN = 25, SEEN_H = 14,
    SHARE_W = 460, SHARE_H = 300, GROUP_ICON = "Interface\\Icons\\INV_Misc_Bag_08",
    SWATCH = 18, SWATCH_ROOM = 24, HEAD_GAP = 8, SPELL_ROWS = 12, SPELL_H = 24, SPELL_ICON = 18, FROM_W = 90,
    BOSS_ICON = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
}

-- the soft-reserve import window (F-108)
T.SRIMPORT = {
    W = 560, H = 614,
    DATE_Y = -32, BOX_Y = -50, BOX_H = 84, PREVIEW_Y = -140, TEXT_H = 26,
    -- nothing to preview: two lines of help, the box over the empty room, the preview line (an error) under it
    EMPTY_BOX_Y = -64, EMPTY_BOX_H = 448, EMPTY_PREVIEW_Y = -518,
    -- the grip: the smallest and largest size, LIST_BOTTOM free under the list
    MIN_W = 560, MIN_H = 454, MAX_W = 1000, MAX_H = 1100, LIST_BOTTOM = 70,
    MISS_Y = -172, MISS_H = 64, MISS_PAD = 8, MISS_TITLE_Y = -8, MISS_NAMES_Y = -32, MISS_BUTTON_Y = -5,
    HEAD_Y = -244, LIST_Y = -262, ROWS = 7, ROW_H = 40,
    NAME_X = 8, NAME_Y = -5, STATUS_Y = -21, STATUS_W = 232, SUGGEST_MAX_W = 120, SUGGEST_Y = -19,
    ANNOUNCE_X = 140, ANNOUNCE_Y = -10,            -- "Ansagen" on the hard-reserve row
    ICON = 28, ICON_GAP = 4, ICON_X = 248, ICONS = 8, ICON_Y = -6,
    RESULT_Y = 38, BUTTON_Y = 10,
    HARD = { 0.8, 0.22, 0.18, 0.9 },             -- the frame of the hard-reserve row
}

-- the SR window (F-309, UI/SoftResWindow.lua)
T.SRROUND = {
    W = 680, H = 560, STATE_Y = -30, TEXT_H = 26,
    LEFT_W = 200, SEARCH_Y = -58, CAT_Y = -86, CAT_ROWS = 18, CAT_ROW_H = 22, CAT_PAD = 8,
    DIM = { 1, 0.7, 0.35 },   -- a row's alpha with the class filter: for the class, its lighter armour, not for it (F-389)
    FOLD = 16, FOLD_STEP = 20, PLUS = "Interface\\Buttons\\UI-PlusButton-Up", MINUS = "Interface\\Buttons\\UI-MinusButton-Up",   -- a set token's pieces (F-387)
    ITEM_X = 220, ITEM_Y = -86, FILTER_Y = -58, ITEM_ROWS = 12, ITEM_ROW_H = 34, ICON = 26, ICON_X = 4, NAME_X = 36, WHO_Y = -18,
    ACT_W = 104, BACK_W = 64, RESULT_Y = 38, BUTTON_Y = 10, HINT_LINE_Y = 14,
    LIST_BOTTOM = 72, PICK_BOTTOM = 50, XPICK_BOTTOM = 60, MIN_W = 560, MIN_H = 360, MAX_W = 1400, MAX_H = 1100,   -- the grip sizes it within these
    START_W = 380, START_H = 360, ROWS_Y = -40, ROW_H = 30, LABEL_W = 170, FIELD_X = 190, FIELD_W = 150,
    PICK_W = 640, PICK_H = 520, PICK_ROWS = 17, PICK_ITEM_ROWS = 12, HR_W = 80,   -- the window "Hard-Reserves wählen"
    -- the buttons and framed links (user 2026-12-16) at least BUTTON_MIN wide; "Raider" RAIDERS_DY over the state line
    BUTTON_MIN = 90, RAIDERS_DY = 5,
    MINI_W = 250,   -- the bar it folds to (F-323)
    GIVE_W = 400, GIVE_OTHERS = 8,   -- the menu "Übergeben...": at most so many who may but cannot
    -- the window "Eigene Items" (F-311): the box for a link or an id
    XPICK_W = 440, XPICK_H = 470, ADD_Y = -34, ADD_BOX = 260, HINT_Y = -62, XLIST_Y = -86, XPICK_ROWS = 9, REMOVE_W = 80,
}

-- the window "SRs nach dem Schließen geändert" (F-360): INFO_* the sentence on top, the rows with the class icon, two lines, the two actions
T.SRCHANGES = {
    W = 640, H = 330, Y = 160, INFO_Y = -32, INFO_H = 30, LIST_Y = -68, ROWS = 6, ROW_H = 40,
    ICON = 26, ICON_X = 4, TEXT_X = 38, TEXT_W = 350, NAME_Y = -4, WHAT_Y = -21, BUTTON_MIN = 90,
}

-- the window "Gewichte" (F-230, Amisia_Gear/Gear/WeightsFrame.lua) (F-239)
T.TEMPLATES = {
    PASTE_W = 480, PASTE_H = 560, HINT_Y = -30, HINT_H = 30, BOX_Y = -64, BOX_H = 130,
    PREVIEW_Y = -204, PREVIEW_H = 310, PREVIEW_LINES = 24, BUTTON_Y = 12, BUTTON_W = 110,
    PREVIEW_LINE_H = 13, MAX_W = 900, MAX_H = 1000,   -- the grip
}

-- PASTE_*: the window "Gewichte einfügen" / "kopieren": the hint, the text, the preview, the buttons.
T.WEIGHTS = {
    W = 440, H = 580,
    INFO_Y = -32, SET_Y = -54, ACT_Y = -80, KIND_Y = -106, LIST_Y = -132, ROWS = 15, ROW_H = 22,
    LABEL_X = 8, LABEL_W = 260, BOX_W = 70, BOX_X = 6, NAME_W = 200, SET_MAX_W = 200,
    HELP_Y = 40, RESULT_Y = 12, TEXT_H = 26,
    MIN_W = 440, MIN_H = 360, MAX_W = 800, MAX_H = 1000, LIST_BOTTOM = 72,   -- the grip; under the list
    PASTE_W = 460, PASTE_H = 350, HINT_Y = -30, HINT_H = 28, BOX_Y = -62, BOX_H = 120, PREVIEW_Y = -190, PREVIEW_H = 92,
    BUTTON_Y = 12, BUTTON_W = 110,
}

-- an overview card
T.CARD = { PAD = 10, TITLE_Y = 8, LINE1_Y = 28, LINE2_Y = 48, BUTTON_Y = 8,
    HOVER_ALPHA = 0.05 }   -- the card under the mouse lights up faintly (a click runs its first action, D-67)
-- the card "Upgrades: <Slot>" beside the character window (F-125)
T.SLOTCARD = { W = 300, PAD = 10, TITLE_H = 24, ROWS = 5, ROW_H = 34, ICON = 26, TEXT_X = 34, GAIN_W = 56,
    GAP = 6, CLOSE = 20, OFFSET_X = 4, ENCH_H = 18 }
-- the empty state of a page: a short title
T.EMPTY = { W = 420, H = 120, ICON = 56, ALPHA = 0.35, TITLE_GAP = 10, TEXT_GAP = 6, BUTTON_GAP = 10 }
-- the shared popup menu and the picker's panel
-- an item's icon in front of its name in a line of text (W.ItemIcon), without its frame
T.ITEM_ICON = "|T%s:15:15:0:0:64:64:5:59:5:59|t "
T.MENU = { W = 182, MAX_W = 440, ROW_W = 170, ROW_H = 20, PAD = 6, LABEL_W = 160, GROUND_X = 10, GROUND_Y = 3, ALPHA = 0.925 }
T.LINEUP_MORE_W = 210   -- the menu "Mehr" of the page Aufstellung (F-161)
-- dragging a name in the planner of Aufstellung (F-207)
T.LINEUP_DRAG = { EDGE = 2, FILL_ALPHA = 0.18, GHOST_H = 34, GHOST_MIN = 90, GHOST_MAX = 220, PAD = 6, PAD_Y = 4,
    SHADE = 0.85, OFFSET_X = 16, OFFSET_Y = -8 }
-- the buffs of the lineup (F-224): three blocks under the planner's groups in place of the lists
T.LINEUP_BUFFS = { W = 184, GAP = 18, ROWS = 6, ROW_H = 18, ICON = 14, ICON_X = 4, NAME_X = 22, STATE_GAP = 6,
    STATE_X = 4, LINE_GAP = 4, NOTE_W = 170, HAVE = "|cffffffff", TALENT = "|cffffd100" }
T.PICKER = { ROWS = 8, ROW_H = 20, MIN_W = 180, FILTER_Y = 6, LIST_Y = 30, ARROW_ROOM = 26 }
-- the talent calculator (Pages/Talents.lua) in the look of the game's classic three-tree talent window
T.TALENT = {
    RESET = 14,           -- the red reset X at the head's top right, shown while the mouse is on the head
    RESET_X = 5,          -- its distance from the tree's top right corner
    CROP = 0.07,          -- a talent's icon is cropped CROP..1-CROP
    FRAME = 1,            -- the square frame around the icon
    GLOW = { 0.6, 0.35, 0.15 },  -- a maxed talent's soft glow: alpha of the rings 1, 2, 3 px outside its frame
    PLATE_ALPHA = 0.75,   -- the dark plate under the rank text
    DIM = 0.5,            -- an unreachable talent's icon: desaturated and this bright
    -- the frame per state: unreachable grey-brown, reachable the classic gold-brown, partly learned green, maxed bright gold (with the glow)
    FRAME_COLOR = { locked = { 0.36, 0.33, 0.28 }, free = { 0.66, 0.53, 0.3 }, partial = { 0.3, 0.85, 0.3 },
                    maxed = { 1, 0.82, 0 } },
    -- the rank text per state: grey, white, green, gold
    RANK_COLOR = { locked = { 0.5, 0.5, 0.5 }, free = { 1, 1, 1 }, partial = { 0.25, 1, 0.25 }, maxed = { 1, 0.82, 0 } },
    LINE_COLOR = { met = { 1, 0.82, 0, 0.9 }, unmet = { 0.3, 0.28, 0.25, 0.9 } },
    -- a tree (D-76): a thin gold-brown frame
    TREE_EDGE = { 0.55, 0.42, 0.2, 1 },
    TREE_GROUND = { 0.03, 0.03, 0.04, 0.9 },
    BG_ALPHA = 0.6,
    -- the line over the trees: "Stufe: 60 · Verfügbar
    STAT_FONT = "GameFontNormal",
    -- the side bar's action marks of the page (D-75, D-76): client marks only, no spell or item icons
    MARKS = {
        live = { file = "Interface\\GossipFrame\\TrainerGossipIcon" },
        reset = { file = "Interface\\GossipFrame\\UnlearnGossipIcon" },
        import = { file = "Interface\\Buttons\\UI-GuildButton-OfficerNote-Up" },
        export = { file = "Interface\\Buttons\\UI-GuildButton-PublicNote-Up" },
    },
    -- the page in the main window: 3 x 198 + 2 x 4 = the page width
    PAGE = {
        TREE_W = 198, TREE_GAP = 4, TREE_H = 398,
        HEAD_H = 42,          -- the head of a tree: the name, the points under it (mouse area for the reset)
        NAME_Y = 7,           -- the name's top below the tree's top
        PTS_GAP = 2,          -- between the name and the points
        NAME_FONT = "GameFontNormalLarge",      -- the tree name: large, gold
        PTS_FONT = "GameFontHighlightSmall",    -- "N Punkte": small, white
        RANK_FONT = "NumberFontNormalSmall",    -- the rank on its plate
        ICON = 34,            -- a talent's icon
        PITCH = 46,           -- button to button, across and down: 10 px between two buttons
        GRID_TOP = 46,        -- the first row's top below the tree's top (under the head)
        PLATE_W = 24, PLATE_H = 12,  -- the dark plate under the rank text
        PLATE_X = 3, PLATE_Y = -3,   -- its lower right corner from the button's: over the icon's lower right edge
        LINE = 3,             -- a prerequisite line's thickness
        ARROW = 10,           -- the arrow head at the line's end, in the gap before the talent
        MARGIN = 8,           -- at least this from a tree's edge to the outside of its outer buttons
        LIVE_W = 262,         -- the line "Im Spiel: ..." under the trees (the message takes the rest)
        HINT_W = 160,         -- "Linksklick + · Rechtsklick -" at the bottom row's right end
    },
    -- the window "Talentrechner": 3 x 270 + 2 x 6 = 822 wide
    BIG = {
        TREE_W = 270, TREE_GAP = 6, TREE_H = 488,
        HEAD_H = 48, NAME_Y = 8, PTS_GAP = 3,
        NAME_FONT = "GameFontNormalLarge",
        PTS_FONT = "GameFontHighlight",
        RANK_FONT = "NumberFontNormal",
        ICON = 44, PITCH = 62, GRID_TOP = 52,
        PLATE_W = 30, PLATE_H = 15, PLATE_X = 3, PLATE_Y = -3,
        LINE = 4, ARROW = 12,
        MARGIN = 14,
        LIVE_W = 360,
    },
    -- the window around the BIG view: the view starts TOP below the window's top
    WINDOW = { TOP = 32, BOTTOM = 12, SCALE_STEP = 5 },
}


-- The loot table (F-417): a row per character ROW_H high, the slots' columns from FIRST_X on, as wide as the window allows (COL_MAX at most), an icon ICON wide with
-- the item level on a plate and the count's badge; LINE_COLS the listed items of an opened character
T.LOOTGRID = {
    SEARCH_W = 130, PICK_W = 160, CLASS_W = 120, ROWS = 11, ROW_H = 28, ICON = 24, COL_MAX = 44, FIRST_X = 174, SIGN = 12, SIGN_X = 3,
    COLS = { { "name", 18, 96 }, { "n", 116, 24, justify = "RIGHT" }, { "avg", 142, 28, justify = "RIGHT" } },
    LINE_COLS = { { "iSlot", 24, 86 }, { "iName", 114, 216 }, { "iLvl", 332, 26, justify = "RIGHT" }, { "iKind", 366, 24 }, { "iSrc", 394, 134 }, { "iWhen", 534, 54 } },
    PLATE_H = 11, BADGE_W = 9, TIP_ROWS = 8, HEAD_ICON = 18, HEAD_ALPHA = 0.75,
    EMPTY = { 0, 0, 0, 0.45 }, EDGE = { 0.25, 0.22, 0.18 }, PLATE = { 0, 0, 0, 0.75 },
    QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark", PLUS = "Interface\\Buttons\\UI-PlusButton-Up", MINUS = "Interface\\Buttons\\UI-MinusButton-Up",
    -- the character frame's own slot art; it has none for the cloak and none for what nobody wears
    HEAD_ART = {
        HEAD = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Head", NECK = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Neck",
        SHOULDER = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shoulder", BACK = "Interface\\Icons\\INV_Misc_Cape_02",
        CHEST = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest", WRIST = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Wrists",
        HANDS = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Hands", WAIST = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Waist",
        LEGS = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Legs", FEET = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Feet",
        FINGER = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger", TRINKET = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket",
        MAINHAND = "Interface\\PaperDoll\\UI-PaperDoll-Slot-MainHand", OFFHAND = "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand",
        RANGED = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Ranged", OTHER = "Interface\\Icons\\INV_Misc_Bag_08",
    },
}

-- the page "Ausrüstungsplaner" (F-149, D-77, D-71)
T.PLANNER = {
    LEFT_RATIO = 0.4, LEFT_MIN = 240, LEFT_MAX = 520,
    GAP = 8, PAD = 8, DOLL_Y = 30,
    SHADE = { 0, 0, 0, 0.45 },            -- over the race's background
    GROUND = { 0.03, 0.045, 0.03, 0.95 },  -- the panel's ground without the background (and under it)
    -- the client's dressing room background
    BG = { PATH = "Interface\\DressUpFrame\\DressUpBackground-", RACES = { "NightElf", "Human", "Dwarf", "Gnome", "Orc", "Tauren",
        "Troll", "Scourge" }, W = { 256, 62 }, H = { 255, 128 },
        COORDS = { { 0, 1, 0, 255 / 256 }, { 0, 62 / 64, 0, 255 / 256 }, { 0, 1, 0, 1 }, { 0, 62 / 64, 0, 1 } } },
    SPEC_W = 124, WHO_GAP = 6,
    OFF_ALPHA = 0.5,   -- Ziele and Wunschliste while the page plans another class (F-257)
    -- the small arrow after the name (F-257)
    WHO_ARROW = "common-dropdown-a-button-shadowless", WHO_ARROW_OLD = "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up",
    WHO_ARROW_SIZE = 8,
    -- the doll (UI/GearDoll.lua buildDoll)
    DOLL = {
        DOLL_W = 224, SLOT = 38, SLOT_GAP = 4, SLOT_INSET = 2, DOT = 10,
        -- the slot's thin rounded ring and the rounded mask of its icon (Amisia's own, D-81 Nachtrag)
        SLOT_RING = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\slot_ring",
        SLOT_MASK = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\slot_mask",
        MODEL_GAP = 20,       -- the enchant square and 4 px between a slot column and the model
        MODEL_H = 332,        -- 8 slots and their gaps
        MODEL_SHADE = 0.2,    -- the inset's ground under the model
        WEAPON_GAP = 22,      -- the weapons' enchant squares (ENCH + ENCH_GAP) and 6 px
        BOTTOM_GAP = 8,       -- between two weapons
        ROTATE = 0.012, ZOOM_STEP = 0.1, ZOOM_MAX = 0.8,
        LEFT = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "SHIRT", "TABARD", "WRIST" },
        RIGHT = { "HANDS", "WAIST", "LEGS", "FEET", "FINGER1", "FINGER2", "TRINKET1", "TRINKET2" },
        BOTTOM_ROW = { "MAINHAND", "OFFHAND", "RANGED" },
    },
    -- under the doll (D-80): the switch Ziele | Angelegt | Wunsch centred SWITCH_GAP under the weapons
    SWITCH_GAP = 4, SCORE_BAR_H = 3, MARK_W = 2,
    TEMPLATE_MENU_W = 300,   -- the menu "Vorlagen" (F-239): wide enough for "WoWSims Forever: <set>"
    SCORE_BAR = { 0.31, 0.82, 0.42, 0.9 }, SCORE_BAR_BG = { 0, 0, 0, 0.5 },
    DOWN_COLOR = { 0.88, 0.34, 0.29 },   -- a stat that falls (T.RED as a colour)
    -- the tab Ziele (D-80): "4/17 Ziele" over the bar of 17 parts (PROG_W wide, BAR_H high) in the second row, the filters right of it
    PROG_W = 78, BAR_H = 3, BAR_PART_GAP = 1,
    -- the line "Deine Wahl" over the suggestions: the red X (T.RESET) and "Übernehmen" at its right end
    ENCH = 14, ENCH_GAP = 2, ENCH_EDGE = { 0.45, 0.38, 0.25 }, ENCH_OPEN = { 1, 1, 1 },
    RESET_W = 110,
    LEVEL_W = 30,         -- "Stufe [1] - [33]": the two boxes
    ROW_H = 52, ROW_ICON = 34, ROW_EDGE = 1, ICON_X = 6, TEXT_X = 48, NAME_Y = -9, SUB_Y = -29,
    GAIN_W = 52, SRC = 18, STAR = 16, END = 6,
    MIN_ROWS = 4,
    RANK_N = 40,          -- the suggestions of a slot at most (the slot's ranking)
    -- the row over the list (F-257, D-190) (F-252)
    SLOTS_ICON = 20, SLOTS_MIN = 12, SLOTS_GAP = 2, SLOTS_DIM = 0.55, ALL_N = 3,
    QUEST_MARK = "|cffffd100!|r",          -- after the name of a quest reward
    STAR_OFF = { 0.42, 0.42, 0.42 },       -- the star of an item not on the wish list
    STAR_ATLAS = "auctionhouse-icon-favorite", STAR_FILE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
    WARN = { file = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew" }, WARN_SIZE = 18,
    -- the source switches of the gear page in the menu "Quellen", in this order
    SOURCES = { "X", "D", "Q", "C", "V", "P", "W", "A" },
    -- the symbol of a source's kind (the gear data's letters) (D-75)
    SRC_ICONS = {
        X = { atlas = "Raid" }, D = { atlas = "Dungeon" }, Q = { file = "Interface\\GossipFrame\\AvailableQuestIcon" },
        C = { file = "Interface\\Minimap\\Tracking\\Profession" }, V = { file = "Interface\\GossipFrame\\VendorGossipIcon" },
        A = { file = "Interface\\Minimap\\Tracking\\Auctioneer" }, P = { file = "Interface\\GossipFrame\\BattleMasterGossipIcon" },
        R = { file = "Interface\\GossipFrame\\TabardGossipIcon" }, W = { file = "Interface\\Minimap\\Tracking\\None" },
    },
    ICON_COORDS = { 0.07, 0.93, 0.07, 0.93 },   -- a profession's icon without its frame
    -- an item's quality colour on its slot's frame (the client's item quality colours)
    QUALITY = T.QUALITY_RGB,
    -- the state colours: worn green, in bag or bank yellow, still to get grey, no target dark
    STATE_COLOR = { done = { 0.31, 0.82, 0.42 }, bag = { 1, 0.82, 0.2 }, todo = { 0.5, 0.48, 0.55 }, none = { 0.16, 0.14, 0.18 } },
    -- the empty slot art of the character frame, when the client's GetInventorySlotInfo does not say
    SLOT_ART = {
        HEAD = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Head", NECK = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Neck",
        SHOULDER = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shoulder", BACK = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest",
        CHEST = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest", WRIST = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Wrists",
        HANDS = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Hands", WAIST = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Waist",
        LEGS = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Legs", FEET = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Feet",
        FINGER1 = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger", FINGER2 = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger",
        TRINKET1 = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket", TRINKET2 = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket",
        MAINHAND = "Interface\\PaperDoll\\UI-PaperDoll-Slot-MainHand", OFFHAND = "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand",
        RANGED = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Ranged",
        -- the shirt and the tabard: only on the planner's doll
        SHIRT = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shirt", TABARD = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Tabard",
    },
    -- the client's slot names for GetInventorySlotInfo
    SLOT_NAME = { HEAD = "HEADSLOT", NECK = "NECKSLOT", SHOULDER = "SHOULDERSLOT", BACK = "BACKSLOT", CHEST = "CHESTSLOT",
        WRIST = "WRISTSLOT", HANDS = "HANDSSLOT", WAIST = "WAISTSLOT", LEGS = "LEGSSLOT", FEET = "FEETSLOT",
        FINGER1 = "FINGER0SLOT", FINGER2 = "FINGER1SLOT", TRINKET1 = "TRINKET0SLOT", TRINKET2 = "TRINKET1SLOT",
        MAINHAND = "MAINHANDSLOT", OFFHAND = "SECONDARYHANDSLOT", RANGED = "RANGEDSLOT", SHIRT = "SHIRTSLOT", TABARD = "TABARDSLOT" },

    -- the side bar's marks: the catalog's categories (Gear/Catalog.lua) with the client's marks
    MARKS = { "sim", "raid", "dungeon", "pvp", "craft", "world", "rep" },
    MARK_ICONS = {
        sim = { atlas = "auctionhouse-icon-favorite" },
        raid = { atlas = "Raid" }, dungeon = { atlas = "Dungeon" }, pvp = { file = "Interface\\GossipFrame\\BattleMasterGossipIcon" },
        craft = { file = "Interface\\Minimap\\Tracking\\Profession" }, world = { file = "Interface\\Minimap\\Tracking\\FlightMaster" },
        rep = { file = "Interface\\GossipFrame\\TabardGossipIcon" },
    },
}

-- the setup assistant (UI/Setup.lua, "Amisia einrichten"): one window, one step at a time
T.SETUP = {
    W = 560, H = 430,     -- the window (AmisiaSetupFrame)
    STEP_Y = 32,          -- the step line ("Schritt 2 von 6") below the window's top, under the title bar
    TITLE_Y = 50,         -- the step's title (gold) below the window's top
    BODY_Y = 76,          -- a step's content starts this far below the window's top
    LINE_H = 14,          -- one line of a wrapped explanation (T.FONT.text)
    ROW_H = 26,           -- a row of one setting: its label, then the controls
    ROW_GAP = 4,          -- between two parts of a step
    LABEL_W = 180,        -- the label column; the controls start LABEL_GAP after it
    LABEL_GAP = 8,
    PICK_W = 170,         -- the name pickers of step 1
    BOTTOM = 14,          -- the button row from the window's bottom edge
    STATUS_GAP = 6,       -- the status line above the button row
    NAV_W = 90,           -- the red buttons Zurück, Überspringen, Weiter, Fertig (at least; FitChip)
    CHANGE_W = 70,        -- "Ändern" on a line of the summary
    RULE_ROWS = 5,        -- loot rules listed in step 5 (then "+N weitere")
    -- the one-time offer at the first open of the main window (AmisiaSetupOffer)
    OFFER_W = 420, OFFER_H = 116, OFFER_TEXT_Y = 34,
}

-- the raid sign-up window
T.SIGNUP = {
    W = 400, H = 202,     -- the window; H without the other characters and the calendar hint
    PICK_Y = 34,          -- the date picker below the window's top, under the title bar
    STATE_Y = 62,         -- "Deine Anmeldung: ..." (T.FONT.body)
    ROLE_Y = 88,          -- the row "Rolle" with the chips T, H, N, F
    NOTE_Y = 116,         -- the row "Notiz" with the field (40 characters)
    HINT_Y = 142,         -- "Für die Gilde lesbar." under the note
    GAP = 10,             -- between the note hint, the other characters, the calendar hint and the buttons
    LINE_GAP = 4,         -- between the note hint and the other characters
    LABEL_W = 70,         -- the labels "Rolle" and "Notiz"; the controls start LABEL_GAP after them
    LABEL_GAP = 8,
    CAL_W = 130,          -- "Warum?" beside the calendar hint (the room the hint leaves it)
    BUTTON_W = 100,       -- Anmelden, Vorläufig, Abmelden (at least; FitChip)
    BOTTOM = 14,          -- the button row from the window's bottom edge
    LINE_H = 14,          -- one line of a hint (T.FONT.hint)
}

-- the raid calendar window (UI/RaidCalendar.lua, "Raid-Kalender", AmisiaRaidCalendarFrame, part I), in the profession window's look (2.25.1)
T.RAIDCAL = {
    W = 760, H = 500,     -- the window
    TOP = 32,             -- the insets below the window's top, under the title bar
    INSET_BOTTOM = 44,    -- the insets end this far above the window's bottom: BOTTOM + BUTTON_H + 8
    INNER = 6,            -- the date list inside its inset
    -- the dates (left inset): the list is DATES_W - 2 x INNER - SCROLL_ROOM wide
    DATES_W = 232,
    DATE_ROW_H = 40,      -- a date: day and time on the first line, the title under it
    DATE_ROWS = 10,
    DATE_X = 8,           -- the date's texts from the row's left and right edge
    DAY_Y = 5,            -- the first line below the row's top (T.FONT.title: "Do 10.09.")
    TIME_GAP = 6,         -- between the day and the time (T.FONT.body)
    TITLE_Y = 23,         -- the title below the row's top (T.FONT.text)
    BADGE_H = 14,         -- the own state's badge at the first line's right end
    BADGE_PAD = 5,        -- its text from its edges
    BADGE_ALPHA = 0.22,   -- its ground: the state's colour this strong
    -- the participants (right inset, RIGHT_X from the window's left, RIGHT_W wide)
    RIGHT_X = 258,        -- 18 + 232 + 8 (the gap between the two insets)
    RIGHT_W = 484,
    PAD = 8,              -- the head, the column heads and the list from the inset's edges
    ICON = 36,            -- the event's icon at the head's top left
    TITLE_X = 52,         -- the title and the date line from the inset's left edge (PAD + ICON + 8)
    HEAD_Y = 8,           -- the title (T.FONT.big, gold) below the inset's top
    WHEN_Y = 30,          -- the date line (T.FONT.text)
    ROLES_Y = 52,         -- the role badges below the inset's top
    ROLE_ICON = 16,       -- a role badge's icon; its count and word follow ROLE_TEXT_GAP after it
    ROLE_TEXT_GAP = 4,
    ROLE_GAP = 16,        -- between two role badges
    TOTALS_Y = 74,        -- the totals per status (T.FONT.text)
    COLHEAD_Y = 94,       -- the column heads (T.LAYOUT.COLHEAD_H high)
    LIST_Y = 112,         -- the participant list
    ROW_H = 20,           -- a participant or a group's section bar
    ROWS = 15,            -- 112 + 15 x 20 = 412 of the inset's 424
    LIST_W = 456,         -- RIGHT_W - 2 x PAD - SCROLL_ROOM
    CELL_ICON = 14,       -- the role icon and the class icon in a row
    -- the participant columns { key, x, width
    COLS = { { "r", 4, 36 }, { "class", 44, 14 }, { "name", 62, 142 }, { "level", 206, 34, "RIGHT" },
             { "src", 250, 42 }, { "note", 298, 154 } },
    ROLE_LETTER_X = 21,   -- the role's letter after its icon (within the role column)
    EMPTY_Y = 40,         -- the empty state below the list's top
    BOTTOM = 14,          -- the button row from the window's bottom edge
    BUTTON_W = 110,       -- "Anmelden ..." / "Ändern ..." and "Zur Aufstellung" (at least; FitChip)
    -- the new event's form in the day's inset (F-217)
    FORM_LABEL_H = 14, FORM_GAP = 6, TIME_W = 60, DESC_H = 70, FORM_BUTTON_W = 90,
    DISCORD_H = 150,      -- the Discord text to copy
}

-- the page Feedback (F-130, UI/Pages/Feedback.lua)
T.FEEDBACK = {
    SEND_W = 100, RETRY_W = 70, ACTION_W = 90,
    EDIT_H = 112, COUNT_W = 60, META_H = 32, ERR_W = 120, GAP = 4, TITLE_H = 16,
    OUT_ROWS = 7, ROW_H = 20, IN_ROWS = 19,
    -- { key, x, width } of "Deine Meldungen": date, kind, the text's start, state, the button "Nochmal"
    OUT_COLS = { { "at", 6, 76 }, { "kind", 86, 54 }, { "text", 144, 266 }, { "state", 414, 100 } },
    RETRY_X = 516,
    -- the inbox (T.LAYOUT.SPLIT_LIST_W wide): kind, sender, date, the text's start
    IN_COLS = { { "kind", 6, 44 }, { "from", 52, 100 }, { "at", 154, 42 }, { "text", 198, 88 } },
}

-- The author's channels (D-108): the symbols in the main window's footer
T.LINKS = {
    { key = "twitch", name = "Twitch", url = "https://www.twitch.tv/mrvulo",
      icon = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\twitch" },
    { key = "discord", name = "Discord", url = "https://discord.gg/mxhvFBSXSf",
      icon = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\discord" },
}
T.LINK_TINT = { 0.78, 0.74, 0.62 }
-- the link window (W.ShowLink, AmisiaLinkFrame)
T.LINKWIN = { W = 380, H = 104, TEXT_Y = 34, BOX_Y = 58 }

-- the progress bar (W.ProgressBar, F-186)
T.PROGRESS = { W = 70, H = 14, CAP = 6, INSET = 2, COLOR = { 0.25, 0.42, 0.85, 0.85 }, BG = { 0, 0, 0, 0.5 } }
-- the scan rows of the tools page (F-186): the name column NAME_W wide
T.TOOLS = { NAME_W = 64 }

-- the question window (W.Confirm, AmisiaConfirmFrame) (F-231)
T.ORDERDLG = {
    W = 360, H = 244,
    TITLE_Y = 34,         -- the recipe line below the window's top
    ROW1_Y = 62, ROW_GAP = 28,   -- the first row of fields and the step between rows
    LABEL_W = 90,         -- the labels left of the fields
    COUNT_W = 80, MATS_W = 160, NOTE_W = 214,
    BUTTON_W = 110, BOTTOM = 14,
}

-- the window beside the merchant (UI/MerchantList.lua, F-368)
T.MERCHANT = {
    W = 330, GAP = 6,            -- its width, its distance from the merchant
    LIST_Y = 32, ROWS = 8, ROW_H = 34, ICON = 26, TEXT_X = 34, LINE1_Y = -4, LINE2_Y = -19,
    BUY_W = 96,                  -- the row's framed word
    FOOT_H = 38, ALL_W = 180, BOTTOM = 10,
}

-- the levelling window beside the profession window (UI/LevelWindow.lua, F-376): GAP after its outer tabs; FAR_X from the screen's middle without it
T.LEVELWIN = {
    W = 300, H = 220, GAP = 6, FAR_X = 420,
    BAR_Y = 32, NOW_Y = 54, ICON = 32, TEXT_X = 40, LINE = 13, SEC = 6, BOTTOM = 10,
    MATS = 6, MAT_H = 20, MAT_ICON = 16, MAT_SUB_Y = 17, MAT_SUB_H = 12, HAVE_W = 70, HOVER = 0.08, ACT_W = 170,
    AMOUNT_X = 50, AMOUNT_W = 110,   -- the amount to buy at the auction house (F-420): its field beside the word
    WAIT = 0.15, EVERY = 0.33, READ = 0.8, WATCH = 0.5, CAST_GAP = 1,   -- seconds (CAST_GAP: between two pieces of a series nothing is cast that long at most): before a refresh, between two, for the client's list of known recipes, between two looks at its overview
}

-- the window beside the auction house (UI/AuctionList.lua, F-369), rows as beside the merchant
T.AUCTION = { W = 350, ROWS = 10, BUY_W = 84, FOOT_H = 104, SUM_Y = 94, SAY_Y = 64, PROF_Y = 36, PROF_W = 240,   -- the sum, the way's result, the profession's button
    HINT = 8 }   -- HINT: seconds the word on the list of hits stands

T.CONFIRM = {
    W = 440, H = 140,     -- the window (H before the text is set)
    TEXT_Y = 34,          -- the text below the window's top, under the title bar
    LINE_H = 16,          -- one line of the text (T.FONT.body)
    GAP = 12,             -- between the text and the buttons
    BUTTON_W = 100,       -- the two buttons (at least; FitChip)
    BOTTOM = 14,          -- the button row from the window's bottom edge
}

-- the window "Plündermeister" (Raid/GroupLootWindow.lua, F-301, AmisiaGroupLootFrame)
T.GROUPLOOT = {
    W = 380, H = 412, X = -320,   -- the window, its centre from the screen's
    HEAD_Y = 34, CHECK_Y = 52, CHECK_W = 110,   -- the line over the qualities, their checkboxes
    STATUS_Y = 84,                -- "12 von 24 passen automatisch"
    LIST_Y = 106, ROWS = 12, ROW_H = 22, NAME_W = 130,
    BUTTON_W = 110, BOTTOM = 14,
    MIN_W = 380, MIN_H = 236, MAX_W = 800, MAX_H = 900, LIST_BOTTOM = 42,   -- the grip; under the list
}

-- the window "Neu in Amisia" (UI/WhatsNew.lua, F-236, AmisiaWhatsNewFrame)
T.NEWS = {
    W = 440,
    TEXT_Y = 34,          -- the text below the window's top, under the title bar
    LINES = 8, LINE_H = 14,
    GAP = 10,             -- between the text and the button row
    BUTTON_W = 100,       -- "Schließen" (at least; FitChip)
    BOTTOM = 14,
    MIN_W = 300, MAX_W = 900, MAX_H = 900,   -- the grip; not lower than at first
}

-- Atlases: the client's art Amisia may use (the style allow-list; the layout rules fail on any other)
T.ATLASES = {
    -- windows, insets, lists
    "Profession-Background-Overview", "Professions-background-summarylist", "common-insideframe",
    "Professions_Recipe_Active", "Professions_Recipe_Hover", "Professions-skillbar-bg", "Professions-skillbar-frame",
    -- the page list and the search results: the auction house's category bars (W.NavBar)
    "auctionhouse-nav-button", "auctionhouse-nav-button-select", "auctionhouse-nav-button-highlight",
    "auctionhouse-nav-button-secondary", "auctionhouse-nav-button-secondary-select",
    "auctionhouse-nav-button-secondary-highlight",
    -- fields, menus, buttons
    "common-search-border-left", "common-search-border-middle", "common-search-border-right",
    "common-dropdown-bg", "auctionhouse-ui-filter-redx",
    -- the head's settings icon (UIPanelIconDropdownButtonTemplate, Blizzard_SharedXML/Mainline, loaded on Forever)
    "questlog-icon-setting",
    "common-dropdown-a-button", "common-dropdown-a-button-hover", "common-dropdown-a-button-pressed",
    "common-dropdown-a-button-pressedhover", "common-dropdown-a-button-open", "common-dropdown-a-button-disabled",
    "common-dropdown-a-button-shadowless", "common-dropdown-a-button-hover-shadowless",
    "common-dropdown-a-button-pressed-shadowless", "common-dropdown-a-button-pressedhover-shadowless",
    "common-dropdown-a-button-open-shadowless", "common-dropdown-a-button-disabled-shadowless",
    -- the talent calculator (the client's talent window)
    "talents-arrow-head-yellow", "talents-arrow-head-gray",
    "talent-background-warrior", "talent-background-paladin", "talent-background-hunter", "talent-background-rogue",
    "talent-background-priest", "talent-background-shaman", "talent-background-mage", "talent-background-warlock",
    "talent-background-druid",
    -- the mark of an own pick in the window "Ausrüstungsziele" (the auction house's favourite star)
    "auctionhouse-icon-favorite",
    -- the map legend's quest giver mark, the dungeon and raid entrances (Gear/MapPlaces.lua)
    "QuestNormal", "Dungeon", "Raid",
    -- the quest log's dungeon and raid quest marks (F-179)
    "questlog-questtypeicon-dungeon", "questlog-questtypeicon-raid",
    -- the raid calendar window: the group finder's role icons
    "groupfinder-icon-role-large-tank", "groupfinder-icon-role-large-heal", "groupfinder-icon-role-large-dps",
    "groupfinder-icon-class-warrior", "groupfinder-icon-class-paladin", "groupfinder-icon-class-hunter",
    "groupfinder-icon-class-rogue", "groupfinder-icon-class-priest", "groupfinder-icon-class-shaman",
    "groupfinder-icon-class-mage", "groupfinder-icon-class-warlock", "groupfinder-icon-class-druid",
}
end)
