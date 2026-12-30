--!nonstrict
-- Paws & Found v0.10.2 - find the pets people lost
-- Requires: VISE 0.9.8+ with vise-luau.asi, game build 1.0.2.1
--
--   Phone                the "Paws & Found" app on the home screen
--   E                    call / return the pet when the button prompt doesn't show
--
-- How a rescue goes: pick a lost pet in the app -> talk to the owner -> search
-- the area on the map -> call the pet -> walk (or drive) it back -> get paid.
-- Now and then it goes the other way round: a lost dog, cat or raccoon finds you
-- and follows you, and the tag on its collar says where it lives.
-- Owners who were happy send a photo with their pet hours later.
-- Nothing here touches story progress. Everything spawned is removed at the end.

local VERSION = "0.10.2"
local TAG = "Paws & Found"

---------------------------------------------------------------------------
-- Settings you may want to change
---------------------------------------------------------------------------
local KEY_USE = "E"
-- "auto" follows the game; or en, pt, es, es_mx, fr, de, it, pl, ru, ja, ko, zh_cn, zh_tw
local LANGUAGE = "auto"
-- metres from you to the owner (further if nothing is there): the choices of the
-- app's profile page, the first one until you pick another
local RANGES = { { 120, 300 }, { 300, 800 }, { 800, 1600 }, { 1600, 3200 }, { 3200, 6000 }, { 120, 6000 } }
local PET_MIN, PET_MAX = 130, 240     -- metres from the owner to the pet
local AREA_RADIUS = 95                -- search circle on the map
-- minutes of play between two lost pets that come to you by themselves, picked
-- between the two numbers; { 0, 0 } turns them off
local VISIT_MINUTES = { 25, 50 }
-- hours of the game (2 minutes each) until a happy owner sends a photo
local PHOTO_HOURS = { 10, 60 }
local USE_DIST = 3.2                  -- how close you must be to call / return

---------------------------------------------------------------------------
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local Prompt = require("prompt_helpers")
local App = require("paws_found_app")
local Photo = require("paws_found_photo")
local Look = require("paws_found_look")
local TEXT = require("paws_found_text") :: any
local LETTERS = require("paws_found_font_more") :: any
local Draw = require("paws_found_draw") :: any
local PLACES = require("paws_found_places") -- x, y, z, x, y, z, ...

local WALLET = 0x96F2DE61
local BANK = 0x545AA73A -- BuckMe
local OWNER_SHOW, PET_SHOW = 90, 100

---------------------------------------------------------------------------
-- Words (lib/paws_found_text.luau), in the language of the game. Log lines are
-- always in English.
---------------------------------------------------------------------------
local LANG = "en"
local said_as: { [string]: string } = {} -- a shown text -> its English, for the log
local said_count = 0

local function joaat(s: string): number
    local h = 0
    for i = 1, #s do
        h = bit32.band(h + string.byte(s, i), 0xFFFFFFFF)
        h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
        h = bit32.bxor(h, bit32.rshift(h, 6))
    end
    h = bit32.band(h + bit32.lshift(h, 3), 0xFFFFFFFF)
    h = bit32.bxor(h, bit32.rshift(h, 11))
    return bit32.band(h + bit32.lshift(h, 15), 0xFFFFFFFF)
end

-- LOCALIZATION::GET_CURRENT_LANGUAGE gives the JOAAT hash of a language's name.
-- Seen in the game so far: "pt". The other names are the usual spellings.
local LANGUAGE_NAMES = {
    en = { "en", "en-us", "en_us", "en-gb", "en_gb", "american", "english" },
    pt = { "pt", "pt-br", "pt_br", "pt-pt", "portuguese", "brazilian" },
    es = { "es", "es-es", "es_es", "spanish" },
    es_mx = { "mx", "es-mx", "es_mx", "es-419", "es_419", "mex", "mexican" },
    fr = { "fr", "fr-fr", "fr_fr", "fr-ca", "french" },
    de = { "de", "de-de", "de_de", "german" },
    it = { "it", "it-it", "it_it", "italian" },
    pl = { "pl", "pl-pl", "pl_pl", "polish" },
    ru = { "ru", "ru-ru", "ru_ru", "russian" },
    ja = { "ja", "ja-jp", "ja_jp", "jp", "japanese" },
    ko = { "ko", "ko-kr", "ko_kr", "kr", "korean" },
    zh_cn = { "zh", "cn", "zh-cn", "zh_cn", "zh-hans", "zh-sg", "chs", "chinesesimp", "chinese_simplified" },
    zh_tw = { "tw", "zh-tw", "zh_tw", "zh-hant", "zh-hk", "cht", "chinese", "chinesetrad", "chinese_traditional" },
}
local LANGUAGE_OF: { [number]: string } = {}
for lang, names in pairs(LANGUAGE_NAMES) do
    for _, n in names do LANGUAGE_OF[joaat(n)] = lang end
end

local function tr(key: string, ...): string
    local en = TEXT.en[key] or key
    local s = TEXT[LANG][key] or en
    if select("#", ...) > 0 then
        s, en = string.format(s, ...), string.format(en, ...)
    end
    if LANG ~= "en" and not said_as[s] then
        if said_count > 300 then
            table.clear(said_as)
            said_count = 0
        end
        said_as[s] = en
        said_count += 1
    end
    return s
end

local function log(msg: string)
    vise.log(TAG .. ": " .. msg)
end

-- Written before each kind of game call that could take the game down, so the
-- last line of vise.log names the culprit.
local function step(msg: string)
    log("step: " .. msg)
end

local function say(msg: string, ms: number?)
    log(said_as[msg] or msg)
    local ok, id, err = pcall(function() return vise.subtitle.show(msg, ms or 5000) end)
    if not ok or not id or id == 0 then log("subtitle not shown: " .. tostring(if ok then err else id)) end
end

---------------------------------------------------------------------------
-- Pets and owners (model hashes from the VISE menu ped catalogue)
---------------------------------------------------------------------------
local MALE = { "Chewbarka", "Sherlock Bones", "Indiana Bones", "Al Pawcino", "Woofgang", "Bark Twain", "Caramelo", "Bob" }
local FEMALE = { "Mary Puppins", "Pup Tart", "Bella Barka", "Pawdrey", "Bark Simpson", "Paçoca", "Pipoca", "Mel" }
local CATS = { "Chairman Meow", "Cat Damon", "Leo DiCatprio", "Pablo Purrcasso", "Meowzart", "Catzilla", "notGarfield", "Mingau" }
local HENS = { "Hen Solo", "Yolko Ono", "Princess Laya", "Attila the Hen", "Mary Peckins", "Omeletta", "Gertrudes" }
local ROOSTERS = { "Donald notDuck", "Cluck Norris", "Russell Crow", "Cocky Balboa", "Gregory Peck", "notNugget" }
local IGUANAS = { "Lizard of Oz", "Godzilla Jr.", "Liz Ard", "notDragon", "Iguana Jones", "Juma" }
local RABBITS = { "Bugs notBunny", "Hare Potter", "Usain Hop", "Jack Hopper", "Bun Jovi", "Not a Hat Trick" }
local RACCOONS = { "Bin Diesel", "Robin Food", "Trash Gordon", "Dumpster Dan", "notRocket", "Wasn't Me" }
local GATORS = { "notHandbag", "Snappy Meal", "Allie Gator", "Jaws Clooney", "Chompsky", "Tick-Tock" }
local BIGCATS = { "Hello notKitty", "Just a Kitty", "Catastrophe", "Fluffy", "Tiny", "Mike Tigerson" }
local BEARS = { "Bear Pitt", "notWinnie", "Yogi notBear", "Teddy Bearson", "Bearnard", "Mel" }

