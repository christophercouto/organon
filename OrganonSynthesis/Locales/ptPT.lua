-- Synthesis: European Portuguese, only where it differs from ptBR.lua, which has already run. The player picks it in the
-- settings.
local _, ns = ...
if ns.locale ~= "ptPT" then return end
local L = ns.L

L["How the Make Room Overlay looks. What it does stays the same:\n* Blizzard: action bar slots, as Organon comes\n* FlareUI: round slots with a bronze rim\n* EllesmereUI: its own item slots, in your theme and font\nThe overlay itself is turned on under Bags & Looting."] = "O aspeto do Painel Abrir Espaço. O que ele faz não muda:\n* Blizzard: espaços da barra de ações, como o Organon vem\n* FlareUI: espaços redondos com aro de bronze\n* EllesmereUI: os espaços de item dele, no seu tema e tipo de letra\nO painel ativa-se em Bolsas e saque."
L["FlareUI and EllesmereUI apply only while that addon is loaded. Otherwise the overlay keeps Blizzard's look."] = "FlareUI e EllesmereUI só se aplicam com esse addon carregado. Caso contrário, o painel mantém o aspeto da Blizzard."
L["How the parts Synodia adds to the Looking For Group window look:\n* Blizzard: as Synodia comes\n* EllesmereUI: the filters, the Players list and the categories match its Looking For Group skin"] = "O aspeto das partes que o Synodia acrescenta à janela Procurando grupo:\n* Blizzard: como o Synodia vem\n* EllesmereUI: os filtros, a lista de jogadores e as categorias combinam com o visual dele para o Procurando grupo"
