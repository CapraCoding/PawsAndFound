--!nonstrict
-- Paws & Found: the thank-you photo (used by paws_and_found.luau)
--
-- The picture is the game itself, not a drawing: the owner and the pet are put in
-- an open spot near the player, a script camera looks at them, and a photo frame is
-- drawn around the middle of the screen. Everything is taken away when it closes.
--
-- host = {
--   cast                        an NpcDirector.Director for the two peds
--   peds_near                   how to find a ped just made
--   ground(x, y, z) -> z?       the first thing hit from above
--   unroof(ped, x, y, z)        puts a ped lifted to a roof back
--   player() -> handle?, coords(handle) -> x, y, z
--   can() -> string?            the text key of why there can be no photo now
--   log(string), step(string), say(key)
-- }

local Draw = require("paws_found_draw")
local Input = require("paws_found_input")
local App = require("paws_found_app")
local WorldNav = require("world_nav")
local Look = require("paws_found_look")

local Photo = {}

local call = vise.native.call
local CAMERA, ROT_ORDER = vise.joaat("DEFAULT_SCRIPTED_CAMERA"), 2
local WAIT = 14         -- seconds for the two to arrive and the owner to be dressed
local DEVELOP = 1.4     -- the picture comes up like an instant photo
local STAY = 25         -- closes by itself after this long
local FOV = 40.0

local host: any = nil
local shot: any = nil   -- { owner, pet, spot, cam, stage, t, text, names, button }

function Photo.setup(h: any) host = h end
function Photo.active(): boolean return shot ~= nil end

-- A flat open place 8 to 20 m from the player and at the same height, with room for
-- the camera, which stands on the player's side: the player is never in the picture.
local function find_spot(px: number, py: number, pz: number, back: number): any
    local turn = math.random() * math.pi * 2
    for _, away in { 10, 13, 16, 20, 8 } do
        for i = 1, 8 do
            local a = turn + i * math.pi / 4
            local cx, cy = math.cos(a), math.sin(a)
            local x, y = px + cx * away, py + cy * away
            local z = host.ground(x, y, pz)
            if z and z > 0.5 and math.abs(z - pz) < 2.2 then
                local ok = true
                -- the two, the ground in front of them and the camera
                for _, o in { { 0, 1 }, { 0, -1 }, { back / 2, 0 }, { back, 0 }, { back, 0.6 }, { back, -0.6 }, { -1, 0 } } do
                    local gz = host.ground(x - cx * o[1] - cy * o[2], y - cy * o[1] + cx * o[2], pz)
                    if not gz or math.abs(gz - z) > 0.45 then
                        ok = false
                        break
                    end
                end
                if ok then return { x = x, y = y, z = z, cx = cx, cy = cy } end
            end
        end
    end
    return nil
end

