--!nonstrict
-- Paws & Found: remembers how an owner looks (used by paws_and_found.luau)
--
-- The game dresses every ped of a model at random: face, hair and clothes. A look is
-- the list of pieces a ped has on, body included, so it can be saved and put on
-- another ped of the same model later. Follows the outfit recipes of VISE's cookbook.
--
-- look = { o = the model's outfit (hash), i = the pieces, 16 hex digits each, joined }

local Look = {}

local call = vise.native.call
local NO_ITEM = "0x0000000000000000"
local REFUSED = string.rep("\0", 16) -- an empty request
local GIVE_UP = 5 -- seconds for the pieces to stream in

local function release(coll: any)
    if coll then pcall(call, "MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", coll) end
end

local function collection(): any
    local ok, c = pcall(call, "MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
    return if ok and type(c) == "number" and c ~= -1 then c else nil
end

function Look.valid(look: any): boolean
    return type(look) == "table" and type(look.o) == "number" and type(look.i) == "string"
        and #look.i >= 16 and #look.i % 16 == 0 and not string.find(look.i, "%X")
end

-- What a ped has on now; nil and why when it can't be read.
function Look.read(ped: any): (any, string?)
    local ok, outfit = pcall(call, "PED::_GET_EQUIPPED_OUTFIT_FOR_PED", "h->u32", ped)
    if not ok or type(outfit) ~= "number" or outfit == 0 then return nil, "no outfit" end
    local coll = collection()
    if not coll then return nil, "no collection" end
    local items = {}
    local fine, err = pcall(function()
        if not call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", ped, coll) then return end
        for i = 0, 99 do
            local item = call("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", coll, i)
            if type(item) ~= "string" or item == NO_ITEM then break end
            table.insert(items, string.sub("0000000000000000" .. string.sub(item, 3), -16))
        end
    end)
    release(coll)
    if not fine then return nil, tostring(err) end
    local look = { o = outfit, i = table.concat(items) }
    -- a ped still being dressed has only a few pieces
    if #items < 8 or not Look.valid(look) then return nil, #items .. " pieces" end
    return look, nil
end

-- Puts a saved look on a ped: call Look.tick(job, dt) until it is no longer "busy",
-- and Look.done(job) once the ped is gone (its clothes stay loaded until then).
function Look.start(ped: any, model: string, look: any): any
    local job: any = { ped = ped, look = look, stage = "stream", t = 0 }
    local ok, req = pcall(call, "VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", model, look.o)
    if ok and type(req) == "string" and req ~= REFUSED then
        job.request = req
    else
        job.stage, job.why = "failed", if ok then "the outfit was refused" else tostring(req)
    end
    return job
end

local function step(job: any)
    if job.stage == "stream" then
        if not call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", job.request) then return end
        job.coll = collection()
        if not job.coll then error("no collection", 0) end
        for at = 1, #job.look.i, 16 do
            local item = "0x" .. string.sub(job.look.i, at, at + 15)
            -- all or nothing: without one of the body's pieces the ped would lose it
            if not call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", job.coll, item) then
                error("piece " .. item .. " was refused", 0)
            end
        end
        if not call("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", job.coll) then error("the load was refused", 0) end
        job.stage = "load"
    elseif job.stage == "load" then
        job.appearance = job.appearance or call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", job.coll)
        if not call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", job.appearance) then return end
        call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", job.ped, job.appearance, false)
        release(job.coll)
        job.coll = nil
        job.stage = "on"
    end
end

-- "busy", "on" or "failed" (job.why says why)
function Look.tick(job: any, dt: number): string
    if job.stage == "on" or job.stage == "failed" then return job.stage end
    job.t += dt
    local ok, err = pcall(step, job)
    if ok and job.stage ~= "on" and job.t > GIVE_UP then ok, err = false, "too slow (" .. job.stage .. ")" end
    if not ok then
        release(job.coll)
        job.coll, job.stage, job.why = nil, "failed", tostring(err)
    end
    return if job.stage == "on" or job.stage == "failed" then job.stage else "busy"
end

function Look.done(job: any)
    if not job then return end
    release(job.coll)
    if job.request then pcall(call, "MISC::_RELEASE_OUTFIT_REQUEST", "h->", job.request) end
    job.coll, job.request = nil, nil
end

return Look
