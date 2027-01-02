-- Synodia: European Portuguese, only where it differs from ptBR.lua, which has already run. The player picks it in the
-- settings.
local _, ns = ...
if ns.locale ~= "ptPT" then return end
local L = ns.L

L["Commands: /synodia opens the settings, /synodia filters shows what the filters are doing."] = "Comandos: /synodia abre as definições, /synodia filters mostra o que os filtros estão a fazer."
L["Makes the Looking For Group window wider on every tab. The Group Browser shows Groups and Players side by side, with Send Message and Group Invite at the top. Create Listing keeps its categories in view."] = "Alarga a janela Procurando grupo em todos os separadores. A Busca de grupos mostra Grupos e Jogadores lado a lado, com Enviar recado e Convidar no topo. Criar listagem mantém as categorias à vista."
L["The toggles only hide listings from the results. They do not change what the game searches for."] = "Os botões apenas escondem listagens dos resultados. Não mudam o que o jogo procura."
L["The side of the Group Browser the Groups are on. Players take the other side, and the filter toggles move with their list."] = "O lado da Busca de grupos em que ficam os Grupos. Os Jogadores ficam no outro, e os filtros acompanham a respetiva lista."
L["The size of the whole Looking For Group window. Open the window beside the settings to see it change."] = "O tamanho de toda a janela Procurando grupo. Abra a janela ao lado das definições para ver a mudança."
L["Adds a Filter button beside the Activity dropdown in the standard window. Its menu:\n* Groups: which roles are still open, and whether the group already has a tank or healer\n* Players: Tank, Healer, Damage, and the Classes to show"] = "Junta um botão Filtrar ao lado do menu de atividades na janela normal. O menu:\n* Grupos: que funções ainda estão vagas e se o grupo já tem tanque ou cura\n* Jogadores: Tanque, Cura, Dano e as Classes a mostrar"
L["Which filters are added to the Group Browser's gear menu, under `Show All Level Ranges`:\n* Playstyle: only listings of the playstyle you pick, groups and players alike\n* No Bosses Defeated: only groups that have not defeated a boss yet. Players are not affected\n`Reset filters` is added with them. It clears every filter you picked in the Group Browser, but none of the options on this page."] = "Que filtros são juntos ao menu da roda dentada da Busca de grupos, por baixo de `Todos os intervalos de níveis`:\n* Estilo de jogo: só listagens do estilo escolhido, de grupos e de jogadores\n* Sem chefes derrotados: só grupos que ainda não derrotaram nenhum chefe. Não afeta os Jogadores\n`Repor filtros` é junto com eles. Limpa todos os filtros escolhidos na Busca de grupos, mas nenhuma das opções desta página."
L["Reset Filters On Login"] = "Repor filtros ao entrar"
L["Hide Delisted Listings"] = "Esconder listagens retiradas"
L["Hides the greyed-out listings, groups and players alike, that were taken down since your search. Your own listing is never hidden."] = "Esconde as listagens a cinzento, de grupos e de jogadores, retiradas depois da sua procura. A sua própria listagem nunca é escondida."
L["A listing taken down while you look at the list is hidden once your pointer leaves the window and no row is selected."] = "Uma listagem retirada enquanto vê a lista é escondida quando o rato sai da janela e não há nenhuma linha selecionada."
L["Reset filters"] = "Repor filtros"
L["Type /reload for a change to take full effect."] = "Escreva /reload para a alteração ter pleno efeito."
L["The game hides listings from addons in here. They come back when you leave."] = "O jogo esconde as listagens aos addons aqui. Voltam quando sair."

-- wording Portugal keeps where Brazil's differs
L["Every listing still shows only once. The rows and their right-click menu stay as they are. A player's tooltip also shows their zone."] = "Cada listagem continua a aparecer uma só vez. As linhas e o menu do botão direito ficam como estão. A dica de um jogador também mostra a zona dele."
L["If the filters are missing the first time you open the gear menu, close it and open it once more."] = "Se os filtros não aparecerem da primeira vez que abrir o menu da roda, feche-o e abra-o outra vez."
L["Clears the filters you picked in the Group Browser each time you log in. While this is off, they are remembered."] = "Limpa os filtros escolhidos na Busca de grupos sempre que entra no jogo. Com isto desativado, são lembrados."
