extends Node
## Dados que valem entre partidas: moedas e compras da loja. Também carrega a fonte pixelada.

const SAVE_PATH := "user://save.cfg"
const FONT_PATH := "res://assets/fonts/Tiny5-Regular.ttf"

## Todos os buffs do jogo. Valem para os drops temporários, as cartas e a loja.
const BUFFS := {
	"balas": {"nome": "Mais Balas", "desc": "+1 tiro simultâneo", "cor": Color(1.0, 0.85, 0.2), "letra": "B"},
	"cadencia": {"nome": "Cadência", "desc": "Atira 25% mais rápido", "cor": Color(1.0, 0.5, 0.1), "letra": "C"},
	"dano": {"nome": "Dano", "desc": "+30% de dano", "cor": Color(0.95, 0.25, 0.25), "letra": "D"},
	"velocidade": {"nome": "Velocidade", "desc": "+12% de velocidade", "cor": Color(0.3, 0.9, 0.4), "letra": "V"},
	"ricochete": {"nome": "Ricochete", "desc": "Tiros quicam +1 vez nas bordas", "cor": Color(0.4, 0.7, 1.0), "letra": "R"},
	"raio": {"nome": "Raio", "desc": "Raio que atravessa tudo em linha reta", "cor": Color(0.8, 0.45, 1.0), "letra": "L"},
	"fragmentos": {"nome": "Fragmentos", "desc": "Tiro se parte em 2 ao acertar (+1/nível)", "cor": Color(1.0, 0.45, 0.75), "letra": "F"},
	"corrente": {"nome": "Raio em Corrente", "desc": "Choque que pula entre 3 inimigos (+1/nível)", "cor": Color(0.35, 1.0, 0.95), "letra": "E"},
}

## Cartas especiais (inspiradas nos aumentos do ARAM). Só aparecem na escolha de cartas.
const CARDS := {
	"vampirismo": {"nome": "Vampirismo", "desc": "Cada abate cura 1 de vida (+1/nível)", "cor": Color(0.85, 0.1, 0.25), "letra": "S"},
	"casca": {"nome": "Casca Grossa", "desc": "+25 de vida máxima", "cor": Color(0.75, 0.6, 0.4), "letra": "K"},
	"critico": {"nome": "Golpe Crítico", "desc": "15% de chance de dano dobrado (+15%/nível)", "cor": Color(1.0, 0.95, 0.5), "letra": "X"},
	"bala_gigante": {"nome": "Bala Gigante", "desc": "Tiros 50% maiores e +15% de dano", "cor": Color(1.0, 0.65, 0.35), "letra": "G"},
	"ima": {"nome": "Ímã", "desc": "Puxa moedas e itens de muito mais longe", "cor": Color(0.6, 0.65, 0.8), "letra": "I"},
	"ultima_chance": {"nome": "Última Chance", "desc": "Uma vez por partida, sobrevive com 1 de vida", "cor": Color(1.0, 1.0, 1.0), "letra": "U"},
	"espinhos": {"nome": "Espinhos", "desc": "Quem encostar em você leva 30 de dano", "cor": Color(0.45, 0.8, 0.3), "letra": "Z"},
	"cadeia": {"nome": "Tiro em Cadeia", "desc": "O tiro pula para +1 inimigo depois de acertar (+1/nível)", "cor": Color(0.95, 0.35, 0.95), "letra": "T"},
	"ganancia": {"nome": "Ganância", "desc": "Inimigos soltam moedas com mais frequência", "cor": Color(1.0, 0.8, 0.15), "letra": "$"},
}

## Armas escolhidas no menu "Armas". Todas têm o mesmo dano base; o que muda é a habilidade.
const WEAPONS := {
	"pistola": {"nome": "Pistola", "desc": "Padrão. Tiro reto e rápido.", "icone": 0},
	"fogo": {"nome": "Bola de Fogo", "desc": "Explode ao acertar, ferindo quem estiver perto. Pode empurrar inimigos.", "icone": 1},
	"taser": {"nome": "Taser", "desc": "Alcance curto, mas dá choque em até 3 inimigos ao redor e deixa eles lentos.", "icone": 2},
	"havaiana": {"nome": "Havaiana", "desc": "Chinelo teleguiado que gira até o inimigo. Se ele desviar muito, erra. Homenagem a todas as mães.", "icone": 3},
}

var coins: int = 0
var weapon: String = "pistola"
var shop_levels: Dictionary = {}
var font: Font


func _ready() -> void:
	font = _load_pixel_font()
	load_game()


## Fonte pixelada (Tiny5, licença OFL) sem suavização: fica nítida no tamanho 8 e múltiplos (16, 24).
func _load_pixel_font() -> Font:
	var f = load(FONT_PATH)
	if f is FontFile:
		var pf: FontFile = f.duplicate()
		pf.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		pf.hinting = TextServer.HINTING_NONE
		pf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		pf.generate_mipmaps = false
		pf.multichannel_signed_distance_field = false
		return pf
	return ThemeDB.fallback_font


## Dados de um buff ou de uma carta especial.
func info(id: String) -> Dictionary:
	if BUFFS.has(id):
		return BUFFS[id]
	return CARDS.get(id, {"nome": id, "desc": "", "cor": Color.WHITE, "letra": "?"})


func all_ids() -> Array:
	return BUFFS.keys() + CARDS.keys()


## Preço do buff permanente (vale em todas as partidas). Caro: pensado para o dinheiro da Macaca.
func perm_cost(buff_id: String) -> int:
	return 150 * (int(shop_levels.get(buff_id, 0)) + 1)


func buy_perm(buff_id: String) -> bool:
	var cost: int = perm_cost(buff_id)
	if not spend(cost):
		return false
	shop_levels[buff_id] = int(shop_levels.get(buff_id, 0)) + 1
	save_game()
	return true


func spend(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	save_game()
	return true


func add_coins(amount: int) -> void:
	coins += amount


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "moedas", coins)
	cfg.set_value("jogo", "loja", shop_levels)
	cfg.set_value("jogo", "arma", weapon)
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		coins = int(cfg.get_value("jogo", "moedas", 0))
		shop_levels = cfg.get_value("jogo", "loja", {})
		weapon = str(cfg.get_value("jogo", "arma", "pistola"))
		if not WEAPONS.has(weapon):
			weapon = "pistola"