local function bring(s: any, who: string, model: string, x: number, y: number, heading: number)
    host.step("photo: create " .. who .. " " .. model)
    host.cast:spawn_async({
        model = model, x = x, y = y, z = s.spot.z, heading = heading,
        invincible = true, block_non_temp_events = true, async_candidates = host.peds_near, timeout_ms = 7000,
    }, function(ped, err)
        if shot ~= s then
            if ped then host.cast:delete(ped) end
            return
        end
        if not ped then
            host.log("photo: no " .. who .. ": " .. tostring(err))
            s.failed = true
            return
        end
        s[who] = ped
        host.unroof(ped, x, y, s.spot.z)
        pcall(call, "ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, heading)
    end)
end

-- p = { owner = model, pet = model, big = boolean, text, names, button,
--       look = how the owner looked or nil, keep(look) saves it when there was none }
function Photo.open(p: any): boolean
    if shot then return false end
    local why = host.can()
    if why then host.say(why) return false end
    local me = host.player()
    local px, py, pz
    if me then px, py, pz = host.coords(me) end
    if not px then return false end
    local back = if p.big then 4.6 else 3.3
    local spot = find_spot(px, py, pz, back)
    if not spot then
        host.log("photo: no open place here")
        host.say("photo_spot")
        return false
    end
    local s: any = { spot = spot, back = back, stage = "wait", t = 0, me = me, text = p.text, names = p.names, button = p.button,
        model = p.owner, look = if Look.valid(p.look) then p.look else nil, keep = p.keep }
    shot = s
    -- side by side, turned to the camera
    local side = if p.big then 0.95 else 0.5
    local heading = WorldNav.heading_between(spot.x, spot.y, px, py)
    bring(s, "owner", p.owner, spot.x - spot.cy * side, spot.y + spot.cx * side, heading)
    bring(s, "pet", p.pet, spot.x + spot.cy * side, spot.y - spot.cx * side, heading)
    host.step("photo: player stays put")
    pcall(call, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", me, true)
    Input.settle()
    return true
end

function Photo.close(why: string?)
    local s = shot
    if not s then return end
    shot = nil
    if s.cam then
        host.step("photo: camera off")
        pcall(call, "CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
        pcall(call, "CAMERA::SET_CAM_ACTIVE", "i32,b->", s.cam, false)
        pcall(call, "CAMERA::DESTROY_CAM", "i32,b->", s.cam, false)
    end
    pcall(call, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", s.me, false)
    for _, ped in { s.owner or false, s.pet or false } do
        if ped then host.cast:delete(ped) end
    end
    Look.done(s.dress)
    host.log("photo closed" .. (if why then " (" .. why .. ")" else ""))
end

local function camera_on(s: any): boolean
    local p = s.spot
    local x, y, z = p.x - p.cx * s.back, p.y - p.cy * s.back, p.z + 1.35
    local pitch = -math.atan2(0.45, s.back) -- aims at 0.9 m above the ground
    local yaw = WorldNav.heading_between(x, y, p.x, p.y)
    host.step("photo: camera on")
    local ok, cam = pcall(call, "CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32",
        CAMERA, x, y, z, pitch, 0.0, yaw, FOV, true, ROT_ORDER)
    if not ok or type(cam) ~= "number" or cam == 0 then
        host.log("photo: no camera (" .. tostring(cam) .. ")")
        return false
    end
    s.cam = cam
    pcall(call, "CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
    pcall(call, "CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
    return true
end

local PAPER, INK, SOFT = { 244, 241, 233, 1 }, { 38, 36, 34, 1 }, { 120, 114, 106, 1 }

-- An instant photo in the middle of the screen; cover is how much of the picture
-- has not come up yet (1: none of it).
local function frame(s: any, cover: number)
    local sw, sh = Draw.width(), 1080
    local w, h = 960, 700
    local x, y = (sw - w) / 2, 96
    local rim, foot = 34, 176
    local dark = { 10, 11, 13, 0.82 }
    local ox, oy, ow, oh = x - rim, y - rim, w + rim * 2, h + rim + foot
    -- around the photo
    Draw.rect(0, 0, sw, oy, dark)
    Draw.rect(0, oy + oh, sw, sh - oy - oh, dark)
    Draw.rect(0, oy, ox, oh, dark)
    Draw.rect(ox + ow, oy, sw - ox - ow, oh, dark)
    -- the paper
    Draw.rect(ox, oy, ow, rim, PAPER)
    Draw.rect(ox, y, rim, h, PAPER)
    Draw.rect(x + w, y, rim, h, PAPER)
    Draw.rect(ox, y + h, ow, foot, PAPER)
    if cover > 0 then Draw.rect(x, y, w, h, { 24, 26, 28, cover }) end
    Draw.text(s.text, sw / 2, y + h + 26, { size = 32, color = INK, face = "bold", align = "center", wrap = w - 20 })
    Draw.text(s.names, sw / 2, y + h + 122, { size = 25, color = SOFT, align = "center", max_width = w })
    Draw.text(string.format(s.button, Input.name("back")), sw - 40, sh - 46, { size = 22, color = { 236, 239, 242, 1 }, align = "right" })
end

function Photo.tick(dt: number)
    local s = shot
    if not s then return end
    s.t += dt
    local me = host.player()
    if me ~= s.me then Photo.close("another character") return end
    local why = host.can()
    if why then Photo.close(why) return end
    -- the app closes first and its screen comes off the phone
    if not App.is_away() then return end
    App.block()
    Input.poll(dt)
    if s.failed or (s.stage == "wait" and s.t > WAIT) then
        Photo.close("nobody came")
        host.say("photo_fail")
        return
    end
    -- the owner of the rescue, not just anyone of the same model
    if s.stage == "wait" and s.owner and s.look and not s.dress then
        host.step("photo: the owner's look")
        s.dress = Look.start(s.owner, s.model, s.look)
    end
    local dressed = true
    if s.dress and not s.dress_done then
        local state = Look.tick(s.dress, dt)
        dressed = state ~= "busy"
        if dressed then
            s.dress_done = true
            host.log("photo: the owner's look " .. (if state == "on" then "is on" else "failed: " .. tostring(s.dress.why)))
        end
    end
    if s.stage == "wait" and s.owner and s.pet and dressed then
        if not camera_on(s) then
            Photo.close("no camera")
            host.say("photo_fail")
            return
        end
        s.stage, s.t = "up", 0
    end
    if s.stage == "up" and not s.look and not s.kept and s.t > (s.reads or 0) * 0.35 then
        -- a rescue from before looks were saved: whoever came stays the owner. Two
        -- readings must agree, so that one still being dressed isn't saved.
        if not s.reads then host.step("photo: remember the owner") end
        s.reads = (s.reads or 0) + 1
        local look, bad = Look.read(s.owner)
        if look and s.last == look.i then
            s.kept = true
            s.keep(look)
            host.log(string.format("photo: the owner's look is saved (%d pieces)", #look.i // 16))
        elseif s.reads >= 8 then
            s.kept = true
            host.log("photo: the owner's look can't be read: " .. tostring(bad or "it keeps changing"))
        end
        s.last = if look then look.i else nil
    end
    if s.stage == "up" and s.t > 0.8 and (Input.pressed("back") or Input.pressed("accept")) or s.t > STAY then
        Photo.close()
        return
    end
    Draw.begin_frame(dt)
    -- half a second more for them to stand still, then the picture comes up
    frame(s, if s.stage == "wait" then 1 else math.clamp(1 - (s.t - 0.5) / DEVELOP, 0, 1))
    Draw.end_frame()
end

return Photo
