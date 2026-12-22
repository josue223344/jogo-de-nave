# Controla o cenário da Base Inimiga, a interface de vida e o reinício da fase.
extends Node2D

# @onready procura cada nó somente quando esta cena já está pronta.
@onready var menu_pause = $CanvasLayer/Control/MenuPause
@onready var botao_continuar = $CanvasLayer/Control/MenuPause/VBoxContainer/BotaoContinuar
@onready var botao_principal = $CanvasLayer/Control/MenuPause/VBoxContainer/BotaoPrincipal
@onready var botao_reiniciar = $CanvasLayer/Control/BotaoReiniciar
@onready var jogador = $zeca/CharacterBody2D
@onready var coracoes = [
	$CanvasLayer/Control/Coracoes/Coracao1,
	$CanvasLayer/Control/Coracoes/Coracao2,
	$CanvasLayer/Control/Coracoes/Coracao3]

# Esta fase não usa estrelas; o valor zero mantém a estrutura reutilizável.
const QUANTIDADE_ESTRELAS := 90
#estrelas: guarda os dados de cada estrela, como posição, velocidade, tamanho e cor.
var estrelas: Array[Dictionary] = []
#gerador: escolhe valores aleatórios para que as estrelas apareçam em lugares diferentes.
var gerador := RandomNumberGenerator.new()




# --- Início da fase ---
func _ready() -> void:
	botao_continuar.pressed.connect(_on_botao_continuar_pressed)
	botao_principal.pressed.connect(_on_botao_principal_pressed)
	menu_pause.hide()
	# Faz o clique do botão chamar o reinício desta fase.
	botao_reiniciar.pressed.connect(_on_botao_reiniciar_pressed)
	# Conecta o sinal do jogador à função que atualiza a barra de vida.
	jogador.vida_alterada.connect(atualizar_vida)
	atualizar_vida(jogador.vida)
#O botão “REINICIAR” fica escondido. (botao_reiniciar.hide())
	botao_reiniciar.hide()
#criar_estrelas() cria as 90 estrelas.(funçao criada)
	criar_estrelas()
#queue_redraw() pede para a Godot desenhar o cenário na tela.
	queue_redraw()

# _draw desenha o fundo e as estrelas antes dos demais nós da cena.
func _draw() -> void:
# Fundo escuro e estrelas em movimento, desenhados antes dos demais nós.
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.241, 0.241, 0.241, 1.0))
#O jogo pega cada estrela e desenha um pequeno círculo usando:
#a posição da estrela;
#o tamanho dela;
#a cor dela.
	for estrela in estrelas:
		draw_circle(estrela["posicao"], estrela["tamanho"], estrela["cor"])

# _process roda a cada quadro; delta é o tempo passado desde o quadro anterior.
func _process(delta: float) -> void:
#Aqui o jogo novamente confere o tamanho da janela, para saber quando uma estrela saiu da tela.
	var tamanho_tela := get_viewport_rect().size
#Este laço percorre todas as estrelas da lista, uma por uma.
	for estrela in estrelas:
#Essa é a linha que faz a estrela andar.
#posicao.y é a posição vertical da estrela.
#Somar um valor em y faz a estrela descer.
#velocidade * delta define quanto ela desce naquela atualização.
		estrela["posicao"].y += estrela["velocidade"] * delta
#Quando uma estrela passa da parte inferior da tela:
#Ela não é destruída. Em vez disso, ela reaparece no topo da tela, em uma posição horizontal aleatória.
		if estrela["posicao"].y > tamanho_tela.y:
#-estrela["tamanho"] faz a estrela nascer levemente acima da área visível
			estrela["posicao"] = Vector2(gerador.randf_range(0.0, tamanho_tela.x), -estrela["tamanho"])

#redesenha a estrela na nova posiçao
	queue_redraw()




# --- Criação de estrelas (compartilhada com as outras fases) ---
# Limpa e cria a quantidade configurada de estrelas.
func criar_estrelas() -> void:
	estrelas.clear()
#espalha as estrelas por toda tela visivel
	var tamanho_tela := get_viewport_rect().size

#limita as informaçoes geradas a 90 unidades de cada
	for indice in QUANTIDADE_ESTRELAS:
#Divide as estrelas entre as camadas de 0 a 2
		var camada := gerador.randi_range(0, 2)
#define a velocidade das estrelas em cada camada
		var velocidade: float = [45.0, 90.0, 160.0][camada]
#define o tamanho das estrelas em cada camada
		var tamanho: float = [1.0, 1.5, 2.5][camada]
#aplica essa informaçoes a variavel estrela
#append() adiciona a nova estrela na lista.
		estrelas.append({
			"posicao": Vector2(gerador.randf_range(0.0, tamanho_tela.x), gerador.randf_range(0.0, tamanho_tela.y)),
			"velocidade": velocidade,
			"tamanho": tamanho,
			"cor": Color(0.55 + camada * 0.15, 0.7 + camada * 0.1, 1.0, 0.55 + camada * 0.15)
		})

# Recebe a vida enviada pelo sinal vida_alterada e atualiza o ProgressBar.
func atualizar_vida(vida_atual: int) -> void:
	for i in coracoes.size():
		coracoes[i].visible = i < vida_atual

#faz o botao REINICIAR resetar a cena
func _on_botao_reiniciar_pressed() -> void:
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			continuar_jogo()
		else:
			pausar_jogo()

func pausar_jogo() -> void:
	get_tree().paused = true
	menu_pause.show()

func continuar_jogo() -> void:
	get_tree().paused = false
	menu_pause.hide()

func _on_botao_continuar_pressed() -> void:
	continuar_jogo()

func _on_botao_principal_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://map/seleçao de nivel/menu_fase.tscn")