-- pay and xp: for a request close by. level: when the kind joins the requests (1
-- if missing). flees: how many times it runs; scare: "run" when you come running,
-- "near" when you come close. big: more room around it. wild: see calm().
local KINDS: { [string]: any } = {
    dog = {
        pay = 200, xp = 20, flees = 0, stat = "dogs", intro = "intro_dog", intro2 = "joke_dog",
        list = {
            { h = "0x90672F82474E460F", pic = "labrador", names = MALE },   -- Labrador
            { h = "0x1CFE14F55D98CE23", pic = "shepherd", names = MALE },   -- German Shepherd
            { h = "0xDBBA7C3D07B76953", pic = "collie", names = MALE },   -- Border Collie
            { h = "0x524F727E17D9E3DA", pic = "frenchie", names = FEMALE }, -- French Bulldog
            { h = "0x1FC105F712AC5FFE", pic = "chihuahua", names = FEMALE }, -- Chihuahua
            { h = "0xA09E694941B76EC4", pic = "poodle", names = FEMALE }, -- Poodle
            { h = "0x8948195E4814E12E", pic = "yorkie", names = FEMALE }, -- Yorkshire
        },
    },
    cat = {
        pay = 300, xp = 20, flees = 1, scare = "run", stat = "cats", intro = "intro_cat", intro2 = "joke_cat",
        list = {
            { h = "0xE69175F200B551C1", pic = "cat", names = CATS }, -- American Shorthair
        },
    },
    chicken = {
        pay = 350, xp = 20, flees = 2, scare = "near", stat = "chickens", intro = "intro_hen", intro2 = "joke_hen",
        list = {
            { h = "0xD4B6BD5542F359A2", pic = "hen_white", names = HENS },         -- Leghorn
            { h = "0x389F3B73FB0A0D87", pic = "hen_red", names = HENS },         -- Cubalaya
            { h = "0x3851359D5123190C", pic = "rooster_white", names = ROOSTERS }, -- Leghorn
            { h = "0x502A0DAC6F986643", pic = "rooster_red", names = ROOSTERS }, -- Cubalaya
        },
    },
    iguana = {
        level = 3, pay = 500, xp = 30, flees = 0, stat = "others", intro = "intro_iguana", intro2 = "joke_iguana",
        list = {
            { h = "0xF5AFAB9D3DC3D199", pic = "iguana", names = IGUANAS }, -- Green Iguana, three of them
            { h = "0x6C1530B04FACC889", pic = "iguana", names = IGUANAS },
            { h = "0x6DE86F7C80E4767B", pic = "iguana", names = IGUANAS },
        },
    },
    rabbit = {
        level = 3, pay = 550, xp = 30, flees = 2, scare = "near", stat = "others", intro = "intro_rabbit", intro2 = "joke_rabbit",
        list = {
            { h = "0x11407CE84A6C4684", pic = "rabbit", names = RABBITS }, -- Eastern Cottontail
            { h = "0x006B6DFC5EEB3E19", pic = "rabbit", names = RABBITS }, -- Marsh Rabbit
        },
    },
    raccoon = {
        level = 3, pay = 600, xp = 35, flees = 1, scare = "run", stat = "others", intro = "intro_raccoon", intro2 = "joke_raccoon",
        list = {
            { h = "0xFB70E5F41A8EB361", pic = "raccoon", names = RACCOONS }, -- Northern Raccoon
            { h = "0xE63EE319C8A9EFB1", pic = "raccoon", names = RACCOONS },
        },
    },
    gator = {
        level = 6, pay = 1000, xp = 45, flees = 0, big = true, wild = true, stat = "others", intro = "intro_gator", intro2 = "joke_gator",
        list = {
            { h = "0xD824844D21A18524", pic = "gator", names = GATORS }, -- American Alligator
            { h = "0x2BAC3FDB15AB81A9", pic = "gator", names = GATORS },
            { h = "0x4F1EA219DAA1FD01", pic = "croc", names = GATORS }, -- American Crocodile
            { h = "0xB6F798137791350D", pic = "croc", names = GATORS },
        },
    },
    bigcat = {
        level = 6, pay = 1200, xp = 50, flees = 0, big = true, wild = true, stat = "others", intro = "intro_bigcat", intro2 = "joke_bigcat",
        list = {
            { h = "0xE7F7F58DC54686D9", pic = "tiger", names = BIGCATS }, -- Bengal Tiger
            { h = "0xC6E7E49266B1EE9F", pic = "panther", names = BIGCATS }, -- Black Panther
        },
    },
    bear = {
        level = 10, pay = 2000, xp = 70, flees = 0, big = true, wild = true, stat = "others", intro = "intro_bear", intro2 = "joke_bear",
        list = {
            { h = "0x77DC3510037DCE9B", pic = "bear", names = BEARS }, -- American Black Bear
        },
    },
    alien = {
        level = 20, pay = 5000, xp = 100, flees = 0, secret = true, stat = "others", intro = "intro_alien", intro2 = "intro_alien2",
        list = {
            { h = "0x193DE05CAD8D5822", pic = "alien", names = { "Luisa Mell" } },
        },
    },
}
local ORDER = { "dog", "cat", "chicken", "iguana", "rabbit", "raccoon", "gator", "bigcat", "bear", "alien" }

local MEN = { "Marcos", "André", "Davi", "Otis", "Jerome", "Malik", "Samuel", "Leon" }
local WOMEN = { "Tereza", "Denise", "Keisha", "Rosa", "Nadia", "Simone", "Angela", "Joyce" }
local OWNERS = { -- pic: the portrait in the app that fits the model
    { h = "0x6F4A92E77592F563", pic = "m_city", names = MEN },   -- a_m_x_aa_genpop_casual_mixed_mid_00
    { h = "0x1DAA0FB76A94FC2C", pic = "m_day", names = MEN },    -- a_m_x_aa_daywear_casual_mixed_mid_00
    { h = "0x54F0EEC696D2072B", pic = "m_rural", names = MEN },  -- a_m_x_aa_genpopcountryrural_casual_mixed_mid_00
    { h = "0xBA0D6ADB776DB4E3", pic = "m_old", names = MEN },    -- a_m_o_aa_genpopretireecasual_mixed_mixed_mid_00
    { h = "0x359C45C3DC9C9E9C", pic = "f_city", names = WOMEN }, -- a_f_x_aa_genpop_casual_mixed_mid_00
    { h = "0x2BCA866CE8670F3E", pic = "f_day", names = WOMEN },  -- a_f_x_aa_daywear_casual_mixed_mid_00
    { h = "0xFB806F134509460B", pic = "f_rural", names = WOMEN }, -- a_f_x_aa_genpopcountryrural_casual_mixed_mid_00
    { h = "0x99EA21C3B0BE2844", pic = "f_old", names = WOMEN },  -- a_f_o_aa_genpopretireecasual_mixed_mixed_mid_00
}

---------------------------------------------------------------------------
-- Saved numbers
---------------------------------------------------------------------------
local function saved(key: string): number
    local ok, v = pcall(vise.storage.get, key)
    return if ok and type(v) == "number" then v else 0
end

local function add_saved(key: string, n: number)
    local v = saved(key) + n
    pcall(vise.storage.set, key, v)
end

-- Experience: 20 for a common pet close by, more for rarer animals and farther
-- requests. Versions before 0.9.0 counted rescues (a level every 5); a save from
-- them starts with the experience of those rescues, so the level stays the same.
local TOP_LEVEL, XP_LEVEL = 20, 100
local function xp(): number
    local ok, v = pcall(vise.storage.get, "xp")
    return if ok and type(v) == "number" then v else saved("total") * 20
end

