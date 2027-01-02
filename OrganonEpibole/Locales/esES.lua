-- Epibole: Spanish, only where Spain words it differently from esMX.lua, which has already run. An esES client gets it by
-- itself. Blizzard's own terms are kept as that client writes them.
local _, ns = ...
if ns.locale ~= "esES" then return end
local L = ns.L

L["Click a key button, then press a key or a mouse button on it. Right-click a key to clear it, or the name for more options."] = "Haz clic en un botón de tecla y luego pulsa una tecla o un botón del ratón sobre él. Haz clic derecho en una tecla para quitarla, o en el nombre para más opciones."
L["Press a Key"] = "Pulsa una tecla"
L["Macros & Trinkets"] = "Macros y alhajas"
L["Trinket 1"] = "Alhaja 1"
L["Trinket 2"] = "Alhaja 2"
L["Add Binding"] = "Añadir atajo"
L["Runs your macro while you point at a unit. Write [@mouseover] in the macro to have it act on that unit."] = "Ejecuta tu macro mientras el cursor está sobre una unidad. Escribe [@ratónover] en la macro para que actúe sobre esa unidad."
L["No spells bound yet. Add one, or drag it here from your spellbook."] = "Aún no hay hechizos con atajo. Añade uno o arrástralo aquí desde tu libro de hechizos."
L["Open your spellbook, point at a spell and press the key you want for it. Go on to the next spell, and press Escape when you are done."] = "Abre tu libro de hechizos, apunta a un hechizo y pulsa la tecla que quieras para él. Sigue con el próximo y pulsa Escape al terminar."
L["For a mouse button, click the binding's row here instead."] = "Para un botón del ratón, haz clic aquí en la fila del atajo."
L["Point at a spell in your spellbook and press a key. Escape to finish."] = "Apunta a un hechizo de tu libro de hechizos y pulsa una tecla. Escape para terminar."
L["While your pointer is on a unit frame, a nameplate or a character in the world, the keys and mouse buttons below cast on that unit, and your target stays as it is. Away from units, the same keys do what they always do. On nameplates and characters, healing spells leave their keys alone over enemies, attacks leave theirs alone over friends, and plain left and right clicks stay as they are."] = "Con el cursor sobre un marco de unidad, una placa de nombre o un personaje en el mundo, las teclas y los botones del ratón de abajo lanzan sobre esa unidad, y tu objetivo no cambia. Lejos de las unidades, las mismas teclas hacen lo de siempre. En placas y personajes, los hechizos de sanación dejan libres sus teclas sobre enemigos, los ataques dejan libres las suyas sobre aliados, y los clics simples izquierdo y derecho no cambian."
L["Clicks set in Blizzard's own Click Cast Bindings come first."] = "Los clics definidos en los Atajos de lanzamiento con clic de Blizzard tienen prioridad."
