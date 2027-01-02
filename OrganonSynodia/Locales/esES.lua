-- Synodia: Spanish, only where Spain words it differently from esMX.lua, which has already run. An esES client gets it by
-- itself. Blizzard's own terms are kept as that client writes them.
local _, ns = ...
if ns.locale ~= "esES" then return end
local L = ns.L

L["Makes the Looking For Group window wider on every tab. The Group Browser shows Groups and Players side by side, with Send Message and Group Invite at the top. Create Listing keeps its categories in view."] = "Ensancha la ventana Buscar grupo en todas las pestañas. El Buscador de grupo muestra Grupos y Jugadores lado a lado, con Enviar mensaje e Invitar al grupo arriba. Crear actividad mantiene las categorías a la vista."
L["Every listing still shows only once. The rows and their right-click menu stay as they are. A player's tooltip also shows their zone."] = "Cada actividad sigue apareciendo una sola vez. Las filas y su menú de clic derecho no cambian. La descripción de un jugador también muestra su zona."
L["The toggles only hide listings from the results. They do not change what the game searches for."] = "Los botones solo ocultan actividades de los resultados. No cambian lo que busca el juego."
L["The side of the Group Browser the Groups are on. Players take the other side, and the filter toggles move with their list."] = "El lado del Buscador de grupo donde están los Grupos. Los Jugadores van al otro, y los filtros se mueven con su lista."
L["Which filters are added to the Group Browser's gear menu, under `Show All Level Ranges`:\n* Playstyle: only listings of the playstyle you pick, groups and players alike\n* No Bosses Defeated: only groups that have not defeated a boss yet. Players are not affected\n`Reset filters` is added with them. It clears every filter you picked in the Group Browser, but none of the options on this page."] = "Qué filtros se añaden al menú de engranaje del Buscador de grupo, debajo de `Todos los rangos de nivel`:\n* Estilo de juego: solo actividades del estilo elegido, de grupos y de jugadores\n* Sin jefes derrotados: solo grupos que aún no han derrotado a ningún jefe. No afecta a Jugadores\n`Reiniciar filtros` se añade con ellos. Borra todos los filtros elegidos en el Buscador de grupo, pero ninguna opción de esta página."
L["Clears the filters you picked in the Group Browser each time you log in. While this is off, they are remembered."] = "Borra los filtros elegidos en el Buscador de grupo cada vez que entras al juego. Con esto desactivado, se recuerdan."
L["Hide Delisted Listings"] = "Ocultar actividades retiradas"
L["Hides the greyed-out listings, groups and players alike, that were taken down since your search. Your own listing is never hidden."] = "Oculta las actividades en gris, de grupos y de jugadores, retiradas después de tu búsqueda. Tu propia actividad nunca se oculta."
L["A listing taken down while you look at the list is hidden once your pointer leaves the window and no row is selected."] = "Una actividad retirada mientras ves la lista se oculta cuando el ratón sale de la ventana y no hay ninguna fila seleccionada."
L["Carry offered"] = "Se ofrece ayuda"
L["Show All Level Ranges"] = "Todos los rangos de nivel"
L["Reset filters"] = "Reiniciar filtros"
L["Delisted"] = "Retirada"
L["Looking For Group: more filters for the Group Browser."] = "Buscar grupo: más filtros para el Buscador de grupo."
L["The game hides listings from addons in here. They come back when you leave."] = "Aquí el juego oculta las actividades a los addons. Vuelven cuando salgas."
L["Pick a category to start a listing"] = "Elige una categoría para crear una actividad"
L["How the parts Synodia adds to the Looking For Group window look:\n* Automatic: matches the interface addon you have loaded\n* Blizzard: as Synodia comes"] = "Cómo se ven las partes que Synodia añade a la ventana Buscar grupo:\n* Automático: combina con el addon de interfaz que tienes cargado\n* Blizzard: como viene Synodia"
