-- Akos: Spanish, only where Spain words it differently from esMX.lua, which has already run. An esES client gets it by
-- itself. Blizzard's own terms are kept as that client writes them.
local _, ns = ...
if ns.locale ~= "esES" then return end
local L = ns.L

L["Choose what each click on a square casts. Automatic follows your class: left for magic or curse, right for poison or disease, Shift for the lighter cast, middle for Anti-Venom. Potions and racials only work on your own square. Move the squares in Edit Mode."] = "Elige qué lanza cada clic en un cuadro. Automático sigue tu clase: izquierdo para magia o maldición, derecho para veneno o enfermedad, Mayús para el hechizo más ligero, botón central para Antídoto. Las pociones y las habilidades raciales solo funcionan en tu propio cuadro. Mueve los cuadros en el Modo edición."
L["Automatic follows your class: left for magic or curse, right for poison or disease, Shift for the lighter cast, middle for Anti-Venom. Potions and racials only work on your own square."] = "Automático sigue tu clase: izquierdo para magia o maldición, derecho para veneno o enfermedad, Mayús para el hechizo más ligero, botón central para Antídoto. Las pociones y las habilidades raciales solo funcionan en tu propio cuadro."
L["Move the squares in Edit Mode."] = "Mueve los cuadros en el Modo edición."
