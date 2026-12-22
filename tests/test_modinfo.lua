-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks mod.info, workshop.txt, and preview.png against pz-tools' docs/WORKSHOP-PAGE.md: the fields the house rules
-- ask for, that every poster= and icon= file exists where the game looks for it, image sizes, and that mod.info's
-- name and description match the Workshop title and intro. Run tests/run-tests.ps1. Whether the images look right
-- in the game's Mods screen is for TESTING.md.
local repo = (arg[0]:gsub("\\", "/"):match("^(.*)/tests/[^/]+$")) or "."
local modDir = repo .. "/Contents/mods/SnackDineGorge"

local count, fails = 0, 0
local function check(name, ok)
    count = count + 1
    if ok then print("ok   " .. name) else fails = fails + 1; print("FAIL " .. name) end
end

local function readFile(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    return text
end

local function lines(text)
    local out = {}
    for line in (text or ""):gmatch("[^\r\n]+") do out[#out + 1] = line end
    return out
end

-- Width and height from a PNG's IHDR chunk, or nil if it isn't a PNG.
local function pngSize(data)
    if not data or #data < 24 or data:sub(1, 8) ~= "\137PNG\r\n\26\n" or data:sub(13, 16) ~= "IHDR" then return nil end
    local function u32(i)
        local a, b, c, d = data:byte(i, i + 3)
        return ((a * 256 + b) * 256 + c) * 256 + d
    end
    return u32(17), u32(21)
end

-- mod.info: key -> list of values, for lines that start with the key.
local info = {}
local infoText = readFile(modDir .. "/42/mod.info")
check("42/mod.info found", infoText ~= nil)
for _, line in ipairs(lines(infoText)) do
    local key, value = line:match("^(%w+)=(.*)$")
    if key then
        info[key] = info[key] or {}
        table.insert(info[key], value)
    end
end
local function one(key)
    return info[key] and #info[key] == 1 and info[key][1] or nil
end

check("id=SnackDineGorge, the mod folder's name", one("id") == "SnackDineGorge")
check("author=Fungusfriend", one("author") == "Fungusfriend")
check("url= is the GitHub repo", one("url") == "https://github.com/Fungusfriend/snack-dine-gorge")
check("versionMin is <build>.<major>", (one("versionMin") or ""):match("^%d+%.%d+$") ~= nil)
check("one description= line", one("description") ~= nil)

-- The parser matches a line by the first key it contains, so values must not contain another key's text.
for _, key in ipairs({ "name", "description", "poster", "icon", "url", "author" }) do
    for _, value in ipairs(info[key] or {}) do
        local clean = true
        for _, other in ipairs({ "name=", "poster=", "description=", "id=", "require=" }) do
            if value:find(other, 1, true) then clean = false end
        end
        check(key .. "= value contains no other key", clean)
    end
end

-- poster= and icon=: lowercase, unique to the mod, and found in 42/ or common/.
local function findImage(name)
    return readFile(modDir .. "/42/" .. name) or readFile(modDir .. "/common/" .. name)
end
for _, key in ipairs({ "poster", "icon" }) do
    check("has a " .. key .. "= line", info[key] ~= nil)
    for _, name in ipairs(info[key] or {}) do
        check(key .. "=" .. name .. " is lowercase", name == name:lower())
        check(key .. "=" .. name .. " is named after the mod", name:find("^snackdinegorge_") ~= nil)
        local w, h = pngSize(findImage(name))
        check(key .. "=" .. name .. " is a PNG in 42/ or common/", w ~= nil)
        if key == "icon" then
            check("icon is 32x32 (" .. tostring(w) .. "x" .. tostring(h) .. ")", w == 32 and h == 32)
        else
            check("poster is square (" .. tostring(w) .. "x" .. tostring(h) .. ")", w ~= nil and w == h)
        end
    end
end

-- workshop.txt: title and intro match mod.info, and Steam's limits.
local workshop = lines(readFile(repo .. "/workshop.txt"))
check("workshop.txt found", #workshop > 0)
local title, description = nil, {}
for _, line in ipairs(workshop) do
    title = title or line:match("^title=(.*)$")
    local d = line:match("^description=(.*)$")
    if d then description[#description + 1] = d end
end
check("mod.info name= matches the Workshop title", title ~= nil and one("name") == title)
check("mod.info description= matches the Workshop intro", description[1] ~= nil and one("description") == description[1])
check("Workshop title under 128 characters", title ~= nil and #title < 128)
local joined = table.concat(description, "\n")
-- Steam counts characters; this counts bytes, which is never fewer, so a pass here is a pass there.
check("Workshop description under 7800 characters (" .. #joined .. " bytes)", #joined < 7800)

-- Images the page embeds from this repo's main branch: each file exists here, so it's there once this is merged.
local rawPrefix = "https://raw.githubusercontent.com/Fungusfriend/snack-dine-gorge/main/"
for _, line in ipairs(description) do
    for url in line:gmatch("%[img%](.-)%[/img%]") do
        if url:sub(1, #rawPrefix) == rawPrefix then
            local file = url:sub(#rawPrefix + 1)
            check("embedded image " .. file .. " is in the repo", pngSize(readFile(repo .. "/" .. file)) ~= nil)
        end
    end
end

-- preview.png: what the game's uploader accepts (SteamWorkshopItem.validatePreviewImage).
local preview = readFile(repo .. "/preview.png")
local pw, ph = pngSize(preview)
check("preview.png is a PNG", pw ~= nil)
check("preview.png is 256x256 or 512x512", pw == ph and (pw == 256 or pw == 512))
check("preview.png is at most 1,024,000 bytes", preview ~= nil and #preview <= 1024000)

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
