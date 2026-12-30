-- Synthesis: the language its text is shown in. Runs before the locale files: the .toc asks for saved settings to load
-- first (LoadSavedVariablesFirst), so the player's choice is known by then. "auto" follows the game.
local _, ns = ...

local saved = OrganonDB and OrganonDB.language
ns.locale = (saved and saved ~= "auto") and saved or GetLocale()
