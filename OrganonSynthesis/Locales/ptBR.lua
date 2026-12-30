-- Synthesis: Portuguese, as Brazil writes it, and what a ptBR client shows by itself. ptPT.lua holds the lines
-- Portugal words differently. Blizzard's own terms are kept as the client writes them.
local _, ns = ...
if ns.locale ~= "ptBR" and ns.locale ~= "ptPT" then return end
local L = ns.L

L["Synthesis"] = "Synthesis"
L["Flavour"] = "Estilo"
L["Make Room Overlay Flavour"] = "Estilo do Painel Abrir Espaço"
L["How the Make Room Overlay looks. What it does stays the same:\n* Blizzard: action bar slots, as Organon comes\n* FlareUI: round slots with a bronze rim\n* EllesmereUI: its own item slots, in your theme and font\nThe overlay itself is turned on under Bags & Looting."] = "A aparência do Painel Abrir Espaço. O que ele faz não muda:\n* Blizzard: espaços da barra de ações, como o Organon vem\n* FlareUI: espaços redondos com aro de bronze\n* EllesmereUI: os espaços de item dele, no seu tema e fonte\nO painel é ativado em Bolsas e saque."
L["FlareUI and EllesmereUI apply only while that addon is loaded. Otherwise the overlay keeps Blizzard's look."] = "FlareUI e EllesmereUI só se aplicam com esse addon carregado. Caso contrário, o painel mantém a aparência da Blizzard."
L["Match Organon to the interface you use."] = "Adapte o Organon à interface que usa."
L["Looking For Group Flavour"] = "Estilo do Procurando grupo"
L["How the parts Synodia adds to the Looking For Group window look:\n* Blizzard: as Synodia comes\n* EllesmereUI: the filters, the Players list and the categories match its Looking For Group skin"] = "A aparência das partes que o Synodia adiciona à janela Procurando grupo:\n* Blizzard: como o Synodia vem\n* EllesmereUI: os filtros, a lista de jogadores e as categorias combinam com o visual dele para o Procurando grupo"
L["Needs Synodia and EllesmereUI, with EllesmereUI's own Looking For Group skin on."] = "Precisa do Synodia e do EllesmereUI, com o visual de Procurando grupo do próprio EllesmereUI ativado."
