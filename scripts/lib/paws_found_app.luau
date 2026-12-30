--!nonstrict
-- Paws & Found: the phone app (used by paws_and_found.luau)
--
-- A tile on the phone's home screen (vise.gameui.phone) opens a screen drawn
-- with the game's own sprites (the VISE UI kit's drawing), so it needs neither
-- VISE's DX12 overlay nor any change to frame generation. The app is on the phone
-- itself: while it is open the phone in hand shows a render target of ours instead
-- of its own. When that isn't possible the app closes and says so.
-- The way a render target goes on the handset and comes off safely follows
-- phone-kit by dazacode (MIT, see licenses/phone-kit-MIT.txt).
--
-- host = {
--   ready() -> boolean          a character is loaded
--   label() -> string           the tile's name
--   model() -> table            what to show (see draw_* below)
--   act(action, index)          "take" (index), "gps", "quit", "range", "photo" (index)
--   opened()                    the app was just opened
--   log(string)
--   say(key)                    a line of text for the player
--   get(key), set(key, value)   saved settings
-- }

local Draw = require("paws_found_draw")
local Input = require("paws_found_input")

local App = {}

local ICON = "paws_found_ui/icon_dark.png"
local SHEET, SHEET_W, SHEET_H = "paws_found_ui/portraits_v2.png", 1280, 1664 -- 5 a row, 256 px each, then the stars
local STARS = 1536 -- where the stars are in the sheet
local PORTRAIT = {}
for i, n in {
    "labrador", "shepherd", "collie", "frenchie", "chihuahua",
    "poodle", "yorkie", "cat", "hen_white", "hen_red",
    "rooster_white", "rooster_red", "m_city", "m_day", "m_rural",
    "m_old", "f_city", "f_day", "f_rural", "f_old",
    "iguana", "rabbit", "raccoon", "gator", "croc",
    "tiger", "panther", "bear", "alien",
} do PORTRAIT[n] = i - 1 end

local W, H = 440, 440 * 1206 / 690 -- the shape of the phone's screen
local M = 20     -- side margin
local ROWS = 4   -- reviews on one page
local CARDS = 3  -- requests on one page
local COL = {
    screen = { 17, 20, 24, 1 }, card = { 28, 33, 39, 1 }, pick = { 41, 49, 58, 1 }, line = { 52, 60, 70, 1 },
    ink = { 236, 239, 242, 1 }, soft = { 148, 159, 171, 1 },
    gold = { 229, 165, 75, 1 }, green = { 98, 196, 142, 1 }, red = { 196, 74, 66, 1 },
}

-- The game's menu, script pad and front-end actions, and the gameplay ones, so
-- the phone and the character don't act on the app's buttons. Hashes from the
-- UI kit's ui_kit_game.luau (VISE, MIT).
local MENU_ACTIONS = {
    0x911CB09E, 0x0DC15ADD, 0x6319DB71, 0x4403F97F, 0xB1DA5574, 0x05CA7C52, 0xAD7FCC5B, 0x1AF81D9E,
    0xA65EBAB4, 0x65F9EC5B, 0x82A9B758, 0xDEB34313, 0x43DBF61F, 0x37933367, 0xC7B5340A, 0x308588E6,
    0x22A3B800, 0x156F7119, 0xFBD7B3E6, 0xA4DB0458, 0x6DB8C62F, 0xD596CFB0, 0x771D6E13, 0x7C0162C0,
    0xCBD5B26E, 0xE624C062, 0xE885EF16, 0x110AD1D2, 0x91E9231C, 0x17BEC168,
}
local PLAY_ACTIONS = {
    0x4CF871D0, 0x972F8D1E, 0xAC4BD4F1, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0x07CE1E61, 0xB2F377E8,
    0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x7DCA9C75, 0xB73BCA77, 0xF19BE385, 0xF6BB7378, 0x424BD2D2,
}