-- Each level adds $50 to every reward.
local function level(): number
    return math.min(TOP_LEVEL, 1 + xp() // XP_LEVEL)
end

---------------------------------------------------------------------------
-- Small native wrappers
---------------------------------------------------------------------------
local call = vise.native.call

local function exists(h): boolean
    if h == nil then return false end
    local ok, e = pcall(call, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and e == true
end

local function player(): any
    local ok, ped = pcall(call, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and vise.native.handle_valid(ped) and exists(ped) then return ped end
    return nil
end

local function coords(h): (number?, number?, number?)
    local ok, x, y, z = pcall(call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if ok and type(x) == "number" and x == x then return x, y, z end
    return nil, nil, nil
end

local function in_vehicle(ped): boolean
    local ok, v = pcall(call, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
    return ok and v == true
end

-- Motorcycles, bicycles and scooters: no room for a pet, so it runs along.
-- Models from the VISE menu vehicle catalogue; the vehicle class covers the rest.
local OPEN_MODELS: { [string]: boolean } = {
    ["0x303FCE14BF767611"] = true, -- alvinov1
    ["0x94A0AD092C470C9D"] = true, -- avarus
    ["0x0AF5430C4343839E"] = true, -- blade500
    ["0x736D06980A834213"] = true, -- carbonrs
    ["0x0664E3ECEF2012C2"] = true, -- cliffhanger
    ["0xBBE573F0B7DA49A8"] = true, -- double
    ["0xC63881012176A9D4"] = true, -- enduro
    ["0x87B6C9B709DD0B2F"] = true, -- esskey
    ["0xC7F646CD87F9A2F4"] = true, -- fcr
    ["0x3E6C5CF47EB6609D"] = true, -- lectro
    ["0x502184DCCEADEC47"] = true, -- manchez
    ["0xA31EFFE428B7274C"] = true, -- nightblade2
    ["0xA4E829B7E368EF47"] = true, -- nimbe
    ["0x036FE6FD0A3959A0"] = true, -- pulsebike
    ["0x10D323D555AC74DB"] = true, -- sanchez
    ["0x074C429DDE950BC5"] = true, -- sfb1000
    ["0x9E726DFFC8D22DEC"] = true, -- sovereign107
    ["0xABC6A0AF403D7B74"] = true, -- zombieb
    ["0x5CC62112F58B4E42"] = true, -- ragno
    ["0x70D54E4D43616BCB"] = true, -- bmx
    ["0xC90B5928E300DA7F"] = true, -- cruiser
    ["0x475005FA83394E3E"] = true, -- crusher
    ["0x8EA8FC103C513F9A"] = true, -- eboost
    ["0x80E3E11FE143AFD4"] = true, -- erode
    ["0x51FE21298AB08763"] = true, -- lombike
    ["0x3CBD42C50F146E14"] = true, -- mobilityscooter
    ["0xB8A9409BD69C586C"] = true, -- scorcher
    ["0xC6886898E7AAE4AF"] = true, -- tribike
    ["0x7F6580222551992E"] = true, -- wheelchair
}
local CLASS_MOTORCYCLE, CLASS_CYCLE = 8, 13
-- By hash: VISE versions name the first one differently (.._IS_IN, .._IS_USING).
local VEHICLE_OF_PED = "0xE5D157829F6B52FE"
local VEHICLE_CLASS = "0xB9A1D69F41F0839E" -- GET_VEHICLE_CLASS
local ride: any = { vehicle = nil, open = false, failed = false }

local function on_bike(ped): boolean
    local ok, v = pcall(call, VEHICLE_OF_PED, "h,b->h", ped, false)
    if not ok or not vise.native.handle_valid(v) or not exists(v) then
        if not ride.failed then
            ride.failed = true
            log("can't tell which vehicle this is: " .. tostring(v))
        end
        return ride.open
    end
    if ride.vehicle ~= v then
        local okm, m = pcall(call, "ENTITY::GET_ENTITY_MODEL", "h->u64", v)
        local model = if okm then "0x" .. string.upper(string.sub(tostring(m), 3)) else "?"
        local okc, class = pcall(call, VEHICLE_CLASS, "h->i32", v)
        ride.vehicle = v
        ride.open = OPEN_MODELS[model] == true or okc and (class == CLASS_MOTORCYCLE or class == CLASS_CYCLE)
        log(string.format("vehicle %s, class %s: the pet %s", model, tostring(class), if ride.open then "runs along" else "rides inside"))
    end
    return ride.open
end

local function in_mission(): boolean
    local api = (vise :: any).story
    if type(api) == "table" and type(api.is_mission_active) == "function" then
        local ok, active = pcall(api.is_mission_active)
        return ok and active == true
    end
    return false
end

local function face(ped, target)
    pcall(call, "TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", ped, target, 1500, 0.0, 0.0, 0.0)
end

local function follow(ped, target, gap: number)
    pcall(call, "TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,v3,f32,i32,f32,b,b,b,b,b->",
        ped, target, 0.8, -gap, 0.0, 3.0, -1, 1.5, true, false, true, false, false)
end

-- For the animals that would hunt: the player's own group, so neither side sees
-- an enemy, and no reactions of their own, only the tasks given here.
local PLAYER_GROUP, KEEP_GROUP = 0x6F0783F5, 31
local function calm(ped)
    step("calm animal")
    pcall(call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
    pcall(call, "PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, PLAYER_GROUP)
    pcall(call, "PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, KEEP_GROUP, true)
end

local function move(ped, x: number, y: number, z: number)
    pcall(call, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x, y, z, false, false, false, 0.0)
end

-- Snapping to the ground lifts a ped that is inside a building onto its roof.
-- True when that happened and it was put at x, y, z instead.
local function off_the_roof(ped, x: number, y: number, z: number): boolean
    local _, _, now = coords(ped)
    if not now or now < z + 2.5 then return false end
    log(string.format("ped was lifted to %.1f, back to %.1f", now, z))
    move(ped, x, y, z + 1)
    return true
end

-- sx, sy: a safe place at the same height, for when x, y is inside a wall
local function place(ped, x: number, y: number, z: number, sx: number, sy: number)
    move(ped, x, y, z)
    pcall(call, "ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", ped, false)
    off_the_roof(ped, sx, sy, z)
end

---------------------------------------------------------------------------
-- Choosing places
---------------------------------------------------------------------------
local function on_road(x, y, z): boolean
    local ok, r = pcall(call, "PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z)
    return ok and r == true
end

-- Every rescue uses real street-side places from the list, never random points:
-- the game's height map also gives heights over the sea, so random points ended
-- up in the water. Widens the search until something is found.
local function place_near(cx: number, cy: number, rmin: number, rmax: number, ax: number?, ay: number?): any
    for _, ring in { { rmin, rmax }, { rmin * 0.6, math.max(450, rmax * 1.3) }, { 60, math.max(900, rmax * 1.6) }, { 60, math.max(2500, rmax * 2) } } do
        local found = {}
        for i = 1, #PLACES - 2, 3 do
            local x, y = PLACES[i], PLACES[i + 1]
            local d = WorldNav.dist2d(x, y, cx, cy)
            if d >= ring[1] and d <= ring[2] and (not ax or WorldNav.dist2d(x, y, ax, ay) > 60) then
                table.insert(found, i)
            end
        end
        if #found > 0 then
            local i = found[math.random(#found)]
            return { x = PLACES[i], y = PLACES[i + 1], z = PLACES[i + 2] }
        end
    end
    return nil
end

-- The first thing hit from high above: a street, a yard, or a roof.
local FROM_ABOVE = { probe_offsets = { 400, 150, 50 }, fallback_heights = {}, use_approx_fallback = false, request_collision = false }
local function top_at(x: number, y: number, z: number): number?
    local gz, hit = WorldNav.resolve_ground_z(x, y, z, z, FROM_ABOVE :: any)
    return if hit then gz else nil
end

-- Exact standing place near a listed one, which is often the middle of a shop:
-- outdoors, at street level, flat and off the road. Only works once the area is
-- loaded. The second result says how it went, the third whether the ground is loaded.
local RINGS = { 0, 4, 8, 12, 16, 20, 25, 30 }
local function exact_spot(s, spread: number, tries: number): (any, string, boolean)
    pcall(call, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", s.x, s.y, s.z)
    -- street level: near the lowest of the ground around, since roofs only go up
    local hits, heights = 0, {}
    for _, rad in { 12, 20, 30 } do
        for i = 1, 8 do
            local a = i * math.pi / 4 + rad
            local z = top_at(s.x + math.cos(a) * rad, s.y + math.sin(a) * rad, s.z)
            if z then
                hits += 1
                if z > 0.5 then table.insert(heights, z) end -- the rest is under water
            end
        end
    end
    if hits < 12 or #heights < 4 then
        return nil, string.format("ground: %d points of 24, %d dry", hits, #heights), hits >= 12
    end
    table.sort(heights)
    local street = heights[4]

    local function open(x, y): number?
        local z = top_at(x, y, s.z)
        if not z or z < 0.5 or math.abs(z - street) > 1.8 then return nil end
        if on_road(x, y, z) and tries < 8 then return nil end
        for _, o in { { 1.2, 0 }, { -1.2, 0 }, { 0, 1.2 }, { 0, -1.2 } } do
            local side = top_at(x + o[1], y + o[2], s.z)
            if not side or math.abs(side - z) > 0.5 then return nil end
        end
        return z
    end

    -- nearest first; a wide spread (the pet) starts somewhere random inside it
    local first = 1
    if spread > 8 then
        while RINGS[first + 1] <= spread do first += 1 end
        first = math.random(first)
    end
    for n = 0, #RINGS - 1 do
        local rad = RINGS[(first - 1 + n) % #RINGS + 1]
        local turn = math.random() * math.pi * 2
        for i = 1, if rad == 0 then 1 else 8 do
            local a = turn + i * math.pi / 4
            local x, y = s.x + math.cos(a) * rad, s.y + math.sin(a) * rad
            local z = open(x, y)
            if z then
                return { x = x, y = y, z = z }, string.format("open ground, %.0f m from the listed place, street %.1f", rad, street), true
            end
        end
    end
    return nil, string.format("no open ground, street %.1f", street), true
end

---------------------------------------------------------------------------
-- State of the current rescue
---------------------------------------------------------------------------
local cast = NpcDirector.Director.new({ default_cleanup_mode = "delete" })
local blips = WorldNav.BlipTracker.new()
local case: any = nil        -- the rescue going on
local leaving: any = nil     -- owner and pet of the last one, until you walk away
local offers: any = nil
local visit: any = nil       -- a lost pet that came to you
local quiet_until = 0.0
local clock = 0.0
local lang_seen: string? = nil
local lang_at = 0.0

local objective: any = { id = 0, text = nil, at = -100, off = nil }

local function clear_objective()
    if objective.id ~= 0 then
        pcall(call, "VISE::_CLEAR_OBJECTIVE", "u32->b", objective.id)
    end
    objective.id, objective.text, objective.off = 0, nil, nil
end

-- A line for a while. The game hides it by itself after ms, but keeps the words
-- and goes on showing them on the map, so tick_speech clears them for good.
local function objective_for(text: string, ms: number): boolean
    clear_objective()
    local b = buffer.create(#text + 1)
    buffer.writestring(b, 0, text)
    local ok, id = pcall(call, "VISE::_SHOW_OBJECTIVE", "buf,i32->u32", b, ms)
    objective.id = if ok and type(id) == "number" then id else 0
    objective.off = clock + ms / 1000
    return objective.id ~= 0
end

-- Things said a moment later, in order.
local speech: { any } = {}

local function say_in(delay: number, msg: string, ms: number)
    table.insert(speech, { at = clock + delay, msg = msg, ms = ms })
end

local function tick_speech()
    if objective.off and clock >= objective.off then clear_objective() end
    while speech[1] and clock >= speech[1].at do
        local l = table.remove(speech, 1)
        say(l.msg, l.ms)
    end
end

local function set_objective(text: string)
    if objective.text == text and (objective.id ~= 0 or clock - objective.at < 10) then return end
    local changed = objective.text ~= text
    objective.text, objective.at, objective.off = text, clock, nil
    local b = buffer.create(#text + 1)
    buffer.writestring(b, 0, text)
    local ok, id = pcall(call, "VISE::_SHOW_OBJECTIVE", "buf,i32->u32", b, 0)
    objective.id = if ok and type(id) == "number" then id else 0
    -- the line is busy or missing: say it as a subtitle instead
    if objective.id == 0 and changed then pcall(function() vise.subtitle.show(text, 4000) end) end
end

-- The game's button prompt on an entity, made when you get close and taken
-- away when you leave. Returns true once when pressed.
local function drop_prompt(slot)
    if slot.prompt then Prompt.remove(slot.prompt) end
    slot.prompt, slot.prompt_text = nil, nil
end

local function use(slot, text: string, dist: number): boolean
    local reach = USE_DIST + (if slot.big then 1.4 else 0)
    if dist > reach + 1 or not exists(slot.ped) then
        drop_prompt(slot)
        return false
    end
    if slot.prompt and (slot.prompt_text ~= text or not Prompt.exists(slot.prompt)) then drop_prompt(slot) end
    -- a prompt already on screen keeps working until it goes away
    if dist > reach and not slot.prompt then return false end
    if not slot.prompt and clock - (slot.prompt_at or -10) > 2 then
        slot.prompt_at = clock
        step("button prompt")
        local id, err = Prompt.on(slot.ped, text, 0, 0, 0.6)
        slot.prompt, slot.prompt_text = id, text
        if err and not slot.prompt_logged then
            slot.prompt_logged = true
            log("prompt: " .. err)
        end
    end
    local pressed = slot.prompt ~= nil and Prompt.pressed(slot.prompt)
    if not pressed then
        local ok, k = pcall(vise.input.just_pressed, KEY_USE)
        pressed = ok and k == true
    end
    if pressed then drop_prompt(slot) end
    return pressed
end

---------------------------------------------------------------------------
-- Making peds. GET_CLOSEST_PED answers with one ped, so ask around the point.
---------------------------------------------------------------------------
local PROBES = { { 0, 0 }, { 2.5, 0 }, { -2.5, 0 }, { 0, 2.5 }, { 0, -2.5 }, { 5, 5 }, { -5, 5 }, { 5, -5 }, { -5, -5 } }
local function peds_near(x, y, z, _radius)
    local out, seen = {}, {}
    for _, o in PROBES do
        local b = buffer.create(16)
        local ok, hit = pcall(call, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            x + o[1], y + o[2], z, 8.0, true, true, b, false, false, false, false)
        if ok and hit == true then
            local h = buffer.readstring(b, 0, 16)
            if vise.native.handle_valid(h) and not seen[h] then
                seen[h] = true
                table.insert(out, h)
            end
        end
    end
    return out
end

-- The game makes a ped a moment after it was asked to. If the rescue ends in
-- between (or the wait runs out), that ped arrives with nobody to remove it, so
-- the spot is watched for a while and the late one is deleted.
local late: { any } = {}
local late_at = 0.0

local function watch_late(slot)
    table.insert(late, { model = slot.model, x = slot.spot.x, y = slot.spot.y, z = slot.spot.z, stop = clock + 10 })
end

local function tick_late()
    if #late == 0 or clock < late_at then return end
    late_at = clock + 0.5
    local mine = {}
    for _, h in cast:peds() do mine[h] = true end
    for i = #late, 1, -1 do
        local w = late[i]
        for _, h in peds_near(w.x, w.y, w.z, 8) do
            local okm, m = pcall(call, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
            local x, y, z = coords(h)
            if not mine[h] and okm and string.upper(tostring(m)) == string.upper(w.model)
                and x and WorldNav.dist3d(x, y, z, w.x, w.y, w.z) < 5 then
                cast:delete(h)
                w.stop = 0
                break
            end
        end
        if clock > w.stop then table.remove(late, i) end
    end
end

local finish -- defined below

-- slot = case.owner or case.pet: { model, spot, ped, busy, fails }
local function make(slot, label: string, name: string, heading: number?, done)
    if slot.busy or clock < (slot.retry or 0) then return end
    slot.busy = true
    local mine = case
    step("create " .. label .. " " .. slot.model)
    cast:spawn_async({
        model = slot.model, x = slot.spot.x, y = slot.spot.y, z = slot.spot.z, heading = heading or 0,
        invincible = true, block_non_temp_events = true, async_candidates = peds_near, timeout_ms = 6000,
    }, function(ped, err)
        slot.busy = false
        if case ~= mine then -- cancelled while it was loading
            if ped then cast:delete(ped) end
            return
        end
        if ped then
            slot.ped, slot.fails = ped, 0
            step("created " .. label)
            off_the_roof(ped, slot.spot.x, slot.spot.y, slot.spot.z)
            done(ped)
        else
            watch_late(slot)
            slot.fails = (slot.fails or 0) + 1
            slot.retry = clock + 2
            log(string.format("spawn of %s failed (%d): %s", label, slot.fails, tostring(err)))
            if slot.fails >= 4 then
                say(tr("spawn_fail", name))
                finish()
            end
        end
    end)
end

-- Settles the exact place of a slot when the player is near. It stays within a
-- few metres of the place on the map: the marker never jumps somewhere else.
local function settle(slot, d: number): boolean
    if slot.exact then return true end
    if clock < (slot.settle_at or 0) then return false end
    slot.settle_at = clock + 1
    slot.misses = (slot.misses or 0) + 1
    local s, why, loaded = exact_spot(slot.spot, slot.spread, slot.misses)
    if not s and d < 55 and slot.misses >= (if loaded then 12 else 8) then
        s, why = { x = slot.spot.x, y = slot.spot.y, z = slot.spot.z + 0.5 }, "listed place, " .. tostring(why)
    end
    if s then
        slot.moved = WorldNav.dist2d(s.x, s.y, slot.spot.x, slot.spot.y)
        slot.spot, slot.exact = s, true
        step(string.format("place found (%.1f, %.1f, %.1f) by %s", s.x, s.y, s.z, tostring(why)))
        return true
    end
    if slot.misses == 1 then step("place not loaded yet: " .. tostring(why)) end
    return false
end

---------------------------------------------------------------------------
-- Map
---------------------------------------------------------------------------
-- The way there is the player's own waypoint. VISE::_START_GPS_ROUTE crashed the
-- game on accept (fault inside PATH::_START_SCRIPTED_GPS_ROUTE), so it is not
-- used here, and neither is the gps_slot option of the blip helpers.
local way: any = nil

local function way_clear()
    local w = way
    way = nil
    if not w then return end
    -- leave it alone if the player has put their own waypoint somewhere else
    local ok, active = pcall(call, "MAP::IS_WAYPOINT_ACTIVE", "->b")
    if not ok or active ~= true then return end
    local okc, x, y = pcall(call, "MAP::_GET_WAYPOINT_COORDS", "->v3")
    if okc and type(x) == "number" and WorldNav.dist2d(x, y, w.x, w.y) < 8 then
        pcall(call, "MAP::SET_WAYPOINT_OFF", "->")
    end
end

local function way_set(x: number, y: number)
    step("waypoint")
    if pcall(call, "HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", x, y, 0.0, 0) then
        way = { x = x, y = y }
    end
end

local function map_clear()
    way_clear()
    blips:cleanup()
end

local function map_point(s)
    map_clear()
    step("map marker")
    blips:add_coord_blip(s.x, s.y, s.z, { color = WorldNav.COLORS.YELLOW, scale = 1.1 })
    way_set(s.x, s.y)
end

local function map_area(c)
    map_clear()
    local a = c.area
    way_set(a.x, a.y)
    step("map circle")
    blips:add_radius_blip(a.x, a.y, a.z, AREA_RADIUS, { color = WorldNav.COLORS.YELLOW })
    step("map done")
end

local function map_now()
    if not case then return end
    if case.area then map_area(case) else map_point(case.owner.spot) end
end

-- The circle is not centred on the pet, so the middle isn't always the answer.
local function make_area(c, s)
    local a, r = math.random() * math.pi * 2, math.random() * AREA_RADIUS * 0.6
    c.area = { x = s.x + math.cos(a) * r, y = s.y + math.sin(a) * r, z = s.z }
end

---------------------------------------------------------------------------
-- Starting and ending
---------------------------------------------------------------------------
local function dismiss()
    if not leaving then return end
    for _, h in { leaving.owner, leaving.pet } do cast:delete(h) end
    leaving = nil
end

function finish()
    table.clear(speech)
    if case then
        for _, slot in { case.owner, case.pet } do
            drop_prompt(slot)
            if slot.busy then watch_late(slot) end
        end
    end
    case, visit = nil, nil
    clear_objective()
    map_clear()
    cast:cleanup("delete")
    leaving = nil
end

local function pick(list) return list[math.random(#list)] end

-- Models this game doesn't have are left out; asked once each.
local has_model: { [string]: boolean } = {}
local function usable(k): { any }
    local out = {}
    for _, m in k.list do
        if has_model[m.h] == nil then
            local ok, v = pcall(call, "STREAMING::IS_MODEL_VALID", "u64->b", m.h)
            has_model[m.h] = not ok or v ~= false
            if not has_model[m.h] then log("this game has no model " .. m.h .. " (" .. m.pic .. ")") end
        end
        if has_model[m.h] then table.insert(out, m) end
    end
    return out
end

local function range(): any
    return RANGES[math.clamp(saved("range") // 1, 1, #RANGES)]
end

-- Where a request takes place, from where the player is now.
local function set_place(o, px: number?, py: number?)
    o.at, o.pet_at, o.dist = nil, nil, 0
    if not px or not py then return end
    local r = range()
    local a = place_near(px, py, r[1], r[2])
    local b = a and place_near(a.x, a.y, PET_MIN, PET_MAX, a.x, a.y)
    if a and b then
        o.at, o.pet_at, o.dist = a, b, WorldNav.dist2d(px, py, a.x, a.y)
    end
end

local function set_places()
    local me = player()
    local px, py
    if me then px, py = coords(me) end
    for _, o in offers do set_place(o, px, py) end
end

-- 3 requests, then 5, 7 and 9 from levels 3, 6 and 10 on. Each list mixes all the
-- unlocked kinds, with at least one from every level that unlocked something.
local function make_offers()
    local lv = level()
    local want = if lv >= 10 then 9 elseif lv >= 6 then 7 elseif lv >= 3 then 5 else 3
    local list, of_level, secret = {}, {}, nil
    for _, id in ORDER do
        local k = KINDS[id]
        local need = k.level or 1
        if lv >= need and #usable(k) > 0 then
            if k.secret then
                -- always there until the first time, then now and then
                if saved("secret") == 0 or math.random(4) == 1 then secret = k end
            else
                table.insert(list, k)
                of_level[need] = (of_level[need] or 0) + 1
            end
        end
    end
    local kinds = #list
    while #list > want do
        local i = math.random(#list)
        local need = list[i].level or 1
        if of_level[need] > 1 then
            of_level[need] -= 1
            table.remove(list, i)
        end
    end
    while kinds > 0 and #list < want do table.insert(list, list[math.random(kinds)]) end
    if lv >= 3 then
        for i = #list, 2, -1 do
            local j = math.random(i)
            list[i], list[j] = list[j], list[i]
        end
    end
    if secret then table.insert(list, math.random(#list + 1), secret) end
    offers = {}
    for _, k in list do
        local m = pick(usable(k))
        local o = pick(OWNERS)
        table.insert(offers, {
            kind = k, model = m.h, pic = m.pic, name = pick(m.names),
            owner = { model = o.h, pic = o.pic, name = pick(o.names) },
        })
    end
    set_places()
end

-- Past 300 m, every 100 m more to the owner is worth $20, and every 250 m one point.
local function pay_of(o): number
    return o.kind.pay + (level() - 1) * 50 + math.max(0, o.dist - 300) // 100 * 20
end

local function xp_of(o): number
    return o.kind.xp + math.min(20, math.max(0, o.dist - 300) // 250)
end

local function start(o)
    if in_mission() then say(tr("in_mission")) return end
    local me = player()
    local px, py, pz
    if me then px, py, pz = coords(me) end
    if not px then say(tr("no_ped")) return end
    if vise.native.resolve("VISE::_CREATE_PED") == nil then say(tr("no_vise")) return end
    if not o.at then set_place(o, px, py) end
    local a, b = o.at, o.pet_at
    if not a or not b then say(tr("no_spot")) return end
    local far = WorldNav.dist2d(px, py, a.x, a.y)
    finish()
    case = {
        stage = "owner", name = o.name, kind = o.kind, pay = pay_of(o), xp = xp_of(o), flees = o.kind.flees,
        pic = o.pic, person = o.owner, accepted = clock,
        -- a fair time for each part, from the distances on the map
        -- (nobody walks the long ones, so past 400 m it is the pace of a drive)
        par_talk = 60 + math.min(far, 400) / 5 + math.max(0, far - 400) / 12,
        par_back = 130 + WorldNav.dist2d(a.x, a.y, b.x, b.y) * 2 / 3 + o.kind.flees * 25,
        owner = { model = o.owner.model, spot = a, spread = 5 }, pet = { model = o.model, spot = b, spread = 18, big = o.kind.big },
    }
    offers = nil
    say(tr("accepted", o.name))
    log(string.format("rescue started: %s, owner (%.0f, %.0f), pet (%.0f, %.0f)", o.name, a.x, a.y, b.x, b.y))
    log(string.format("%s, %.0f m away, $%d, %d XP", o.pic, far, case.pay, case.xp))
    map_point(a)
    step("rescue on the map")
end

local function money(pathset: number, delta: number): number
    local ok, v = pcall(call, "VISE::_ADD_CASH", "u32,i64->i64", pathset, delta)
    return if ok and type(v) == "number" then v else -1
end

-- BuckMe when the player has an account with money in it, cash otherwise.
-- An empty BuckMe can't be told from one that was never opened, so it means cash.
-- Deposits use the game's own transaction (_BANK_CREDIT): writing the balance
-- directly makes the game refuse BuckMe until the next load.
local function pay_player(n: number): string?
    local bank = money(BANK, 0)
    if bank > 0 and vise.native.resolve("VISE::_BANK_CREDIT") ~= nil then
        local okr, room = pcall(call, "VISE::_BANK_ROOM", "->i64")
        if okr and type(room) == "number" and room >= n then
            local ok, took = pcall(call, "VISE::_BANK_CREDIT", "i64->i64", n)
            if ok and type(took) == "number" and took > 0 then
                log(string.format("paid $%d to BuckMe (had $%d)", took, bank))
                if took < n then money(WALLET, n - took) end
                return "bank"
            end
        end
    end
    local before = money(WALLET, 0)
    local after = money(WALLET, n)
    log(string.format("paid in cash: wallet $%d -> $%d (BuckMe $%d)", before, after, bank))
    return if after >= 0 then "cash" else nil
end

---------------------------------------------------------------------------
-- Reviews. Kept as numbers and names; the words are chosen when shown, so they
-- follow the game's language.
---------------------------------------------------------------------------
local KEEP = 30
local reviews: any, shown_reviews: any, shown_lang = nil, nil, ""

local function load_reviews(): any
    if not reviews then
        local ok, v = pcall(vise.storage.get, "reviews")
        reviews = {}
        if ok and type(v) == "table" then
            for _, r in ipairs(v) do
                if type(r) == "table" and type(r.score) == "number" and type(r.owner) == "string" and type(r.pet) == "string" then
                    table.insert(reviews, r)
                end
            end
        end
    end
    return reviews
end

-- 5 for both parts within a fair time. Up to 2 points go for a slow first talk
-- and up to 2.5 for a slow return, all of them at three times the fair time.
local function score_of(talk: number, back: number, par_talk: number, par_back: number): number
    local a = math.clamp((talk / par_talk - 1) / 2, 0, 1)
    local b = math.clamp((back / par_back - 1) / 2, 0, 1)
    return math.max(1, math.floor((5 - 2 * a - 2.5 * b) * 2 + 0.5) / 2)
end

local function add_review(c): number
    local talked = c.talked or clock
    local talk, back = talked - c.accepted, clock - talked
    local score = score_of(talk, back, c.par_talk, c.par_back)
    local okt, at = pcall(function() return (vise :: any).time.now() end)
    local list = load_reviews()
    local look, bad -- for the photo: the same person every time
    if score >= 4 and exists(c.owner.ped) then
        step("remember the owner's look")
        look, bad = Look.read(c.owner.ped)
        if not look then log("the owner's look can't be read: " .. tostring(bad)) end
    end
    table.insert(list, 1, {
        owner = c.person.name, owner_pic = c.person.pic, pet = c.name, pic = c.pic, score = score,
        model = c.pet.model, came = c.came, look = look,
        talk = math.floor(talk), back = math.floor(back), pay = c.pay, line = math.random(1, 60),
        slow = if talk / c.par_talk > back / c.par_back then "talk" else "back",
        at = if okt and type(at) == "number" then math.floor(at) else 0,
        photo_at = if score >= 4 and okt and type(at) == "number"
            then math.floor(at) + math.random(PHOTO_HOURS[1], PHOTO_HOURS[2]) * 120 else nil,
    })
    while #list > KEEP do table.remove(list) end
    shown_reviews = nil
    pcall(vise.storage.set, "reviews", list)
    log(string.format("review: %.1f, talk %.0f s (fair %.0f), return %.0f s (fair %.0f)", score, talk, c.par_talk, back, c.par_back))
    return score
end

local function points(n: number): string
    local s = string.format("%.1f", n)
    return (string.gsub(s, "%.", tr("decimal")))
end

local function length(s: number): string
    if s < 60 then return tr("secs", s) end
    if s < 3600 then return tr("mins", s // 60, s % 60) end
    return tr("hours", s // 3600, s % 3600 // 60)
end

local function review_text(r): string
    local set = if r.pic == "alien" then "alien" elseif r.score >= 4.5 then "great" elseif r.score >= 3.5 then "good"
        elseif r.score >= 2.5 then "fair_" .. (r.slow or "back") else "poor_" .. (r.slow or "back")
    local list = (TEXT[LANG].reviews or TEXT.en.reviews)[set] or TEXT.en.reviews.good
    local line = string.gsub(list[((r.line or 1) - 1) % #list + 1], "{pet}", (r.pet :: string))
    return (string.gsub(line, "{stars}", if r.score % 1 == 0 then string.format("%d", r.score) else points(r.score)))
end

local function show_reviews(): any
    if shown_reviews and shown_lang == LANG then return shown_reviews end
    shown_reviews, shown_lang = {}, LANG
    for _, r in load_reviews() do
        local okd, date = pcall(function() return (vise :: any).time.date(tr("date"), r.at) end)
        table.insert(shown_reviews, {
            owner = r.owner, owner_pic = r.owner_pic, name = r.pet, pic = r.pic, score = r.score, photo = r.photo == true,
            score_text = tr("score", points(r.score)), review = review_text(r),
            date = if okd and type(date) == "string" and (r.at or 0) > 0 then date else "",
            facts = {
                { tr("took_talk"), if r.came then "-" else length(r.talk or 0) }, { tr("took_back"), length(r.back or 0) }, { tr("reward"), "$" .. (r.pay or 0) },
            },
        })
    end
    return shown_reviews
end

local function average(): number?
    local list = load_reviews()
    if #list == 0 then return nil end
    local sum = 0
    for _, r in list do sum += r.score end
    return sum / #list
end

local function reward()
    local c = case
    step("reward")
    local paid = pay_player(c.pay)
    local before = level()
    pcall(vise.storage.set, "xp", xp() + c.xp) -- before the total, which old saves count from
    add_saved("total", 1)
    if c.kind.secret then add_saved("secret", 1) end
    add_saved(c.kind.stat, 1)
    if paid then add_saved("earned", c.pay) end
    local score = add_review(c)

    drop_prompt(c.owner)
    drop_prompt(c.pet)
    if exists(c.pet.ped) and exists(c.owner.ped) then follow(c.pet.ped, c.owner.ped, 1.0) end
    quiet_until = clock + 300 -- no pet turns up right after a rescue
    leaving = { owner = c.owner.ped, pet = c.pet.ped, x = c.owner.spot.x, y = c.owner.spot.y, at = clock }
    case = nil
    map_clear()

    -- the owner's thanks as subtitles, and once more on the objective line
    local me = player()
    if me and exists(c.owner.ped) then face(c.owner.ped, me) end
    local line = if paid then tr(if paid == "bank" then "done_bank" else "done", c.name, c.pay) else tr("done_nocash", c.name)
    log(said_as[line] or line)
    local shown = objective_for(line, 11000)
    say_in(0.3, if c.kind.secret and TEXT[LANG].thanks_alien then tr("thanks_alien") else tr("thanks1", c.name), 4500)
    say_in(5, tr("thanks2"), 5000)
    if not shown then say_in(10.2, line, 5000) end
    local later = if shown then 10.2 else 15.4
    say_in(later, tr("reviewed", c.person.name, points(score)), 5000)
    local lv = level()
    log(string.format("+%d XP: %d, level %d", c.xp, xp(), lv))
    if lv > before then
        say_in(later + 5.2, tr("rank", lv), 6000)
        local names = {}
        for _, id in ORDER do
            local k = KINDS[id]
            local need = k.level or 1
            if need > before and need <= lv and not k.secret then
                for _, m in usable(k) do
                    local n = tr(m.pic)
                    if not table.find(names, n) then table.insert(names, n) end
                end
            end
        end
        if #names > 0 then say_in(later + 11.4, tr("unlocked", table.concat(names, ", ")), 7000) end
        if before < TOP_LEVEL and lv >= TOP_LEVEL then say_in(later + 11.4, tr("unlock_secret"), 7000) end
    end
end

---------------------------------------------------------------------------
-- The owner waits at their place, and stays the same person until the end
---------------------------------------------------------------------------
local function tick_owner(c, me, px, py, pz): number
    local o = c.owner
    local d = WorldNav.dist2d(px, py, o.spot.x, o.spot.y)
    if o.ped and not exists(o.ped) then o.ped = nil; drop_prompt(o) end
    if o.ped then
        if d < 10 and clock - (o.faced or -10) > 4 then
            o.faced = clock
            face(o.ped, me)
        end
    elseif d < OWNER_SHOW and settle(o, d) then
        -- the marker goes from the building to the person, once
        if c.stage == "return" and c.area then
            c.area = nil -- the tag only gave the neighbourhood: here is the house
            map_point(o.spot)
        elseif o.moved and o.moved > 6 and c.stage == "owner" then
            map_point(o.spot)
        end
        o.moved = nil
        make(o, "owner", c.person.name, WorldNav.heading_between(o.spot.x, o.spot.y, px, py), function() end)
    end
    if o.ped then
        local x, y, z = coords(o.ped)
        if x then return WorldNav.dist3d(px, py, pz, x, y, z) end
    end
    return 9999
end

---------------------------------------------------------------------------
-- Looking for the pet
---------------------------------------------------------------------------
local function wander(p)
    step("pet wanders")
    NpcDirector.set_ambient_wander(p.ped, {
        x = p.spot.x, y = p.spot.y, z = p.spot.z, radius = 7, min_length = 1, time_between_walks = 5, keep_blocking = true,
    })
end

local function gap_of(c): number return if c.kind.big then 2.6 else 1.5 end

local function tick_search(c, me, px, py, pz, speed)
    local p = c.pet
    if p.ped and not exists(p.ped) then p.ped = nil; drop_prompt(p) end
    local x, y, z = p.spot.x, p.spot.y, p.spot.z
    if p.ped then
        local ax, ay, az = coords(p.ped)
        if ax then x, y, z = ax, ay, az end
    end
    local d = WorldNav.dist2d(px, py, x, y)

    if p.ped then
        -- out of the loaded world: put it back if it fell through
        if z < p.spot.z - 25 then place(p.ped, p.spot.x, p.spot.y, p.spot.z, p.spot.x, p.spot.y) end
    elseif d < PET_SHOW and settle(p, d) then
        make(p, "pet", c.name, math.random() * 6.2, function(ped)
            if c.kind.wild then calm(ped) end
            wander(p)
        end)
    end

    -- hot and cold, once a second so the line doesn't flicker
    if clock >= (c.hint_at or 0) then
        c.hint_at = clock + 1
        local key = "obj_far"
        if d < 14 then key = "obj_near" elseif d < 35 then key = "obj_hot" elseif d < 70 then key = "obj_warm"
        elseif d < 130 then key = "obj_cold" end
        set_objective(tr(key, c.name))
    end
    if not p.ped then return end
    local d3 = WorldNav.dist3d(px, py, pz, x, y, z)

    if use(p, tr("call", string.upper(c.name)), d3) then
        c.stage = "return"
        p.fleeing = nil
        step("pet follows")
        NpcDirector.clear_tasks(p.ped)
        if c.kind.wild then calm(p.ped) end
        follow(p.ped, me, gap_of(c))
        p.followed = clock
        c.area = nil
        say(tr("found", c.name))
        map_point(c.owner.spot)
        return
    end

    if p.fleeing then
        if clock > p.fleeing then
            p.fleeing = nil
            p.spot = { x = x, y = y, z = z }
            NpcDirector.clear_tasks(p.ped)
            wander(p)
        end
    elseif c.flees > 0 then
        local cat = c.kind.scare == "run"
        if (cat and d3 < 9 and speed > 2.6) or (not cat and d3 < 6) then
            c.flees -= 1
            p.fleeing = clock + (if cat then 4 else 5)
            drop_prompt(p)
            step("pet flees")
            NpcDirector.set_flee_from_player(p.ped, me)
            say(tr(if cat then "fled_cat" else "fled_hen", c.name), 3000)
            return
        end
    end
end

---------------------------------------------------------------------------
-- Bringing it back. In a vehicle the pet is only hidden, and comes out next to
-- you when you get out. It is never made anew: the game picks another coat each
-- time, so a new one would look like a different animal.
---------------------------------------------------------------------------
local function tick_return(c, me, px, py, pz, dt)
    local p = c.pet
    set_objective(tr("obj_return", c.name))
    if p.ped and not exists(p.ped) then p.ped = nil end

    -- where the player has just been: clear ground to bring the pet back to
    local trail = c.trail or {}
    c.trail = trail
    local newest = trail[#trail]
    if not newest or WorldNav.dist3d(px, py, pz, newest.x, newest.y, newest.z) > 3 then
        table.insert(trail, { x = px, y = py, z = pz })
        if #trail > 12 then table.remove(trail, 1) end
    end

    local driving = in_vehicle(me)
    local biking = driving and on_bike(me)
    if driving and not biking then
        c.ride = (c.ride or 0) + dt
        if c.ride > 1.5 and p.ped and not p.hidden then
            step("pet hidden for the ride")
            p.hidden = true
            NpcDirector.clear_tasks(p.ped)
            pcall(call, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.ped, false)
            say(tr("boarded", c.name), 3000)
        end
        return false
    end
    c.ride = 0

    local okh, h = pcall(call, "ENTITY::GET_ENTITY_HEADING", "h->f32", me)
    local bx, by = WorldNav.offset_from_heading(px, py, pz, if okh then h else 0, -3)
    if not p.ped then
        if not p.busy then
            p.spot, p.hidden = { x = bx, y = by, z = pz }, nil
            if clock >= (p.retry or 0) then log("the game removed the pet: making another, its coat may differ") end
        end
        make(p, "pet", c.name, if okh then h else 0, function(ped)
            if c.kind.wild then calm(ped) end
            follow(ped, me, gap_of(c))
            p.followed = clock
        end)
        return false
    end
    if p.hidden then
        step("pet out of the vehicle")
        p.hidden = nil
        place(p.ped, bx, by, pz, px, py)
        pcall(call, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.ped, true)
        follow(p.ped, me, gap_of(c))
        p.followed = clock
        return false
    end
    local x, y, z = coords(p.ped)
    if not x then return false end
    local d = WorldNav.dist3d(px, py, pz, x, y, z)
    -- Left behind: too far, or stuck (not moving while you are away). A fast bike
    -- outruns any pet, so then it may fall further behind until you slow down.
    if d < 12 or not p.at or WorldNav.dist2d(x, y, p.at.x, p.at.y) > 2 then p.at = { x = x, y = y, t = clock } end
    local fast = biking and (c.speed or 0) > 12
    local stuck = clock - p.at.t > 5
    if d > (if fast then 90 else 45) or stuck then
        local gap = if biking then 12 else 5
        local to = { x = px, y = py, z = pz }
        for i = #trail, 1, -1 do
            local away = WorldNav.dist2d(px, py, trail[i].x, trail[i].y)
            if away > 40 then break end
            to = trail[i]
            if away >= gap then break end
        end
        log(string.format("pet brought back from %.0f m%s", d, if stuck then ", it was stuck" else ""))
        place(p.ped, to.x, to.y, to.z, to.x, to.y)
        follow(p.ped, me, gap_of(c))
        p.followed, p.at = clock, nil
    elseif d > 5 and clock - (p.followed or 0) > 4 then
        follow(p.ped, me, gap_of(c))
        p.followed = clock
    end
    return d < 25
end

local function tick_case(dt)
    local c = case
    local me = player()
    if not me then return end
    local px, py, pz = coords(me)
    if not px then return end

    if in_mission() then
        c.mission = (c.mission or 0) + dt
        if c.mission > 3 then
            say(tr("mission_stop"))
            finish()
        end
        return
    end
    c.mission = 0

    -- walking is about 1.5 m/s, jogging and up scares cats
    if c.lx then
        local v = math.min(20, WorldNav.dist2d(px, py, c.lx, c.ly) / dt)
        c.speed = (c.speed or 0) * 0.8 + v * 0.2
    end
    c.lx, c.ly = px, py

    local od = tick_owner(c, me, px, py, pz)
    if case ~= c then return end

    if c.stage == "owner" then
        set_objective(if od < 15 then tr("obj_talk") else tr("obj_owner", c.name))
        if use(c.owner, tr("talk"), od) then
            c.stage, c.talked = "search", clock
            make_area(c, c.pet.spot)
            map_area(c)
            say(tr(c.kind.intro, c.name), 8000)
            if c.kind.intro2 then say_in(8.2, tr(c.kind.intro2), 9000) end
        end
    elseif c.stage == "search" then
        tick_search(c, me, px, py, pz, c.speed or 0)
    else
        local with_me = tick_return(c, me, px, py, pz, dt)
        if use(c.owner, tr("give", string.upper(c.name)), od) then
            if with_me then reward() else say(tr("wait_pet", c.name), 3000) end
        end
    end
end

---------------------------------------------------------------------------
-- A lost pet that comes to you. Only a few friendly kinds do, now and then, while
-- you are on foot and nothing else is going on. The time left is counted while you
-- play and saved, so short sessions add up.
---------------------------------------------------------------------------
local VISITORS = { "dog", "dog", "cat", "raccoon" } -- the dog twice: the likeliest
local PATIENCE = 75 -- seconds it stays around if you don't look at the collar

local function next_visit(): number
    return math.random(VISIT_MINUTES[1] * 60, math.max(VISIT_MINUTES[1], VISIT_MINUTES[2]) * 60)
end

local visit_in = -1.0
local visit_saved = 0.0

local function visit_reset()
    visit_in = next_visit()
    pcall(vise.storage.set, "visit_in", math.floor(visit_in))
end

local function visit_over()
    local v = visit
    visit = nil
    if not v then return end
    drop_prompt(v.pet)
    if v.pet.ped then cast:delete(v.pet.ped) end
end

local function wanted(me): boolean
    local ok, n = pcall(call, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me)
    return ok and type(n) == "number" and n > 0
end

-- Somewhere open around you, not right in front of your feet.
local function visit_try(me, px: number, py: number, pz: number): boolean
    local lv, kinds = level(), {}
    for _, id in VISITORS do
        local k = KINDS[id]
        if lv >= (k.level or 1) and #usable(k) > 0 then table.insert(kinds, id) end
    end
    if #kinds == 0 then return false end
    local home = place_near(px, py, 250, 900)
    if not home then return false end
    local spot
    for _ = 1, 3 do
        local s = exact_spot({ x = px, y = py, z = pz }, 25, 1)
        if s and math.abs(s.z - pz) < 3.5 and WorldNav.dist2d(px, py, s.x, s.y) > 14 then
            spot = s
            break
        end
    end
    if not spot then return false end
    local id = pick(kinds)
    local k = KINDS[id]
    local m, o = pick(usable(k)), pick(OWNERS)
    local v: any = {
        id = id, kind = k, pic = m.pic, name = pick(m.names), home = home, at = clock,
        dist = WorldNav.dist2d(px, py, home.x, home.y),
        person = { model = o.h, pic = o.pic, name = pick(o.names) },
        pet = { model = m.h, spot = spot, exact = true },
    }
    visit = v
    step("create visitor " .. m.h)
    cast:spawn_async({
        model = m.h, x = spot.x, y = spot.y, z = spot.z, heading = WorldNav.heading_between(spot.x, spot.y, px, py),
        invincible = true, block_non_temp_events = true, async_candidates = peds_near, timeout_ms = 6000,
    }, function(ped, err)
        if visit ~= v then
            if ped then cast:delete(ped) end
            return
        end
        if not ped then
            watch_late(v.pet)
            log("the visitor did not come: " .. tostring(err))
            visit = nil
            return
        end
        v.pet.ped, v.pet.followed = ped, clock
        off_the_roof(ped, spot.x, spot.y, spot.z)
        follow(ped, me, 1.5)
        visit_reset()
        log(string.format("a lost %s came: %s, home (%.0f, %.0f)", v.pic, v.name, home.x, home.y))
    end)
    return true
end

-- The collar was read: from here on it is a rescue with the search already done.
local function adopt(v, px: number, py: number)
    visit = nil
    offers = nil
    local far = WorldNav.dist2d(px, py, v.home.x, v.home.y)
    v.dist = far
    case = {
        stage = "return", came = true, name = v.name, kind = v.kind, pay = pay_of(v), xp = xp_of(v), flees = 0,
        pic = v.pic, person = v.person, accepted = clock, talked = clock,
        par_talk = 60, par_back = 150 + math.min(far, 400) * 2 / 3 + math.max(0, far - 400) / 6,
        owner = { model = v.person.model, spot = v.home, spread = 5 }, pet = v.pet,
    }
    make_area(case, v.home)
    say(tr("collar1", v.name, v.person.name), 6000)
    say_in(6.2, tr("collar2"), 6000)
    log(string.format("rescue started: %s, owner (%.0f, %.0f), it came by itself", v.name, v.home.x, v.home.y))
    map_area(case)
end

local function tick_visit(dt)
    if VISIT_MINUTES[2] <= 0 then return end
    local busy = case ~= nil or leaving ~= nil or Photo.active() or in_mission()
    local v = visit
    if visit_in < 0 then
        local ok, left = pcall(vise.storage.get, "visit_in")
        visit_in = if ok and type(left) == "number" and left >= 0 then math.min(left, VISIT_MINUTES[2] * 60) else next_visit()
    end
    if busy then
        if v then visit_over() end
        return
    end
    local me = player()
    if not me then return end
    local px, py, pz = coords(me)
    if not px then return end

    if not v then
        visit_in = math.max(0, visit_in - dt)
        if clock - visit_saved > 30 then
            visit_saved = clock
            pcall(vise.storage.set, "visit_in", math.floor(visit_in))
        end
        if visit_in > 0 or clock < quiet_until then return end
        visit_in = 15 -- the next try, if this one comes to nothing
        if App.is_open() or in_vehicle(me) or wanted(me) then return end
        visit_try(me, px, py, pz)
        return
    end

    local p = v.pet
    if not p.ped then return end -- on its way
    if not exists(p.ped) then
        visit_over()
        return
    end
    local x, y, z = coords(p.ped)
    if not x then return end
    local d = WorldNav.dist3d(px, py, pz, x, y, z)
    if v.gone then
        if d > 45 or clock > v.gone then visit_over() end
        return
    end
    if not v.met and d < 9 then
        v.met = clock
        say(tr("visit_" .. v.id), 6000)
    end
    if v.met and use(p, tr("collar"), d) then
        adopt(v, px, py)
        return
    end
    local since = clock - (v.met or v.at)
    if d > 60 or since > PATIENCE or in_vehicle(me) then
        step("the visitor goes its own way")
        drop_prompt(p)
        v.gone = clock + 40
        p.spot = { x = x, y = y, z = z }
        NpcDirector.clear_tasks(p.ped)
        wander(p)
    elseif d > 4 and clock - p.followed > 3 then
        follow(p.ped, me, 1.5)
        p.followed = clock
    end
end

---------------------------------------------------------------------------
-- The thank-you photo. It comes hours after a good rescue, by day (it is taken in
-- the light of the moment it is opened), and stays in the reviews.
---------------------------------------------------------------------------
local photo_check = 20.0

local function model_of(list: any, pic: string): string?
    for _, m in list do
        if m.pic == pic then return m.h end
    end
    return nil
end

local function tick_photo()
    if clock < photo_check then return end
    photo_check = clock + 10
    if case or visit or leaving or #speech > 0 or App.is_open() or Photo.active() or in_mission() or not player() then return end
    local okt, at = pcall(function() return (vise :: any).time.now() end)
    local okh, hour = pcall(call, "CLOCK::GET_CLOCK_HOURS", "->i32")
    if not okt or type(at) ~= "number" or not okh or hour < 8 or hour > 18 then return end
    local list = load_reviews()
    for i = #list, 1, -1 do
        local r = list[i]
        if type(r.photo_at) == "number" and not r.photo and at >= r.photo_at then
            r.photo, r.photo_at = true, nil
            shown_reviews = nil
            pcall(vise.storage.set, "reviews", list)
            photo_check = clock + 120 -- one at a time
            say(tr("photo_new", r.owner, r.pet), 8000)
            return
        end
    end
end

local function open_photo(i: number)
    local r = load_reviews()[i]
    if not r or not r.photo then return end
    local owner = model_of(OWNERS, r.owner_pic)
    local pet, big = r.model, false
    for _, k in KINDS do
        for _, m in k.list do
            if m.pic == r.pic then
                pet = pet or m.h
                big = k.big == true
            end
        end
    end
    if not owner or not pet then return end
    local lines = TEXT[LANG].photos or TEXT.en.photos
    Photo.open({
        owner = owner, pet = pet, big = big, button = tr("hint_close"), names = r.owner .. " & " .. r.pet,
        text = (string.gsub(lines[((r.line or 1) - 1) % #lines + 1], "{pet}", r.pet)),
        look = r.look,
        keep = function(look)
            r.look = look
            pcall(vise.storage.set, "reviews", load_reviews())
        end,
    })
end

Photo.setup({
    cast = cast, peds_near = peds_near, ground = top_at, unroof = off_the_roof, player = player, coords = coords,
    can = function(): string?
        local me = player()
        if not me then return "no_ped" end
        if case then return "photo_busy" end
        if in_mission() then return "in_mission" end
        if in_vehicle(me) or wanted(me) then return "photo_foot" end
        return nil
    end,
    log = log, step = step, say = function(key) say(tr(key), 6000) end,
})

local function detect_lang()
    local lang, from = LANGUAGE, "setting"
    if not TEXT[lang] then
        local ok, h = pcall(call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
        if not ok or type(h) ~= "number" then return end
        h = h % 4294967296
        lang = LANGUAGE_OF[h] or "en"
        from = string.format("game: 0x%08X%s", h, if LANGUAGE_OF[h] then "" else ", unknown, so English")
    end
    if lang_seen == lang then return end
    LANG, lang_seen = lang, lang
    Draw.letters(LETTERS[lang] or (if lang == "pl" or lang == "ru" then LETTERS.eu else nil))
    log("language: " .. lang .. " (" .. from .. ")")
end

---------------------------------------------------------------------------
-- The phone app (lib/paws_found_app.luau draws it from this)
---------------------------------------------------------------------------
local STEP = { owner = 1, search = 2, ["return"] = 3 }

-- portraits that share a name
local BREED = { hen_white = "hen", hen_red = "hen", rooster_white = "rooster", rooster_red = "rooster" }

local function app_model()
    if not case and not offers then make_offers() end
    local name = if case then case.name else ""
    local lv = level()
    local r = range()
    local avg = average()
    local m: any = {
        words = {
            title = tr("app"), tabs = { tr("tab_pets"), tr("tab_past"), tr("tab_me") }, pick = tr("app_pick"),
            steps = { tr("step1", if case then case.person.name else ""), tr("step2", name), tr("step3", name) },
            gps = tr("app_gps"), quit = tr("app_quit"), sure = tr("app_sure"), faster = tr("faster"),
            hint = tr("hint"), hint_read = tr("hint_read"), hint_back = tr("hint_back"), hint_close = tr("hint_close"), hint_set = tr("hint_set"),
            photo = tr("photo"), photo_see = tr("photo_see"),
            empty = tr("no_reviews"), average = if avg then tr("average", points(avg)) else "",
        },
        offers = {},
        history = show_reviews(),
        me = {
            level = tr("level", lv),
            progress = if lv >= TOP_LEVEL then 1 else xp() % XP_LEVEL / XP_LEVEL,
            next = if lv >= TOP_LEVEL then tr("top") else tr("next", XP_LEVEL - xp() % XP_LEVEL, lv + 1),
            setting = {
                label = tr("distance"), note = tr("far_pays"),
                value = if r[2] < 1000 then string.format("%d-%d m", r[1], r[2])
                    else points(r[1] / 1000) .. "-" .. points(r[2] / 1000) .. " km",
            },
            rows = {
                { label = tr("rating"), value = if avg then points(avg) else "-" },
                { label = tr("dogs"), value = tostring(saved("dogs")) },
                { label = tr("cats"), value = tostring(saved("cats")) },
                { label = tr("chickens"), value = tostring(saved("chickens")) },
                { label = tr("others"), value = tostring(saved("others")) },
                { label = tr("earned"), value = string.format("$%d", saved("earned")), money = true },
            },
        },
    }
    if case then
        local hidden = case.kind.secret and case.stage ~= "return"
        m.case = {
            -- a secret one keeps its picture and reward to itself until you find it
            pic = if hidden then "?" else case.pic, name = name, owner = case.person.name, owner_pic = case.person.pic,
            pay = if hidden then "$???" else "$" .. case.pay, step = STEP[case.stage],
        }
    else
        for _, o in offers do
            local far = if not o.at then "" elseif o.dist < 1000 then string.format("%d m", o.dist // 10 * 10)
                else points(o.dist / 1000) .. " km"
            if o.kind.secret then -- only the name and how far
                table.insert(m.offers, { pic = "?", name = o.name, breed = far, owner = "", pay = "", xp = "" })
                continue
            end
            if far ~= "" then far = ", " .. far end
            table.insert(m.offers, {
                pic = o.pic, name = o.name, breed = tr(BREED[o.pic] or o.pic), owner = o.owner.name .. far,
                pay = "$" .. pay_of(o), xp = "+" .. xp_of(o) .. " XP",
            })
        end
    end
    return m
end

App.setup({
    ready = function() return player() ~= nil end,
    label = function()
        detect_lang()
        return tr("app")
    end,
    model = app_model,
    -- distances count from where the app is opened
    opened = function()
        if offers and not case then set_places() end
    end,
    log = log,
    say = function(key) say(tr(key), 9000) end,
    get = function(key)
        local ok, v = pcall(vise.storage.get, key)
        return if ok then v else nil
    end,
    set = function(key, v) pcall(vise.storage.set, key, v) end,
    act = function(what, i)
        if what == "take" and offers and offers[i] then
            detect_lang()
            start(offers[i])
        elseif what == "range" then
            local n = math.clamp(saved("range") // 1, 1, #RANGES) % #RANGES + 1
            pcall(vise.storage.set, "range", n)
            log(string.format("request distance: %d to %d m", RANGES[n][1], RANGES[n][2]))
            if offers then set_places() end
        elseif what == "gps" then
            map_now()
        elseif what == "photo" then
            open_photo(i)
        elseif what == "quit" then
            finish()
            say(tr("gave_up"))
        end
    end,
})

---------------------------------------------------------------------------
log("v" .. VERSION .. " ready (phone app)")

vise.on_tick(function(dt)
    if not vise.native.available() then return end
    dt = if type(dt) == "number" and dt > 0 and dt < 0.5 then dt else 0.033
    clock += dt

    cast:tick(dt)
    blips:tick()
    tick_late()
    tick_speech()

    -- the language can be changed in the pause menu
    if clock >= lang_at then
        lang_at = clock + 5
        if player() then detect_lang() end
    end
    if case then tick_case(dt) end
    tick_visit(dt)
    tick_photo()
    App.tick(dt)
    Photo.tick(dt)

    if leaving then
        local me = player()
        local x, y
        if me then x, y = coords(me) end
        if x and (WorldNav.dist2d(x, y, leaving.x, leaving.y) > 60 or clock - leaving.at > 180) then dismiss() end
    end
end)

-- The libraries remove their own peds and map marks on reload.
pcall(function()
    vise.on_unload(function(reason)
        if reason == "shutdown" then
            App.shutdown()
            return
        end
        Photo.close("reload")
        App.unload()
        clear_objective()
        Prompt.remove_all()
    end)
end)
