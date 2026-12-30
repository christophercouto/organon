-- Portuguese and Spanish have every English string and keep its placeholders and option names. They load by the game's
-- language, or by the player's choice.
local Helpers = dofile("tools/tests/helpers.lua")

local function strings(folder, locale)
    local ns = {}
    local chunk = assert(loadfile(folder .. "/Locales/" .. locale .. ".lua"))
    ns.L, ns.locale = {}, locale
    if locale == "enUS" then chunk(folder, ns) return ns.L end
    ns.L = setmetatable({}, { __newindex = function(t, k, v) assert(rawget(t, k) == nil, "twice: " .. k); rawset(t, k, v) end })
    chunk(folder, ns)
    return ns.L
end

local function marks(text)
    local found = {}
    for mark in text:gmatch("%%[sd]") do found[#found + 1] = mark end
    return table.concat(found)
end

for _, folder in ipairs({ "Organon", "OrganonSynodia", "OrganonSynthesis" }) do
    local en = strings(folder, "enUS")
    for _, locale in ipairs({ "ptBR", "esMX" }) do
    local pt, where = strings(folder, locale), folder .. " " .. locale
    local names = { ["Sample"] = true }
    for key, value in pairs(en) do
        local translated = rawget(pt, key)
        -- three made-up item names in a preview have no name from Blizzard to use
        if key ~= "Torn Rat Tail" and key ~= "Crude Spear" then
            assert(translated and translated ~= "", where .. ", not translated: " .. key)
        end
        if translated then
            assert(marks(translated) == marks(value), where .. ", placeholders differ: " .. key)
            for name in key:gmatch("`(.-)`") do
                local wanted = rawget(pt, name)
                assert(wanted and translated:find("`" .. wanted .. "`", 1, true), where .. ", option name differs: " .. name)
            end
        end
    end
    for key in pairs(pt) do assert(rawget(en, key), where .. ", no such English string: " .. key) end
    end
end

-- ptPT only rewords lines that ptBR has, and keeps their placeholders
for _, folder in ipairs({ "Organon", "OrganonSynodia", "OrganonSynthesis" }) do
    local br, space = strings(folder, "ptBR"), { locale = "ptPT", L = {} }
    assert(loadfile(folder .. "/Locales/ptPT.lua"))(folder, space)
    for key, value in pairs(space.L) do
        local brazilian = rawget(br, key)
        assert(brazilian, folder .. " ptPT, no such line: " .. key)
        assert(marks(value) == marks(brazilian), folder .. " ptPT, placeholders differ: " .. key)
        for name in key:gmatch("`(.-)`") do
            local wanted = space.L[name] or br[name]
            assert(value:find("`" .. wanted .. "`", 1, true), folder .. " ptPT, option name differs: " .. name)
        end
    end
end

local function loaded(folder, locale, saved, with)
    local game, space = Helpers.load(folder, { locale = locale, saved = saved, with = with })
    return space, game
end
-- by itself: the game's language, and English where there is no translation
assert(loaded("Organon", "ptBR").L["Close"] == "Fechar", "Portuguese on a Portuguese client")
assert(loaded("Organon", "ptBR").L["Open Organon settings"]:find("configurações", 1, true), "Brazilian by itself")
assert(loaded("Organon", "esMX").L["Close"] == "Cerrar", "Spanish on a Latin American client")
assert(loaded("Organon", "enUS").L["Close"] == "Close", "English elsewhere")
assert(loaded("Organon", "frFR").L["Close"] == "Close", "English where there is no translation")
assert(loaded("Organon", "esMX").WaylaidCrates.WritItem("Libranza del artesano: Sobrehombros de cuero oscuro")
    == "Sobrehombros de cuero oscuro", "Spanish writ name")

-- the player's choice wins over the game's language, names read while loading included
local portugal = loaded("Organon", "enUS", { OrganonDB = { language = "ptPT" } })
assert(portugal.L["Open Organon settings"]:find("definições", 1, true), "European when chosen")
assert(portugal.L["Close"] == "Fechar", "with the lines it shares with Brazil")
assert(portugal.JunkWindow.VISIBILITIES[4].label == "Ao passar o rato" and portugal.JunkLists.VIEWS[3].label == "Marcados para guardar",
    "names read while loading")
assert(loaded("Organon", "ptBR", { OrganonDB = { language = "enUS" } }).L["Close"] == "Close", "English when chosen")
assert(loaded("Organon", "ptBR", { OrganonDB = { language = "auto" } }).L["Close"] == "Fechar", "auto follows the game")

-- Synodia follows Organon's choice, and without Organon offers its own
local alone = loaded("OrganonSynodia", "enUS", { OrganonSynodiaDB = { language = "esMX" } })
assert(alone.L["Window Scale"] == "Escala de la ventana", "Synodia alone, chosen")
local offered
alone.db = { language = "esMX" }
for _, section in ipairs(alone.Options.Build()) do
    for _, option in ipairs(section.options) do offered = offered or option.id == "language" end
end
assert(offered, "Synodia alone offers the choice")
local beside = loaded("OrganonSynodia", "enUS", { OrganonDB = { language = "ptPT" } }, "Organon")
assert(beside.L["Type /reload for a change to take full effect."]:find("Escreva", 1, true), "Organon's choice counts")

-- the choice is on the Locale page, on any client
local home, game = loaded("Organon", "enUS")
Helpers.fire(game, "ADDON_LOADED", "Organon")
Helpers.fire(game, "PLAYER_LOGIN")
assert(home.db.language == "auto", "automatic until chosen")
home.SettingsWindow.Show("Locale")
Helpers.hoverAll(home.SettingsWindow.GetFrame())
assert(table.concat(Helpers.texts(home.SettingsWindow.GetFrame()), "\n"):find("\nLanguage\n", 1, true), "language choice")

-- each toc loads saved settings before the files, or the choice could not be read
for _, folder in ipairs({ "Organon", "OrganonSynodia", "OrganonSynthesis" }) do
    local toc = io.open(folder .. "/" .. folder .. ".toc"):read("*a")
    assert(toc:find("## LoadSavedVariablesFirst: 1", 1, true), folder .. ": saved settings first")
end

-- a Portuguese writ is read, and its item found by the name the game gives it
local env, pt = Helpers.load("Organon", { locale = "ptBR" })
pt.db = { tooltips = {} }
env.C_Item = { GetItemNameByID = function(id) return id == 4252 and "Omoplatas de Couro Escuro" or nil end }
local Crates = pt.WaylaidCrates
local item = Crates.WritItem("Escritura do Artífice: Omoplatas de Couro Escuro")
assert(item == "Omoplatas de Couro Escuro", "writ name")
assert(Crates.ResolveItemID(item) == 4252, "writ item")
print("PASS: Portuguese and Spanish strings and writs")