local host: any = nil
local open, tab, pick, confirm = false, 1, 1, false
local first = 1 -- the requests: first on the page
local row, top, reading = 1, 1, false -- the reviews: chosen, first on the page, one opened
local tile: number? = nil
local tile_try, tile_tries = 0.0, 0
local hold_block = 0.0 -- keeps the buttons off the phone just after closing
local spoke = false

local function phone(): any
    local g = (vise :: any).gameui
    return if type(g) == "table" and type(g.phone) == "table" then g.phone else nil
end

function App.phone_open(): boolean
    local p = phone()
    if not p then return false end
    local ok, v = pcall(p.is_open)
    return ok and v == true
end

function App.is_open(): boolean return open end
function App.has_tile(): boolean return tile ~= nil end

local function overlay(on: boolean)
    local p = phone()
    if p and tile and type(p.overlay_set) == "function" then
        pcall(p.overlay_set, tile, on, if on then "Paws & Found" else nil)
    end
end

function App.block()
    for _, h in MENU_ACTIONS do
        pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true)
        pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 2, h, true)
    end
    for _, h in PLAY_ACTIONS do
        pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true)
    end
end

function App.setup(h: any)
    host = h
    local at = host.get("inside_step")
    if type(at) == "string" then
        host.log("the game closed while the phone's screen was being swapped (" .. at .. ")")
        host.set("inside_step", false)
    end
end

-- The tile is added once the game's UI is up. The home screen shows it the next
-- time the phone is opened.
local function tick_tile(dt: number)
    if tile or tile_tries >= 12 then return end
    tile_try -= dt
    if tile_try > 0 then return end
    tile_try = 5
    local g, p = (vise :: any).gameui, phone()
    if not p or type(p.app_add) ~= "function" then return end
    local oka, up = pcall(g.available)
    if not oka or up ~= true or not host.ready() then return end
    tile_tries += 1
    local okp, key, why = pcall(g.picture_load, ICON, "paws_found_icon_dark")
    if not okp or type(key) ~= "string" then
        if tile_tries == 1 or tile_tries == 12 then host.log("app icon not loaded: " .. tostring(if okp then why else key)) end
        return
    end
    local ok, id, err = pcall(p.app_add, "paws_and_found", host.label(), key)
    if ok and type(id) == "number" then
        tile = id
        host.log("phone app registered")
    elseif tile_tries == 1 or tile_tries == 12 then
        host.log("phone app not registered: " .. tostring(if ok then err else id))
    end
end

---------------------------------------------------------------------------
-- Drawing. Positions are in the kit's units: the screen is 1080 high.
-- The game shows about 400 sprites a frame and each letter is one, so the
-- texts here stay short.
---------------------------------------------------------------------------

local call = vise.native.call
local now = 0.0

