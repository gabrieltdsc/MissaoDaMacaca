extends Node
## Dados que valem entre partidas: moedas e compras da loja.

const SAVE_PATH := "user://save.cfg"

## Todos os buffs do jogo. Valem para os drops temporários, as cartas e a loja.
const BUFFS := {
	"balas": {"nome": "Mais Balas", "desc": "+1 tiro simultâneo", "cor": Color(1.0, 0.85, 0.2), "letra": "B"},
	"cadencia": {"nome": "Cadência", "desc": "Atira 25% mais rápido", "cor": Color(1.0, 0.5, 0.1), "letra": "C"},
	"dano": {"nome": "Dano", "desc": "+30% de dano", "cor": Color(0.95, 0.25, 0.25), "letra": "D"},
	"velocidade": {"nome": "Velocidade", "desc": "+12% de velocidade de movimento", "cor": Color(0.3, 0.9, 0.4), "letra": "V"},
	"ricochete": {"nome": "Ricochete", "desc": "Tiros quicam +1 vez nas bordas", "cor": Color(0.4, 0.7, 1.0), "letra": "R"},
	"raio": {"nome": "Raio", "desc": "Dispara um raio que atravessa tudo em linha reta", "cor": Color(0.8, 0.45, 1.0), "letra": "L"},
}

var coins: int = 0
var shop_levels: Dictionary = {}


func _ready() -> void:
	load_game()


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
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		coins = int(cfg.get_value("jogo", "moedas", 0))
		shop_levels = cfg.get_value("jogo", "loja", {})
