extends Node
# Autoload "Global": estado compartilhado entre as telas.

const SAVE_PATH := "user://canhao_fisico.cfg"            # recorde
const GAME_SAVE_PATH := "user://canhao_fisico_jogo.cfg"  # jogo salvo (continuar)
const GRAVITIES := {"Terra": 9.8, "Lua": 1.62, "Marte": 3.71}

# d = distância da cesta ao canhão (m), th = altura do aro (m),
# att = tentativas, obs = obstáculos [distância (m), largura (m), altura (m)]
# mode = o que o jogador precisa calcular e digitar nas fórmulas (sem "mode" = fase livre):
#   "comp" = Vx e Vy (reguladores livres)
#   "ang"  = ângulo A, dados V e Vx            (reguladores TRAVADOS)
#   "vel"  = velocidade V, dados A e Vy        (reguladores TRAVADOS)
#   "both" = V e A, dados Vx e Vy              (reguladores TRAVADOS)
# sol = [V, A] que acerta a cesta em cada planeta (usado nas fases travadas).
const LEVELS := [
	{"d": 60, "th": 8, "att": 5, "obs": []},
	{"d": 90, "th": 9, "att": 5, "obs": []},
	{"d": 75, "th": 10, "att": 4, "obs": [[40, 2, 12]], "mode": "comp"},
	{"d": 105, "th": 12, "att": 4, "obs": [[25, 2, 10], [45, 2, 18], [65, 2, 14], [88, 2, 20]],
		"mode": "ang", "sol": {"Terra": [32.0, 47], "Lua": [15.0, 66], "Marte": [24.0, 69]}},
	{"d": 120, "th": 14, "att": 3, "obs": [[45, 2, 14], [85, 2, 20]],
		"mode": "vel", "sol": {"Terra": [39.0, 64], "Lua": [17.0, 69], "Marte": [26.0, 69]}},
	{"d": 120, "th": 16, "att": 3, "obs": [[20, 2, 12], [40, 2, 22], [62, 2, 16], [84, 2, 28], [104, 2, 22]],
		"mode": "both", "sol": {"Terra": [36.0, 57], "Lua": [16.0, 65], "Marte": [25.0, 67]}},
]

# Tolerância (m/s) aceita nas respostas de Vx e Vy (cobre o arredondamento em 1 casa).
const INPUT_TOLERANCE := 0.1

var gravity_name: String = "Terra"
var g: float = 9.8
var score: int = 0
var level_index: int = 0
var hits: int = 0
var shots: int = 0
var levels_completed: int = 0
var highscore: int = 0

# Preenchidos por load_game(): a tela do jogo consome na hora de montar a fase.
var resume_attempts: int = -1
var resume_v: float = -1.0
var resume_a: float = -1.0

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		highscore = int(cfg.get_value("score", "high", 0))

func set_planet(planet: String) -> void:
	gravity_name = planet
	g = GRAVITIES[planet]

func reset_progress() -> void:
	score = 0
	level_index = 0
	hits = 0
	shots = 0
	levels_completed = 0
	resume_attempts = -1
	resume_v = -1.0
	resume_a = -1.0

func total_levels() -> int:
	return LEVELS.size()

# Salva o recorde se a pontuação atual for maior. Retorna true se for recorde novo.
func commit_score() -> bool:
	if score > highscore:
		highscore = score
		var cfg := ConfigFile.new()
		cfg.set_value("score", "high", highscore)
		cfg.save(SAVE_PATH)
		return true
	return false

func score_str(v: int) -> String:
	return "%06d" % v

func fmt(x: float, decimals: int = 1) -> String:
	return String.num(x, decimals).replace(".", ",")

# Para valores grandes usa menos casas decimais (cabe melhor na tela).
func fmt_auto(x: float) -> String:
	if x >= 100.0:
		return String.num(x, 0)
	return fmt(x, 1)

# ---------------------------------------------------------------- jogo salvo

# Salva o progresso atual (chamado a cada tentativa e a cada início de fase).
# lvl = fase a gravar (por padrão a atual); vel/ang = últimos valores dos reguladores.
func save_game(attempts_left: int, vel: float, ang: float, lvl: int = -1) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "ativo", true)
	cfg.set_value("jogo", "planeta", gravity_name)
	cfg.set_value("jogo", "fase", level_index if lvl < 0 else lvl)
	cfg.set_value("jogo", "tentativas", attempts_left)
	cfg.set_value("jogo", "pontos", score)
	cfg.set_value("jogo", "acertos", hits)
	cfg.set_value("jogo", "disparos", shots)
	cfg.set_value("jogo", "concluidas", levels_completed)
	cfg.set_value("jogo", "vel", vel)
	cfg.set_value("jogo", "ang", ang)
	cfg.save(GAME_SAVE_PATH)

# Marca o jogo salvo como encerrado (fim de jogo ou vitória): não há o que continuar.
func clear_saved_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "ativo", false)
	cfg.save(GAME_SAVE_PATH)

# Lê o arquivo de save sem alterar o estado. Retorna {} se não houver jogo salvo válido.
func peek_saved_game() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(GAME_SAVE_PATH) != OK:
		return {}
	if not bool(cfg.get_value("jogo", "ativo", false)):
		return {}
	var planet: String = str(cfg.get_value("jogo", "planeta", "Terra"))
	var lvl: int = int(cfg.get_value("jogo", "fase", 0))
	if not GRAVITIES.has(planet) or lvl < 0 or lvl >= LEVELS.size():
		return {}
	return {
		"planeta": planet,
		"fase": lvl,
		"tentativas": int(cfg.get_value("jogo", "tentativas", -1)),
		"pontos": int(cfg.get_value("jogo", "pontos", 0)),
		"acertos": int(cfg.get_value("jogo", "acertos", 0)),
		"disparos": int(cfg.get_value("jogo", "disparos", 0)),
		"concluidas": int(cfg.get_value("jogo", "concluidas", 0)),
		"vel": float(cfg.get_value("jogo", "vel", -1.0)),
		"ang": float(cfg.get_value("jogo", "ang", -1.0)),
	}

func has_saved_game() -> bool:
	return not peek_saved_game().is_empty()

# Carrega o jogo salvo para o estado atual. Retorna false se não houver.
func load_game() -> bool:
	var d: Dictionary = peek_saved_game()
	if d.is_empty():
		return false
	set_planet(d["planeta"])
	level_index = d["fase"]
	score = d["pontos"]
	hits = d["acertos"]
	shots = d["disparos"]
	levels_completed = d["concluidas"]
	resume_attempts = d["tentativas"]
	resume_v = d["vel"]
	resume_a = d["ang"]
	return true