local function alive(h): boolean
    if type(h) ~= "string" or not vise.native.handle_valid(h) then return false end
    local ok, e = pcall(call, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and e == true
end

-- The phone the player holds.
local handset: any = nil
local handset_at = -10.0
local function find_handset(): any
    if handset and alive(handset) then return handset end
    handset = nil
    if now - handset_at < 0.3 then return nil end
    handset_at = now
    local okp, me = pcall(call, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not alive(me) then return nil end
    local okm, model = pcall(call, "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u64", me)
    if not okm then return nil end
    for _, hand in { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" } do
        local ok, h = pcall(call, hand, "h->h", me)
        if ok and alive(h) then
            local oke, em = pcall(call, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
            if oke and string.lower(tostring(em)) == string.lower(tostring(model)) then
                handset = h
                return h
            end
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- Inside: a render target of ours on the phone
---------------------------------------------------------------------------
local RT_W, RT_H, RT_FORMAT = 690, 1206, 28
local WARM = 3        -- frames drawn before the phone shows it
local SETTLE = 0.6    -- the game draws a little behind: free the target this long after it is off
local STEADY = 3.0    -- on the phone this long without trouble: not a risky moment any more
local OFF_MAX = 2.0   -- the swap back may never be reported if the phone is gone

local rt: any = nil      -- { id, ped's phone, original, attached, seen, draws, off_at, restored, free_at }
local failed = false     -- the phone's screen could not be used this time
local waited = 0.0       -- for the phone to reach the hand
local mark_left = 0.0    -- seconds until the crash mark is lifted

-- Only set around the risky moments (putting our screen on, taking it off), so
-- closing the game with the app open is not taken for a crash.
local function mark(step: any)
    if (host.get("inside_step") or false) ~= step then host.set("inside_step", step) end
end

local function screen_of(h): number
    local ok, id = pcall(call, "HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", h, 0)
    return if ok and type(id) == "number" then id else -1
end

local function put_screen(h, id: number): boolean
    return (pcall(call, "GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", h, 0, id))
end

local function inside_failed(why: string)
    host.log("the app can't go on the phone: " .. why)
    failed = true
end

-- Gives the phone its own screen back, then frees ours. Called every tick while
-- the app is not drawn inside; true once there is nothing left to free.
local function rt_off(): boolean
    if not rt then return true end
    if not rt.off_at then
        rt.off_at = now
        mark("taking off")
    end
    if rt.attached and not rt.restored then
        if not alive(rt.phone) or now - rt.off_at > OFF_MAX then
            rt.restored = true
        else
            if not rt.asked then
                rt.asked = true
                host.log("step: phone gets its own screen back")
                put_screen(rt.phone, rt.original)
            end
            if screen_of(rt.phone) ~= rt.original then return false end
            rt.restored = true
        end
    end
    rt.free_at = rt.free_at or now + SETTLE
    if now < rt.free_at then return false end
    host.log("step: app screen freed")
    pcall(call, "GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt.id)
    rt = nil
    mark_left = 2
    return true
end

-- Draws with fn on our target and puts it on the phone. False: not possible now.
local function draw_inside(dt: number, fn: () -> ()): boolean
    local h = find_handset()
    if not h then
        waited += dt
        if waited > (if rt then 1.5 else 3) then inside_failed("the phone is not in hand") end
        return false
    end
    waited = 0
    if rt and rt.phone ~= h then
        rt_off() -- another phone in hand: ours comes off, then goes on this one
        return false
    end
    if not rt then
        mark("making")
        host.log("step: app screen made")
        local ok, id = pcall(call, "GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", RT_W, RT_H, RT_FORMAT, false)
        if not ok or type(id) ~= "number" or id <= 0 then
            inside_failed("no render target (" .. tostring(id) .. ")")
            mark_left = 1
            return false
        end
        rt = { id = id, phone = h, draws = 0, attached = false }
    elseif rt.draws >= WARM then
        local id = screen_of(h)
        if not rt.attached then
            if id <= 0 or id == rt.id then
                inside_failed("the phone has no screen to swap (" .. id .. ")")
                return false
            end
            host.log(string.format("step: app screen %d goes on the phone in place of %d", rt.id, id))
            mark("putting on")
            rt.original, rt.attached = id, true
            put_screen(h, rt.id)
            rt.steady_at = now + STEADY
        elseif id == rt.id then
            rt.seen = true
        -- The game may go on naming the old screen while ours shows (seen on 1.0.2.1),
        -- so another number only means something once ours has been named.
        elseif rt.seen then
            inside_failed("the game put its own screen back (" .. id .. ")")
            return false
        end
        if rt.steady_at and now >= rt.steady_at then
            rt.steady_at = nil
            mark(false)
            host.log(string.format("app is inside the phone (the game names screen %d)", id))
        end
    end
    local okd, default = pcall(call, "HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
    if not okd or type(default) ~= "number" then default = 0 end
    local sw, sh = Draw.state.screen_w, Draw.state.screen_h
    local ok = pcall(call, "HUD::SET_TEXT_RENDER_ID", "i32->", rt.id)
    local drawn, err = false, "SET_TEXT_RENDER_ID"
    if ok then
        Draw.set_screen(RT_W, RT_H)
        drawn, err = pcall(fn)
        Draw.set_screen(sw, sh)
    end
    pcall(call, "HUD::SET_TEXT_RENDER_ID", "i32->", default)
    if not drawn then
        inside_failed("drawing failed: " .. tostring(err))
        return false
    end
    rt.draws += 1
    return true
end

local function text(s: string, x: number, y: number, size: number, c: any, o: any?)
    local opt = o or {}
    return Draw.text(s, x, y, { size = size, color = c, face = opt.face or "plain", align = opt.align, max_width = opt.max, wrap = opt.wrap })
end

local function uv(x: number, y: number, w: number): any
    return { x / SHEET_W, y / SHEET_H, (x + w) / SHEET_W, (y + w) / SHEET_H }
end

local function portrait(name: string, x: number, y: number, size: number)
    if name == "?" then
        Draw.round_rect(x, y, size, size, 12, COL.line)
        text("???", x + size / 2, y + size * 0.3, size * 0.34, COL.gold, { align = "center", face = "bold" })
        return
    end
    local sheet = Draw.picture(SHEET, "paws_found_portraits_v2")
    local i = PORTRAIT[name]
    if sheet and i then Draw.image(sheet, x, y, size, size, nil, uv((i % 5) * 256, i // 5 * 256, 256)) end
end

-- score in halves: 0.5 to 5
local function stars(score: number, x: number, y: number, size: number)
    local sheet = Draw.picture(SHEET, "paws_found_portraits_v2")
    if not sheet then return end
    for i = 1, 5 do
        local sx = x + (i - 1) * size * 1.12
        if score >= i then
            Draw.image(sheet, sx, y, size, size, COL.gold, uv(0, STARS, 128))
        else
            Draw.image(sheet, sx, y, size, size, COL.line, uv(0, STARS, 128))
            if score >= i - 0.5 then Draw.image(sheet, sx, y, size, size, COL.gold, uv(128, STARS, 128)) end
        end
    end
end

local function card(x: number, y: number, w: number, h: number, on: boolean?)
    Draw.round_rect(x, y, w, h, 12, if on then COL.pick else COL.card)
    if on then Draw.rect(x, y + 14, 4, h - 28, COL.gold) end
end

local function button(label: string, y: number, on: boolean, danger: boolean?)
    Draw.round_rect(M, y, W - M * 2, 52, 12, if on then (if danger then COL.red else COL.gold) else COL.card)
    text(label, W / 2, y + 12, 22, if on then (if danger then COL.ink else COL.screen) else COL.soft, { align = "center", face = "bold", max = W - 80 })
end

-- where in a long list the page is
local function scrollbar(at: number, page: number, all: number, h: number)
    if all <= page then return end
    Draw.rect(W - 12, 162, 3, h, COL.card)
    Draw.rect(W - 12, 162 + h * (at - 1) / all, 3, h * page / all, COL.soft)
end

-- a long name gets smaller letters instead of being cut
local function fitted(label: string, size: number, max: number): number
    local w = Draw.text(label, 0, 0, { size = size, face = "bold", measure = true })
    return if w > max then math.max(16, math.floor(size * max / w)) else size
end

local function draw_offers(m: any)
    text(m.words.pick, M, 128, 19, COL.soft, { max = 320 })
    text(tostring(#m.offers), W - M, 128, 19, COL.soft, { align = "right" })
    first = math.clamp(first, math.max(1, pick - CARDS + 1), math.max(1, pick))
    for k = 0, CARDS - 1 do
        local o = m.offers[first + k]
        if o then
            local y = 162 + k * 152
            card(M, y, W - M * 2, 140, first + k == pick)
            portrait(o.pic, M + 16, y + 16, 108)
            local size = fitted(o.name, 28, 158)
            text(o.name, M + 142, y + 18 + (28 - size) / 2, size, COL.ink, { face = "bold", max = 162 })
            text(o.xp, W - M - 18, y + 24, 18, COL.gold, { face = "bold", align = "right" })
            text(o.breed, M + 142, y + 54, 19, COL.soft, { max = 238 })
            text(o.owner, M + 142, y + 98, 19, COL.soft, { max = 164 })
            text(o.pay, W - M - 18, y + 94, 24, COL.green, { face = "bold", align = "right" })
        end
    end
    scrollbar(first, CARDS, #m.offers, CARDS * 152 - 12)
end

local function pair(a: any, y: number, size: number)
    for i, p in { { a.owner_pic, a.owner }, { a.pic, a.name } } do
        local cx = if i == 1 then W * 0.29 else W * 0.71
        portrait(p[1], cx - size / 2, y, size)
        text(p[2], cx, y + size + 10, fitted(p[2], 22, 176), COL.ink, { align = "center", face = "bold", max = 180 })
    end
end

local function draw_case(m: any)
    local c = m.case
    card(M, 130, W - M * 2, 196)
    pair(c, 146, 124)
    for i, s in m.words.steps do
        local y = 348 + (i - 1) * 46
        local done, at = i < c.step, i == c.step
        Draw.shape("circle", M + 6, y + 4, 22, 22, if done then COL.green elseif at then COL.gold else COL.line)
        if done then Draw.shape("check", M + 9, y + 7, 16, 16, COL.screen) end
        text(s, M + 42, y, 22, if at then COL.ink else COL.soft, { max = W - 100, face = if at then "bold" else "plain" })
    end
    text(m.words.faster, M + 6, 496, 18, COL.soft, { max = 270 })
    text(c.pay, W - M - 6, 490, 24, COL.green, { face = "bold", align = "right" })
    button(m.words.gps, 552, pick == 1)
    button(if confirm then m.words.sure else m.words.quit, 616, pick == 2, true)
end

local function draw_history(m: any)
    local list = m.history
    if #list == 0 then
        text(m.words.empty, W / 2, 330, 21, COL.soft, { align = "center", wrap = W - 100 })
        return
    end
    text(m.words.average, M, 128, 19, COL.soft, { max = W - M * 2 })
    row = math.clamp(row, 1, #list)
    top = math.clamp(top, math.max(1, row - ROWS + 1), row)
    for k = 0, ROWS - 1 do
        local r = list[top + k]
        if r then
            local y = 162 + k * 132
            card(M, y, W - M * 2, 120, top + k == row)
            portrait(r.owner_pic, M + 14, y + 20, 80)
            portrait(r.pic, M + 100, y + 20, 80)
            text(r.owner, M + 196, y + 14, 23, COL.ink, { face = "bold", max = if r.photo then 118 else 190 })
            if r.photo then text(m.words.photo, W - M - 16, y + 19, 17, COL.gold, { face = "bold", align = "right", max = 82 }) end
            text(r.name, M + 196, y + 43, 19, COL.soft, { max = 190 })
            stars(r.score, M + 196, y + 77, 21)
            text(r.date, W - M - 16, y + 77, 17, COL.soft, { align = "right" })
        end
    end
    scrollbar(top, ROWS, #list, ROWS * 132 - 12)
end

local function draw_review(m: any)
    local r = m.history[row]
    card(M, 130, W - M * 2, 566)
    pair(r, 150, 132)
    stars(r.score, W / 2 - 108, 334, 40)
    text(r.score_text, W / 2, 384, 20, COL.soft, { align = "center" })
    text(r.review, W / 2, 424, 21, COL.ink, { align = "center", wrap = W - 96 })
    Draw.rect(M + 20, 570, W - M * 2 - 40, 1, COL.line)
    for i, t in r.facts do
        local y = 582 + (i - 1) * 36
        text(t[1], M + 20, y, 18, COL.soft, { max = 220 })
        text(t[2], W - M - 20, y, 18, if i == 3 then COL.green else COL.ink, { align = "right", face = "bold" })
    end
    if r.photo then button(string.format(m.words.photo_see, Input.name("accept")), 702, true) end
end

local function draw_me(m: any)
    card(M, 130, W - M * 2, 132)
    text(m.me.level, M + 20, 146, 28, COL.ink, { face = "bold" })
    text(m.me.next, M + 20, 184, 18, COL.soft, { max = W - 100 })
    local n = math.clamp(m.me.progress, 0, 1)
    Draw.rect(M + 20, 226, W - M * 2 - 40, 8, COL.line)
    if n > 0 then Draw.rect(M + 20, 226, (W - M * 2 - 40) * n, 8, COL.gold) end
    local set = m.me.setting
    card(M, 276, W - M * 2, 88, true)
    text(set.label, M + 20, 290, 21, COL.ink, { face = "bold", max = 200 })
    text(set.value, W - M - 20, 290, 21, COL.gold, { align = "right", face = "bold" })
    text(set.note, M + 20, 326, 17, COL.soft, { max = W - M * 2 - 40 })
    card(M, 378, W - M * 2, #m.me.rows * 56 + 8)
    for i, r in m.me.rows do
        local y = 382 + (i - 1) * 56
        if i > 1 then Draw.rect(M + 20, y, W - M * 2 - 40, 1, COL.line) end
        text(r.label, M + 20, y + 15, 21, COL.soft, { max = 220 })
        text(r.value, W - M - 20, y + 13, 24, if r.money then COL.green else COL.ink, { align = "right", face = "bold" })
    end
end

local function draw(m: any)
    Draw.rect(0, 0, W, H, COL.screen)
    text(m.words.title, M, 22, 27, COL.ink, { face = "bold", max = W - M * 2 })
    for i, t in m.words.tabs do
        local tw = (W - M * 2) / 3
        local tx = M + (i - 1) * tw
        text(t, tx + tw / 2, 72, 20, if i == tab then COL.ink else COL.soft, { align = "center", face = "bold", max = tw - 6 })
        Draw.rect(tx, 108, tw, if i == tab then 3 else 1, if i == tab then COL.gold else COL.line)
    end
    if tab == 3 then draw_me(m)
    elseif tab == 2 then
        if reading and m.history[row] then draw_review(m) else draw_history(m) end
    elseif m.case then draw_case(m) else draw_offers(m) end
    local read = tab == 2 and not reading and #m.history > 0
    local hint = if tab == 1 then string.format(m.words.hint, Input.name("accept"), Input.name("back"))
        elseif read then string.format(m.words.hint_read, Input.name("accept"), Input.name("back"))
        elseif reading then string.format(m.words.hint_back, Input.name("back"))
        elseif tab == 3 then string.format(m.words.hint_set, Input.name("accept"), Input.name("back"))
        else string.format(m.words.hint_close, Input.name("back"))
    if reading and m.history[row] and m.history[row].photo then return end -- the button is there
    text(hint, W / 2, H - 38, 17, COL.soft, { align = "center", max = W - 40 })
end

local function show(m: any, dt: number)
    draw_inside(dt, function()
        local k = Draw.width() / W
        Draw.map({ 0, 0, k, k })
        draw(m)
    end)
    Draw.map(nil)
    if failed then
        App.close()
        host.say("in_none")
    end
end

local function read_screen()
    local a, b = buffer.create(8), buffer.create(8)
    local ok = pcall(vise.native.call, "GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", a, b)
    local w, h = buffer.readi32(a, 0), buffer.readi32(b, 0)
    if ok and w >= 320 and h >= 200 and w <= 16384 and h <= 16384 then Draw.set_screen(w, h) end
end

function App.open()
    if open then return end
    open, tab, pick, confirm = true, 1, 1, false
    row, top, reading, first = 1, 1, false, 1
    if host.opened then host.opened() end
    Input.settle()
    read_screen()
    failed, waited = false, 0
    overlay(true)
    host.log("app opened")
end

function App.close()
    if not open then return end
    open = false
    hold_block = 0.35
    overlay(false)
    host.log("app closed")
end

---------------------------------------------------------------------------
local function buttons(m: any)
    if Input.pressed("back") then
        if confirm then confirm = false elseif reading then reading = false else App.close() end
        return
    end
    if not (rt and rt.attached) then return end -- not on the phone yet
    local by = if Input.pressed("right") or Input.pressed("tab_right") then 1
        elseif Input.pressed("left") or Input.pressed("tab_left") then -1 else 0
    if by ~= 0 then
        tab, confirm, reading = (tab - 1 + by) % 3 + 1, false, false
        return
    end
    if tab == 2 then
        local n = #m.history
        if n == 0 then return end
        if Input.pressed("up") then row = math.max(1, row - 1) end
        if Input.pressed("down") then row = math.min(n, row + 1) end
        if Input.pressed("accept") then
            if reading and m.history[row] and m.history[row].photo then
                App.close()
                host.act("photo", row)
            else
                reading = not reading
            end
        end
        return
    end
    if tab == 3 then
        if Input.pressed("accept") then host.act("range") end
        return
    end
    local n = if m.case then 2 else #m.offers
    if Input.pressed("up") then pick, confirm = (pick - 2) % n + 1, false end
    if Input.pressed("down") then pick, confirm = pick % n + 1, false end
    if pick > n then pick = 1 end
    if not Input.pressed("accept") then return end
    if not m.case then
        host.act("take", pick)
        pick, first = 1, 1
    elseif pick == 1 then
        host.act("gps")
        App.close()
    elseif confirm then
        confirm = false
        pick = 1
        host.act("quit")
    else
        confirm = true
    end
end

-- Closed, and its screen is off the phone.
function App.is_away(): boolean return not open and rt == nil end

-- Once per tick, after the rest of the mod.
function App.tick(dt: number)
    now += dt
    -- our screen is off the phone or coming off; the mark goes once that went well
    if not open and rt then rt_off() end
    if not rt and mark_left > 0 then
        mark_left -= dt
        if mark_left <= 0 then mark(false) end
    end
    tick_tile(dt)
    if tile then
        local ok, launched = pcall(phone().app_poll, tile)
        if ok and type(launched) == "number" and launched ~= 0 and not open and hold_block <= 0 and not rt then App.open() end
    end
    if not open then
        if hold_block > 0 then
            App.block()
            Input.poll(dt)
            if not rt and not (Input.held("back") or Input.held("accept")) then hold_block -= dt end
        end
        return
    end
    if not App.phone_open() then
        App.close()
        return
    end
    App.block()
    Draw.begin_frame(dt)
    local backend = Draw.backend()
    if backend ~= "game" and not App.test then
        host.log("app can't be drawn here (" .. tostring(backend) .. ")")
        App.close()
        host.say("in_none")
        return
    end
    Input.poll(dt)
    buttons(host.model())
    if open then
        show(host.model(), dt)
        if not spoke then
            spoke = true
            host.log(string.format("app drawn with %d sprites", Draw.count()))
        end
    end
    Draw.end_frame()
end

-- The game is closing on purpose.
function App.shutdown() mark(false) end

function App.unload()
    if open then App.close() end
    -- freeing the target at once can crash the game, so on a reload it is only taken off
    if rt and rt.attached and not rt.restored and alive(rt.phone) then put_screen(rt.phone, rt.original) end
    mark(false)
    local p = phone()
    if p and tile then pcall(p.app_remove, tile) end
    tile = nil
end

return App
