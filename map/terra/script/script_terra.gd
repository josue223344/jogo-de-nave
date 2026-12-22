# Controla o fundo espacial, a interface de vida e o reinício da fase.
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

# Define quantos objetos decorativos serão criados para o fundo.
const QUANTIDADE_ELEMENTOS := 30
const VELOCIDADE_CENARIO := 50.0
const MARGEM_ENTRE_ELEMENTOS := 16.0

enum TipoElemento { ARVORE, CARRO, CASA, PISTA }

# Texturas reutilizadas do cenário da Terra.
const TEXTURAS_TERRA: Array[Texture2D] = [
	preload("res://map/terra/textura/C1_arvore.png"),
	preload("res://map/terra/textura/C1_carro.png"),
	preload("res://map/terra/textura/C1_casa.png"),
	preload("res://map/terra/textura/C1_pista.png")]

# elementos_terra guarda posição, velocidade, escala e imagem de cada objeto.
var elementos_terra: Array[Dictionary] = []
# gerador escolhe valores aleatórios para os objetos aparecerem em lugares diferentes.
var gerador := RandomNumberGenerator.new()
var fundo_degrade := GradientTexture2D.new()




# --- Início da fase ---
func _ready() -> void:
	botao_continuar.pressed.connect(_on_botao_continuar_pressed)
	botao_principal.pressed.connect(_on_botao_principal_pressed)
	menu_pause.hide()
	# Faz o clique do botão chamar o reinício desta fase.
	botao_reiniciar.pressed.connect(_on_botao_reiniciar_pressed)
	# Cria o degradê uma vez, quando a fase é iniciada.
	var degrade := Gradient.new()
	degrade.colors = PackedColorArray([
		Color("00921eff"), # verde claro no topo
		Color("003a1eff")  # verde escuro embaixo
	])
	degrade.offsets = PackedFloat32Array([0.0, 1.0])
	fundo_degrade.gradient = degrade
	fundo_degrade.fill = GradientTexture2D.FILL_LINEAR
	fundo_degrade.fill_from = Vector2(0.0, 0.5)
	fundo_degrade.fill_to = Vector2(1.0, 0.5)
	fundo_degrade.width = 256
	fundo_degrade.height = 1

	# Conecta o sinal do jogador à função que atualiza a barra de vida.
	jogador.vida_alterada.connect(atualizar_vida)
	atualizar_vida(jogador.vida)
#O botão “REINICIAR” fica escondido. (botao_reiniciar.hide())
	botao_reiniciar.hide()
	criar_elementos_terra()
# queue_redraw() pede para a Godot desenhar o cenário na tela.
	queue_redraw()

# _process roda a cada quadro; delta é o tempo passado desde o quadro anterior.
func _process(delta: float) -> void:
	atualizar_elementos_terra(delta)

	# Redesenha os elementos na nova posição.
	queue_redraw()

# _draw desenha o fundo e os elementos da Terra antes dos demais nós da cena.
func _draw() -> void:
	# Desenha o degradê ocupando toda a janela.
	draw_texture_rect(
		fundo_degrade,
		Rect2(Vector2.ZERO, get_viewport_rect().size),
		false
	)

	# Desenha árvores, carros e casas por cima do fundo.
	for elemento in elementos_terra:
		var tamanho: Vector2 = elemento["tamanho"]
		var area := Rect2(elemento["posicao"] - tamanho / 2.0, tamanho)
		draw_texture_rect(elemento["textura"], area, false)

# --- Criação dos elementos do cenário terrestre ---
func criar_elementos_terra() -> void:
	elementos_terra.clear()
	var tamanho_tela := get_viewport_rect().size

	criar_pistas(tamanho_tela.y)

	for _indice in QUANTIDADE_ELEMENTOS:
		var tipo := gerador.randi_range(TipoElemento.ARVORE, TipoElemento.CASA)
		elementos_terra.append(criar_elemento(tipo, gerador.randf_range(0.0, tamanho_tela.y)))

# Empilha segmentos de pista, cobrindo a tela inteira sem espaços ou movimento.
func criar_pistas(altura_tela: float) -> void:
	var textura_pista: Texture2D = TEXTURAS_TERRA[TipoElemento.PISTA]
	var tamanho_pista := textura_pista.get_size()
	var posicao_y := -tamanho_pista.y / 2.0

	while posicao_y < altura_tela + tamanho_pista.y / 2.0:
		elementos_terra.append({
			"tipo": TipoElemento.PISTA,
			"posicao": Vector2(576.0, posicao_y),
			"velocidade": 0.0,
			"movel": false,
			"textura": textura_pista,
			"tamanho": tamanho_pista,
			"altura": tamanho_pista.y
		})
		posicao_y += tamanho_pista.y

# Cria um objeto decorativo e registra seu tipo para ele manter a faixa correta.
func criar_elemento(tipo: int, posicao_y: float) -> Dictionary:
	var textura: Texture2D = TEXTURAS_TERRA[tipo]
	var tamanho := textura.get_size()

	return {
		"tipo": tipo,
		"posicao": encontrar_posicao_livre(tipo, posicao_y, tamanho),
		"velocidade": VELOCIDADE_CENARIO,
		"movel": true,
		"textura": textura,
		"tamanho": tamanho,
		"altura": tamanho.y
	}

# Define a faixa horizontal permitida para cada tipo de objeto.
func sortear_posicao_x(tipo: int) -> float:
	match tipo:
		TipoElemento.ARVORE:
			return [110.0, 1040.0][gerador.randi_range(0, 1)]
		TipoElemento.CARRO:
			return gerador.randf_range(470.0, 680.0)
		TipoElemento.CASA:
			return [260.0, 890.0][gerador.randi_range(0, 1)]
		TipoElemento.PISTA:
			return 576.0
	return 0.0

# Procura uma posição que não encoste em outro objeto decorativo.
func encontrar_posicao_livre(tipo: int, posicao_y: float, tamanho: Vector2) -> Vector2:
	var posicao := Vector2(sortear_posicao_x(tipo), posicao_y)

	for _tentativa in 30:
		if posicao_esta_livre(posicao, tamanho):
			return posicao
		posicao = Vector2(sortear_posicao_x(tipo), posicao.y - tamanho.y - MARGEM_ENTRE_ELEMENTOS)

	return posicao

func posicao_esta_livre(posicao: Vector2, tamanho: Vector2) -> bool:
	var area_nova := Rect2(posicao - tamanho / 2.0, tamanho).grow(MARGEM_ENTRE_ELEMENTOS / 2.0)

	for elemento in elementos_terra:
		if not elemento["movel"]:
			continue
		var tamanho_existente: Vector2 = elemento["tamanho"]
		var area_existente := Rect2(elemento["posicao"] - tamanho_existente / 2.0, tamanho_existente)
		if area_nova.intersects(area_existente):
			return false

	return true

# Move os elementos e reaproveita cada um quando ele sai pela parte inferior.
func atualizar_elementos_terra(delta: float) -> void:
	var altura_tela := get_viewport_rect().size.y

	for elemento in elementos_terra:
		if not elemento["movel"]:
			continue
		elemento["posicao"].y += elemento["velocidade"] * delta
		if elemento["posicao"].y > altura_tela + elemento["altura"]:
			elemento["posicao"] = encontrar_posicao_livre(
				elemento["tipo"],
				-elemento["altura"],
				elemento["tamanho"]
			)

# Recebe a vida enviada pelo sinal vida_alterada e atualiza os corações.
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
