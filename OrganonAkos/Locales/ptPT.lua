-- Akos: European Portuguese, only where it differs from ptBR.lua, which has already run. The player picks it in the
-- settings.
local _, ns = ...
if ns.locale ~= "ptPT" then return end
local L = ns.L

L["Choose what each click on a square casts. Automatic follows your class: left for magic or curse, right for poison or disease, Shift for the lighter cast, middle for Anti-Venom. Potions and racials only work on your own square. Move the squares in Edit Mode."] = "Escolha o que cada clique num quadrado lança. Automático segue a sua classe: esquerdo para magia ou maldição, direito para veneno ou doença, Shift para o feitiço mais leve, botão do meio para Antipeçonha. Poções e habilidades raciais só funcionam no seu próprio quadrado. Mova os quadrados no Modo de edição."
L["Nothing to remove yet: no spell, item or racial for it. The squares appear once you have one."] = "Ainda não há nada para remover: nenhum feitiço, item ou habilidade racial para isso. Os quadrados aparecem quando tiver um."
L["One square for each group member, lit when you can remove their debuff."] = "Um quadrado para cada membro do grupo, aceso quando pode remover a penalidade dele."
L["The language Akos is written in. Automatic follows your game. Words the game supplies, such as spell names, stay in your game's language. A change takes effect after a reload."] = "O idioma em que o Akos está escrito. Automático segue o do jogo. As palavras que o jogo fornece, como nomes de feitiços, ficam no idioma do jogo. A alteração aplica-se depois de recarregar."
L["What this click on a square casts."] = "O que este clique num quadrado lança."
L["Automatic makes the squares match your interface addon. A change takes effect after a reload."] = "Automático faz os quadrados combinarem com o seu addon de interface. A alteração aplica-se depois de recarregar."
L["A square for your enemy target, lit when it has a buff you can remove."] = "Um quadrado para o seu alvo inimigo, aceso quando ele tem um bónus que pode remover."
L["For priests, shamans, hunters, and warlocks with a Felhunter. Needs `Show Removal Squares`."] = "Para sacerdotes, xamãs, caçadores e bruxos com um Caçador Vil. Precisa de `Mostrar quadrados de remoção`."
