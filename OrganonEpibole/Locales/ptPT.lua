-- Epibole: European Portuguese, only where it differs from ptBR.lua, which has already run. The player picks it in the
-- settings.
local _, ns = ...
if ns.locale ~= "ptPT" then return end
local L = ns.L

L["Click a key button, then press a key or a mouse button on it. Right-click a key to clear it, or the name for more options."] = "Clique num botão de tecla e depois prima uma tecla ou um botão do rato sobre ele. Clique com o botão direito numa tecla para a limpar, ou no nome para mais opções."
L["Press a Key"] = "Prima uma tecla"
L["All Characters"] = "Todas as personagens"
L["This binding does nothing with your current talents, so its key is free for another one. It works again when you change back."] = "Este atalho não faz nada com os seus talentos atuais, por isso a tecla fica livre para outro. Volta a funcionar quando trocar de volta."
L["This binding belongs to this character and stays when you change talents."] = "Este atalho pertence a esta personagem e mantém-se ao trocar de talentos."
L["Casts %s, for this character. This binding is shared by all your characters."] = "Lança %s, nesta personagem. Este atalho é partilhado por todas as suas personagens."
L["This binding is shared by all your characters."] = "Este atalho é partilhado por todas as suas personagens."
L["Open your spellbook, point at a spell and press the key you want for it. Go on to the next spell, and press Escape when you are done."] = "Abra o grimório, aponte para um feitiço e prima a tecla que quer para ele. Passe ao seguinte e prima Escape quando terminar."
L["For a mouse button, click the binding's row here instead."] = "Para um botão do rato, clique aqui na linha do atalho."
L["Point at a spell in your spellbook and press a key. Escape to finish."] = "Aponte para um feitiço no grimório e prima uma tecla. Escape para concluir."
L["While your pointer is on a unit frame, a nameplate or a character in the world, the keys and mouse buttons below cast on that unit, and your target stays as it is. Away from units, the same keys do what they always do. On nameplates and characters, healing spells leave their keys alone over enemies, attacks leave theirs alone over friends, and plain left and right clicks stay as they are."] = "Com o cursor sobre um quadro de unidade, uma placa de identificação ou uma personagem no mundo, as teclas e os botões do rato abaixo lançam nessa unidade, e o seu alvo não muda. Longe de unidades, as mesmas teclas fazem o de sempre. Em placas e personagens, feitiços de cura deixam as suas teclas livres sobre inimigos, ataques deixam as suas livres sobre aliados, e os cliques simples esquerdo e direito não mudam."

-- Without Organon: a window of its own, and the language
L["Epibole settings open in their own window, which you can move."] = "As definições do Epibole abrem numa janela própria, que pode mover."
L["Open Epibole settings"] = "Abrir as definições do Epibole"
L["The language Epibole is written in. Automatic follows your game. Words the game supplies, such as spell names, stay in your game's language. A change takes effect after a reload."] = "O idioma em que o Epibole está escrito. Automático segue o do jogo. As palavras que o jogo fornece, como nomes de feitiços, ficam no idioma do jogo. A alteração aplica-se depois de recarregar."

-- wording Portugal keeps where Brazil's differs
L["No spells bound yet. Add one, or drag it here from your spellbook."] = "Nenhum feitiço tem atalho ainda. Adicione um, ou arraste-o do grimório para cá."
