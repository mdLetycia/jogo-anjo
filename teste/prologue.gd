extends Node3D
## Prólogo (Godot 4.2+), 100% por script. Não precisa de cena: o menu cria este nó via código.
## Fluxo: chegar em casa > banho > pijama > esquentar marmita > jantar > cama > BRILHO!
##        > janela > quintal > carregar o homem alado para dentro. Fim do prólogo.

const MENU_SCRIPT := "res://main_menu.gd"
const PLAYER_NAME := "Caio"

enum S { ARRIVE, SHOWER, PAJAMAS, FRIDGE, MICRO, TAKE, EAT, BED, EVENT, GO_OUT, GRAB, CARRY, DONE }

const MISSIONS := [
	"Entrar em casa",
	"Tomar banho",
	"Vestir o pijama",
	"Esquentar o jantar no microondas",
	"Jantar",
	"Deitar na cama",
	"Correr até a janela",
	"Sair de casa e investigar",
	"Levar o homem para dentro",
]
# Qual missão (índice acima) cada etapa pertence
const STAGE_MISSION := [0, 1, 2, 3, 3, 3, 4, 5, 6, 7, 8, 8, 9]
const STAGE_OBJECTIVE := [
	"Entrar em casa",
	"Tomar banho (porta do banheiro, no fundo à esquerda)",
	"Vestir o pijama (guarda-roupa do quarto)",
	"Pegar a marmita na geladeira",
	"Esquentar a marmita no microondas",
	"Retirar a marmita do microondas",
	"Jantar na mesa",
	"Deitar na cama",
	"Correr até a janela do quarto",
	"Sair de casa e ver o que caiu no quintal",
	"Segurar o homem caído",
	"Levar o homem para dentro de casa",
	"Prólogo concluído",
]

const WALL_COLOR := Color(0.66, 0.62, 0.58)
const OUTSIDE_START := Vector3(2.5, 0.05, 9.0)
const BED_POS := Vector3(-3.9, 0.55, 0.95)
const WINDOW_POS := Vector3(-2.75, 0.0, 3.3)
const MAN_POS := Vector3(-2.75, 0.0, 8.6)

const CALM := [
	"Respira, %s. Você é CLT. Carteira assinada, FGTS depositado. Respira.",
	"Inspira... expira... o estresse passou. O boleto não, mas o estresse sim.",
	"Tá tudo bem. Você não está na firma. Você tá em casa. Finge que o Teams tá offline.",
	"Pronto, passou. Eu vou fingir que isso nunca aconteceu, igual ao meu 13º.",
]

const FLAVOR := {
	"tv": [
		"Ligar a TV? Vai passar propaganda de empréstimo consignado e eu vou ficar considerando.",
		"Série nova... não. Eu já vivo uma sobre um funcionário explorado. Só falta ter temporada.",
		"Se eu ligar a TV, só desligo às 3h da manhã. Eu me conheço.",
	],
	"sofa": [
		"Sofá. Se eu sentar, não levanto mais. Vou acordar às 4h com a coluna em formato de interrogação.",
		"Esse sofá já me ouviu dizer 'amanhã eu peço demissão' umas 200 vezes.",
		"Sentar agora é assinar um banco de horas com o sono. Não.",
	],
	"espelho": [
		"Essas olheiras dariam inveja em panda. Elas têm até vale-transporte.",
		"Tenho 22 anos e cara de quem pede 'só mais cinco minutinhos' desde 2019.",
	],
	"pia": [
		"Pia. Se eu lavar a louça hoje, vou me sentir produtivo, e isso me lembra o trabalho. Não.",
		"A torneira pinga. O som me lembra o ponto eletrônico marcando minutos de atraso.",
	],
	"vaso": [
		"Esse é o único lugar onde eu consigo ter 15 minutos de paz. E ainda assim o celular vibra.",
		"Agora não. Banheiro com pressa é igual reunião sem pauta: ninguém sai satisfeito.",
	],
	"chuveiro": [
		"Já tomei banho. A conta de luz do chuveiro elétrico já me deu ansiedade suficiente por hoje.",
		"Banho de novo? Eu estou limpo. Só a alma que tá com cheiro de segunda-feira.",
	],
	"armario": [
		"Guarda-roupa. Dentro dele: sete camisas sociais iguais e um pijama que sabe demais.",
		"Mais uma camisa social? Eu tenho mais camisa do que dias de férias.",
	],
	"geladeira": [
		"Geladeira. Hoje ela só tem fé e mostarda. A fé tá vencida.",
		"Já fiz a minha parte com a geladeira. Ela não tem meta, e eu também não.",
	],
	"microondas": [
		"Microondas vazio. Igual a minha conta no dia 28.",
		"Se esse microondas tivesse crachá, já estaria há mais tempo na firma do que eu.",
	],
	"mesa": [
		"Mesa de jantar. 90% do tempo ela serve de bancada pra boleto.",
		"Ainda não é hora de comer. Meu estômago que se vire com o sindicato dele.",
	],
	"cama": [
		"Ainda não. Se eu deitar agora, só levanto em outubro.",
		"Sem chance de dormir agora. Meu corpo tá em alerta máximo. Parece reunião surpresa.",
	],
	"janela": [
		"Lá fora tá escuro. A vida social da minha rua é igual a minha: zero.",
		"Daqui dá pra ver o quintal. Tem grama, tem poste e tem a minha vontade de ficar em casa.",
	],
}

var player: Player
var stage := 0
var play_time := 0.0
var busy := false
var skip := false
var dialogue_active := false
var ended := false

var door_pivot: Node3D
var door_open := false
var door_tween: Tween

var man: Node3D
var man_wings: Array[Node3D] = []
var beam_mat: StandardMaterial3D
var man_light: OmniLight3D
var crater: MeshInstance3D
var debris: Node3D

var house_lights: Array[OmniLight3D] = []
var house_light_base: Array[float] = []

var micro_timer := 0.0
var micro_has_food := false
var micro_glass_mat: StandardMaterial3D

var flavor_index := {}
var sfx_cache := {}

# HUD
var crisis_rect: ColorRect
var fade_rect: ColorRect
var flash_rect: ColorRect
var crisis_pulse: Tween
var mission_labels: Array[Label] = []
var objective_label: Label
var micro_label: Label
var prompt_label: Label
var subtitle_panel: PanelContainer
var subtitle_label: Label
var title_label: Label
var crisis_label: Label
var pause_root: Control
var end_root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_environment()
	_build_house()
	_build_yard()
	_build_man()
	player = Player.new()
	add_child(player)
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_hud()
	_start()


# ============================================================ Início / retomada
func _start() -> void:
	if SaveManager.current_slot < 0:
		SaveManager.new_game(0) # permite testar a cena direto, sem passar pelo menu
	stage = int(SaveManager.data.get("stage", 0))
	play_time = float(SaveManager.data.get("play_time", 0.0))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	fade_rect.color.a = 1.0
	_apply_state(stage)
	_update_hud()
	if stage >= S.DONE:
		_show_end()
		return
	busy = true
	if stage == S.ARRIVE:
		_set_stage(S.ARRIVE)
		await _intro_arrive()
	elif stage == S.EVENT:
		await _fade(0.0, 1.0)
		await _event_sequence(false)
	else:
		await _fade(0.0, 1.2)
	busy = false


func _intro_arrive() -> void:
	player.locked = true
	await _fade(0.0, 2.0)
	await _title_card("PRÓLOGO\nMais um dia de CLT", 2.5)
	await _say([
		"22h07. Eu saí da firma às 18h. A firma não saiu de mim.",
		"Hoje teve reunião que poderia ser e-mail, e-mail que poderia ser silêncio e silêncio que poderia ser demissão.",
		"Meu chefe mandou 'tem um minutinho?' às 17h59. Foram 62 minutos. Eu tenho relógio. Ele não.",
		"Tenho 22 anos e o joelho de quem tem 60. Isso é desgaste ou é benefício corporativo?",
		"Missão de hoje: chegar em casa, viver e NÃO abrir nenhum grupo de WhatsApp.",
	])
	player.locked = false


## Posiciona mundo e jogador conforme a etapa (usado ao carregar um save).
func _apply_state(s: int) -> void:
	var pos := Vector3(2.5, 0.05, 2.6)
	var yaw := 0.0
	_set_door(false, true)
	player.set_sleeve_color(Player.SHIRT_COLOR if s <= S.PAJAMAS else Player.PAJAMA_COLOR)
	match s:
		S.ARRIVE:
			pos = OUTSIDE_START
		S.PAJAMAS, S.FRIDGE:
			pos = Vector3(-2.0, 0.05, 2.2)
		S.MICRO, S.TAKE:
			pos = Vector3(1.5, 0.05, -2.0)
		S.EAT:
			pos = Vector3(2.2, 0.05, -2.4)
		S.BED:
			pos = Vector3(0.8, 0.05, 1.0)
		S.EVENT:
			pos = BED_POS
		S.GO_OUT:
			pos = Vector3(-3.4, 0.05, 2.0)
			yaw = PI
		S.GRAB, S.CARRY:
			pos = Vector3(-2.75, 0.05, 6.4)
			yaw = PI
	player.global_position = pos
	player.rotation.y = yaw
	if s == S.MICRO:
		player.hold_item(_make_marmita(false))
	if s == S.EAT:
		player.hold_item(_make_marmita(true))
	micro_has_food = (s == S.TAKE)
	_set_lights(1.0 if s <= S.BED else 0.45)
	if s == S.EVENT:
		player.lie_down(BED_POS, 0.0, true)
		_set_lights(0.1)
	if s >= S.GO_OUT:
		_show_aftermath()
		_set_door(true, true)
	if s == S.CARRY:
		_carry_man()


func _set_stage(s: int) -> void:
	stage = s
	SaveManager.data["stage"] = s
	SaveManager.data["objective"] = STAGE_OBJECTIVE[s]
	SaveManager.data["play_time"] = play_time
	SaveManager.write()
	_update_hud()


# ============================================================ Loop
func _process(delta: float) -> void:
	if get_tree().paused or ended:
		return
	play_time += delta
	_update_prompt()
	if micro_timer > 0.0:
		micro_timer = maxf(micro_timer - delta, 0.0)
	micro_label.visible = micro_timer > 0.0
	if micro_label.visible:
		micro_label.text = "Microondas: 00:%02d" % int(ceil(micro_timer))
	if busy:
		return
	var p := player.global_position
	match stage:
		S.ARRIVE:
			if door_open and p.z < 3.2:
				_guard(_enter_house)
		S.EVENT:
			if p.distance_to(WINDOW_POS) < 1.0:
				_guard(_window_scene)
		S.GO_OUT:
			if p.distance_to(MAN_POS) < 4.5:
				_guard(_reveal)
		S.CARRY:
			if p.z < 2.4 and p.x > 1.6 and p.x < 3.4:
				_guard(_finale)


func _guard(c: Callable) -> void:
	busy = true
	await c.call()
	busy = false


func _unhandled_input(event: InputEvent) -> void:
	if ended:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_toggle_pause()
		elif event.keycode == KEY_E:
			_action_pressed()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if get_tree().paused:
			return
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		_action_pressed()


func _action_pressed() -> void:
	if get_tree().paused:
		return
	if dialogue_active:
		skip = true
		return
	if busy:
		return

	# O anjo e formado por objetos visuais, sem Area3D para o RayCast detectar.
	# Na etapa GRAB, a interacao e feita pela distancia ate a posicao dele.
	if stage == S.GRAB:
		var distancia := Vector2(
			player.global_position.x - MAN_POS.x,
			player.global_position.z - MAN_POS.z
		).length()
		if distancia <= 4.8:
			busy = true
			await _h_grab()
			busy = false
			return

	# Mantem o sistema original para todas as outras interacoes.
	var id := player.try_interact()
	if id != "":
		busy = true
		await _handle(id)
		busy = false


func _toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_root.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED


func _go_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SaveManager.data["play_time"] = play_time
	SaveManager.write()
	var tree := get_tree()
	var scene := Node3D.new()
	scene.set_script(load(MENU_SCRIPT))
	tree.root.add_child(scene)
	tree.current_scene = scene
	queue_free()


# ============================================================ Interações
func _prompt_for(id: String) -> String:
	match id:
		"porta":
			if stage == S.ARRIVE and not door_open:
				return "Procurar a chave e abrir a porta"
			return "Fechar a porta" if door_open else "Abrir a porta"
		"chuveiro": return "Tomar banho" if stage == S.SHOWER else "Chuveiro"
		"armario": return "Vestir o pijama" if stage == S.PAJAMAS else "Guarda-roupa"
		"geladeira": return "Pegar a marmita" if stage == S.FRIDGE else "Abrir a geladeira"
		"microondas":
			if stage == S.MICRO:
				return "Esquentar a marmita"
			if stage == S.TAKE and micro_timer <= 0.0:
				return "Retirar a marmita"
			return "Microondas"
		"mesa": return "Jantar" if stage == S.EAT else "Mesa de jantar"
		"cama": return "Deitar" if stage == S.BED else "Cama"
		"janela": return "Olhar pela janela"
		"homem": return "Segurar o homem" if stage == S.GRAB else "Homem caído"
		"tv": return "Ligar a TV"
		"sofa": return "Sofá"
		"espelho": return "Espelho"
		"pia": return "Pia"
		"vaso": return "Vaso sanitário"
	return ""


func _update_prompt() -> void:
	var txt := ""
	if not busy and not dialogue_active and not player.locked:
		# Mostra o comando do anjo por proximidade, sem depender do RayCast.
		if stage == S.GRAB:
			var distancia := Vector2(
				player.global_position.x - MAN_POS.x,
				player.global_position.z - MAN_POS.z
			).length()
			if distancia <= 4.8:
				txt = "Segurar o homem"
		elif player.look_id != "":
			txt = _prompt_for(player.look_id)
	prompt_label.text = ("[E] " + txt) if txt != "" else ""


func _handle(id: String) -> void:
	match id:
		"porta":
			await _h_door()
		"chuveiro":
			if stage == S.SHOWER:
				await _h_shower()
			else:
				await _flavor(id)
		"armario":
			if stage == S.PAJAMAS:
				await _h_pajamas()
			else:
				await _flavor(id)
		"geladeira":
			if stage == S.FRIDGE:
				await _h_fridge()
			else:
				await _flavor(id)
		"microondas":
			if stage == S.MICRO:
				await _h_micro_start()
			elif stage == S.TAKE and micro_timer <= 0.0:
				await _h_micro_take()
			else:
				await _flavor(id)
		"mesa":
			if stage == S.EAT:
				await _h_eat()
			else:
				await _flavor(id)
		"cama":
			if stage == S.BED:
				await _h_bed()
			else:
				await _flavor(id)
		"janela":
			if stage == S.EVENT:
				await _window_scene()
			else:
				await _flavor(id)
		"homem":
			if stage == S.GRAB:
				await _h_grab()
		_:
			await _flavor(id)


func _flavor(id: String) -> void:
	var arr: Array = FLAVOR.get(id, ["Hm."])
	var i: int = flavor_index.get(id, 0)
	flavor_index[id] = i + 1
	await _say([arr[i % arr.size()]])


# ---------------------------------------------------------------- Etapa: chegar
func _h_door() -> void:
	if stage == S.ARRIVE and not door_open:
		player.locked = true
		await _say([
			"Chave... chave... mochila, marmita vazia, carregador, outro carregador... crachá, crachá, crachá.",
			"Por que eu tenho três crachás? Eu só tenho um pescoço.",
		])
		await _clt_crisis([
			"[O celular vibra. Grupo 'Equipe Alpha': 'Boa noite, time! Só pra alinhar: amanhã, 7h45, reunião de 15 minutinhos.']",
			"QUINZE MINUTINHOS?! Na firma, 'minutinho' tem fuso horário próprio!",
			"ALINHAR O QUÊ?! O único alinhamento que eu quero é o da minha coluna!",
		])
		await _say([
			"Visualizei. Não respondo. É o meu único ato de rebeldia.",
			"Achei a chave! Tava no último bolso. Igual promoção: sempre no último lugar que eu procuro.",
		])
		_play_sfx("door")
		_set_door(true)
		player.locked = false
		return
	_set_door(not door_open)


func _enter_house() -> void:
	_set_stage(S.SHOWER)
	await _say([
		"Casa. O único lugar onde ninguém me cobra meta. Só o aluguel, mas ele pelo menos é pontual.",
		"Primeiro: banho. Preciso tirar o cheiro de ônibus lotado e de 'vamos alinhar'.",
		"O banheiro é a porta lá do fundo, à esquerda. Eu sigo o cheiro do sabonete que ainda não usei.",
	])


# ---------------------------------------------------------------- Etapa: banho
func _h_shower() -> void:
	player.locked = true
	await _fade(1.0, 0.8)
	_play_sfx("water", -6.0)
	await _say([
		"Água morna... que é o máximo que o chuveiro elétrico negocia comigo.",
		"Aqui dentro ninguém me pede 'um status rápido'. Aqui eu sou só um homem e um sabonete.",
	])
	await _clt_crisis([
		"PERAÍ. EU ESQUECI DE DAR CIENTE NO E-MAIL DAS 17H58!!",
		"E SE ELE ACHAR QUE EU IGNOREI?! E SE ME COLOCAREM NUM 'PLANO DE MELHORIA'?!",
		"E SE O RH ME CHAMAR PRA UM 'BATE-PAPO'?!",
	])
	await _say([
		"...o e-mail não consegue entrar no box. Ainda.",
		"Banho tomado. Se eu fosse um processo, estaria 'em conformidade'.",
	])
	await _fade(0.0, 0.8)
	_set_stage(S.PAJAMAS)
	player.locked = false
	await _say(["Agora o pijama. Fica no guarda-roupa do quarto. Aquele que, quando abre, cai uma camisa social na minha cabeça."])


# ---------------------------------------------------------------- Etapa: pijama
func _h_pajamas() -> void:
	player.locked = true
	await _say([
		"Pijama roxo de dinossauro, presente da tia. O único uniforme que eu uso com orgulho.",
		"Sem crachá, sem sapato social, sem calça que aperta a alma.",
	])
	await _fade(1.0, 0.4)
	player.set_sleeve_color(Player.PAJAMA_COLOR)
	await _wait(0.5)
	await _fade(0.0, 0.4)
	player.locked = false
	_set_stage(S.FRIDGE)
	await _say([
		"Confortável. Quase me sinto uma pessoa.",
		"Agora o jantar. Meu estômago tá em greve, e o sindicato dele é forte.",
	])


# ---------------------------------------------------------------- Etapa: marmita
func _h_fridge() -> void:
	player.locked = true
	await _say([
		"Dentro da geladeira: um limão, três sachês de ketchup e uma marmita escrita 'DOMINGO'.",
		"O " + PLAYER_NAME + " de domingo era um homem otimista. O " + PLAYER_NAME + " de agora é um homem faminto.",
	])
	player.hold_item(_make_marmita(false))
	player.locked = false
	_set_stage(S.MICRO)
	await _say(["Marmita na mão. Agora o microondas: o único colega que realmente esquenta pra mim."])


func _h_micro_start() -> void:
	player.clear_item()
	micro_has_food = true
	_set_micro_light(true)
	_set_stage(S.TAKE)
	micro_timer = 14.0
	await _say(["Tampa fechada, prato girando. Mais hipnótico que qualquer reunião de alinhamento."])
	await _wait(1.0)
	await _clt_crisis([
		"ESPERA. Contagem regressiva... isso me lembrou o prazo do relatório 'pra ontem'!",
		"EU NÃO INICIEI O SLIDE! EU NEM TENHO O TEMA DO SLIDE!",
		"...que slide? Eu tô na cozinha. Eu só tô esquentando arroz.",
	])
	while micro_timer > 0.0:
		await get_tree().process_frame
	_set_micro_light(false)
	_play_sfx("beep")
	await _say(["Plim! O único aviso do dia que eu gosto de receber."])


func _h_micro_take() -> void:
	micro_has_food = false
	player.hold_item(_make_marmita(true))
	await _say([
		"QUENTE! QUENTE! QUENTE! Quem foi que inventou a física?!",
		"Marmita: quente em dois minutos. Salário: frio em dois dias.",
	])
	_set_stage(S.EAT)
	await _say(["Jantar na mesa, como gente civilizada. Marmita de plástico, mas a postura é de restaurante."])


func _h_eat() -> void:
	player.locked = true
	await _fade(1.0, 0.6)
	await _say([
		"Primeira garfada: gosto de domingo, textura de terça.",
		"Sabe o que é engraçado? Essa marmita é mais organizada que o meu setor inteiro.",
		"Esse arroz aguentou três dias de geladeira e continua firme. Merece promoção.",
	])
	await _clt_crisis([
		"MASTIGANDO E PENSANDO NO 'FEEDBACK 360'!",
		"'Você é muito dedicado, mas poderia ser mais proativo.' PROATIVO?! EU ACORDO ÀS 5H40!",
	])
	player.clear_item()
	_deco(Vector3(0.2, 0.05, 0.14), Vector3(1.8, 0.775, -1.3), Color(0.9, 0.9, 0.95))
	await _say(["Pronto. A marmita eu lavo amanhã. Amanhã é problema do " + PLAYER_NAME + " do futuro."])
	await _fade(0.0, 0.6)
	player.locked = false
	_set_stage(S.BED)
	await _say(["Barriga cheia, alma vazia. Hora do melhor benefício da casa: a cama."])


# ---------------------------------------------------------------- Etapa: dormir + evento
func _h_bed() -> void:
	player.locked = true
	await _say(["Cama. A única coisa na minha vida que tem estabilidade."])
	await _fade(1.0, 0.8)
	_set_stage(S.EVENT)
	var t := player.lie_down(BED_POS, 0.0)
	_set_lights(0.1)
	await t.finished
	await _wait(0.5)
	await _fade(0.0, 1.2)
	await _event_sequence(true)


func _event_sequence(pre_lines: bool) -> void:
	if pre_lines:
		await _say([
			"Despertador: 5h40. Eu vou acordar com cara de quem foi demitido e ainda não sabe.",
			"Silêncio. Paz. Nenhuma notificação, nenhuma...",
			"[Celular: 'Seu salário entrou! ...e saiu. Tenha uma boa noite.']",
			"Obrigado, banco. Você é o único que me atualiza em tempo real.",
			"Boa noite, mundo. Amanhã eu...",
		], true)
	await _wait(1.2)

	# BRILHO + ESTRONDO
	flash_rect.color.a = 1.0
	_play_sfx("boom")
	_play_sfx("rumble", -3.0)
	_show_aftermath()
	beam_mat.albedo_color.a = 0.9
	man_light.light_energy = 6.0
	player.shake = 0.06
	var tw := create_tween().set_parallel(true)
	tw.tween_property(flash_rect, "color:a", 0.0, 1.6)
	tw.tween_property(beam_mat, "albedo_color:a", 0.0, 4.0)
	tw.tween_property(man_light, "light_energy", 2.5, 4.0)
	tw.tween_property(player, "shake", 0.0, 4.0)
	await _flicker_lights(2.6)
	_set_lights(0.45)

	await _say([
		"O QUÊ?! Foi terremoto? Trovão? A conta de luz?!",
		"Se explodiu alguma coisa, eu NÃO tenho seguro. Eu tenho vale-refeição!",
		"Tem uma luz dourada lá fora... A JANELA! CORRE!",
	], true)
	var st := player.stand_up(Vector3(-3.4, 0.05, 2.0), PI)
	await st.finished
	player.locked = false


func _window_scene() -> void:
	player.locked = true
	await player.face(PI, 0.7).finished
	await _say([
		"...Tem alguém caído no meu quintal. Tem uma cratera. E... asas?",
		"ASAS?! De pena?! Brancas?! ENORMES?!",
		"Ou eu morri de estafa e esse é o RH do céu, ou é a crise de CLT mais criativa que eu já tive.",
		"Eu preciso ir lá ver. Se eu não for, passo a noite pensando e amanhã chego na firma com duas olheiras: a de sempre e a de curiosidade.",
	])
	_set_door(true)
	_set_stage(S.GO_OUT)
	player.locked = false


func _reveal() -> void:
	_set_stage(S.GRAB)
	player.locked = true
	var d := MAN_POS - player.global_position
	await player.face(atan2(-d.x, -d.z), 0.7).finished
	await _say([
		"Moço? Moço, o senhor tá vivo?",
		"Um homem negro, de dreads longos espalhados na grama, túnica branca rasgada... e asas. Asas gigantes de anjo, cobrindo meio quintal.",
		"Ele respira. Ufa. Eu não sei se chamo o SAMU, a polícia ou o RH.",
		"O RH eu não chamo. O RH nunca resolveu nada.",
		"Não dá pra deixar ele aí. Se a vizinha Lúcia vir um anjo no meu quintal, posta no grupo do condomínio e amanhã eu viro assunto.",
	])
	player.locked = false


func _h_grab() -> void:
	player.locked = true
	await _say([
		"Um, dois... TRÊS! Ai, minha lombar!",
		"Esse cara pesa mais que o meu banco de horas negativo.",
		"Calma, amigão. Eu te levo pra dentro. Aqui você não fica.",
	])
	_carry_man()
	_set_stage(S.CARRY)
	player.locked = false


func _carry_man() -> void:
	player.carrying = true
	man.visible = true
	man.reparent(player.camera)
	man.position = Vector3(0.05, -0.85, -0.95)
	man.rotation_degrees = Vector3(0, 90, 0)
	for w in man_wings:
		w.scale = Vector3.ONE * 0.3


func _finale() -> void:
	player.locked = true
	await _say([
		"Cheguei... Ele tá inteiro. As asas quase não passaram pela porta.",
		"Eu só queria dormir. Mas pelo menos hoje ninguém vai dizer que eu não tenho 'proatividade'.",
		"Se ele acordar e perguntar o que houve... eu digo que foi banco de horas.",
	])
	await _fade(1.0, 1.5)
	_set_stage(S.DONE)
	await _title_card("FIM DO PRÓLOGO", 2.5)
	_show_end()


func _show_end() -> void:
	ended = true
	player.locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	fade_rect.color.a = 1.0
	end_root.visible = true


# ============================================================ Diálogo e efeitos
func _show_line(text: String) -> void:
	skip = false
	subtitle_label.text = text
	subtitle_label.visible_ratio = 0.0
	subtitle_panel.visible = true
	var type_time := maxf(minf(text.length() * 0.022, 2.2), 0.05)
	var total := type_time + 1.2 + text.length() * 0.035
	var t := 0.0
	while t < total:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		subtitle_label.visible_ratio = clampf(t / type_time, 0.0, 1.0)
		if skip:
			skip = false
			if t < type_time:
				t = type_time
				subtitle_label.visible_ratio = 1.0
			else:
				break


func _say(lines: Array, lock := false) -> void:
	var prev := player.locked
	if lock:
		player.locked = true
	dialogue_active = true
	for l in lines:
		await _show_line(str(l))
	dialogue_active = false
	subtitle_panel.visible = false
	if lock:
		player.locked = prev


func _clt_crisis(lines: Array) -> void:
	var prev := player.locked
	player.locked = true
	crisis_label.visible = true
	_play_sfx("alert", -4.0)
	player.shake = 0.03
	crisis_pulse = create_tween().set_loops()
	crisis_pulse.tween_property(crisis_rect, "color:a", 0.32, 0.25)
	crisis_pulse.tween_property(crisis_rect, "color:a", 0.12, 0.25)
	await _say(lines)
	crisis_pulse.kill()
	player.shake = 0.0
	crisis_label.visible = false
	create_tween().tween_property(crisis_rect, "color:a", 0.0, 0.5)
	var calm: String = CALM[randi() % CALM.size()]
	if calm.contains("%s"):
		calm = calm % PLAYER_NAME
	await _say([calm])
	player.locked = prev


func _fade(alpha: float, dur := 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", alpha, dur)
	await tw.finished


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()


func _title_card(text: String, hold := 2.5) -> void:
	title_label.text = text
	var tw := create_tween()
	tw.tween_property(title_label, "modulate:a", 1.0, 0.8)
	tw.tween_interval(hold)
	tw.tween_property(title_label, "modulate:a", 0.0, 0.8)
	await tw.finished


func _flicker_lights(dur: float) -> void:
	var t := 0.0
	while t < dur:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		for i in house_lights.size():
			var on := 1.0 if randf() > 0.45 else 0.0
			house_lights[i].light_energy = house_light_base[i] * on * 0.8


func _set_lights(mult: float) -> void:
	for i in house_lights.size():
		house_lights[i].light_energy = house_light_base[i] * mult


func _set_micro_light(on: bool) -> void:
	micro_glass_mat.emission_enabled = on
	micro_glass_mat.emission = Color(1.0, 0.8, 0.4)
	micro_glass_mat.emission_energy_multiplier = 1.5


func _set_door(open: bool, instant := false) -> void:
	door_open = open
	var target := 90.0 if open else 0.0
	if door_tween and door_tween.is_valid():
		door_tween.kill()
	if instant:
		door_pivot.rotation_degrees.y = target
		return
	door_tween = create_tween()
	door_tween.tween_property(door_pivot, "rotation_degrees:y", target, 0.6)


func _show_aftermath() -> void:
	man.visible = true
	crater.visible = true
	debris.visible = true
	if man_light.light_energy < 2.5:
		man_light.light_energy = 2.5


# ============================================================ Som gerado por código
func _make_sound(freq: float, dur: float, noise: float, decay: bool, vol := 0.6) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := 1.0 - float(i) / n if decay else 1.0
		var s := sin(TAU * freq * t) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		var v := int(clampf(s * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _sound(sfx_name: String) -> AudioStreamWAV:
	if sfx_cache.has(sfx_name):
		return sfx_cache[sfx_name]
	var s: AudioStreamWAV
	match sfx_name:
		"beep": s = _make_sound(1200.0, 0.6, 0.0, true)
		"water": s = _make_sound(0.0, 3.0, 1.0, false, 0.2)
		"boom": s = _make_sound(55.0, 1.4, 0.35, true, 0.9)
		"rumble": s = _make_sound(38.0, 3.5, 0.6, true, 0.8)
		"alert": s = _make_sound(220.0, 0.4, 0.1, true)
		"door": s = _make_sound(90.0, 0.3, 0.5, true)
		_: s = _make_sound(440.0, 0.2, 0.0, true)
	sfx_cache[sfx_name] = s
	return s


func _play_sfx(sfx_name: String, vol_db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _sound(sfx_name)
	p.volume_db = vol_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


# ============================================================ Construção do mundo
func _mat(color: Color, alpha := 1.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c


func _deco_mesh(mesh: Mesh, pos: Vector3, color: Color, emit := 0.0,
		parent: Node = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _mat(color, 1.0, emit)
	m.position = pos
	m.rotation_degrees = rot
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _deco(size: Vector3, pos: Vector3, color: Color, emit := 0.0, parent: Node = null) -> MeshInstance3D:
	return _deco_mesh(_box_mesh(size), pos, color, emit, parent)


## Caixa sólida. Com id vira interativa (layers 1+2); sem id é só colisão (layer 1).
func _body(size: Vector3, pos: Vector3, color: Color, id := "", rot_y := 0.0,
		parent: Node = null, alpha := 1.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation_degrees.y = rot_y
	b.collision_layer = 3 if id != "" else 1
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = _mat(color, alpha)
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	if id != "":
		b.set_meta("id", id)
	var p: Node = parent if parent != null else self
	p.add_child(b)
	return b


func _invisible_wall(size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	add_child(b)


func _wall_x(x: float, z1: float, z2: float, y0 := 0.0, y1 := 2.8) -> void:
	_body(Vector3(0.2, y1 - y0, z2 - z1), Vector3(x, (y0 + y1) / 2.0, (z1 + z2) / 2.0), WALL_COLOR)


func _wall_z(z: float, x1: float, x2: float, y0 := 0.0, y1 := 2.8) -> void:
	_body(Vector3(x2 - x1, y1 - y0, 0.2), Vector3((x1 + x2) / 2.0, (y0 + y1) / 2.0, z), WALL_COLOR)


func _house_light(pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = true
	add_child(l)
	house_lights.append(l)
	house_light_base.append(energy)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.28, 0.4)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.07, 0.14)
	e.fog_density = 0.01
	we.environment = e
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 25, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	add_child(moon)


func _build_house() -> void:
	# Piso e teto
	_body(Vector3(10, 0.1, 8), Vector3(0, -0.05, 0), Color(0.45, 0.3, 0.2))
	_deco(Vector3(10, 0.1, 8), Vector3(0, 2.85, 0), Color(0.8, 0.78, 0.76))
	_deco(Vector3(4, 0.02, 4), Vector3(-3, 0.01, -2), Color(0.75, 0.82, 0.85)) # azulejo do banheiro

	# Paredes externas
	_wall_z(-4, -5, 5)
	_wall_x(-5, -4, 4)
	_wall_x(5, -4, 4)
	# Fachada: janela do quarto (x -3.5..-2) e porta (x 2..3)
	_wall_z(4, -5, -3.5)
	_wall_z(4, -3.5, -2.0, 0.0, 1.0)
	_wall_z(4, -3.5, -2.0, 2.2, 2.8)
	_wall_z(4, -2.0, 2.0)
	_wall_z(4, 2.0, 3.0, 2.1, 2.8)
	_wall_z(4, 3.0, 5.0)
	# Parede interna (quartos | sala) com portas
	_wall_x(-1, -4, -2.5)
	_wall_x(-1, -1.5, 1.5)
	_wall_x(-1, 2.5, 4)
	_wall_x(-1, -2.5, -1.5, 2.1, 2.8)
	_wall_x(-1, 1.5, 2.5, 2.1, 2.8)
	_wall_z(0, -5, -1)

	# Vidro da janela (sólido e interativo)
	_body(Vector3(1.5, 1.2, 0.04), Vector3(-2.75, 1.6, 4.0), Color(0.6, 0.75, 1.0), "janela", 0.0, null, 0.25)

	# Porta da frente (pivô na dobradiça)
	door_pivot = Node3D.new()
	door_pivot.position = Vector3(2.0, 0.0, 4.0)
	add_child(door_pivot)
	_body(Vector3(1.0, 2.1, 0.06), Vector3(0.5, 1.05, 0), Color(0.35, 0.2, 0.12), "porta", 0.0, door_pivot)
	_deco_mesh(_sphere(0.04), Vector3(0.9, 1.0, 0.06), Color(0.85, 0.7, 0.3), 0.0, door_pivot)

	# Sala
	var fabric := Color(0.28, 0.33, 0.42)
	_body(Vector3(0.95, 0.45, 2.2), Vector3(4.4, 0.225, 1.2), fabric, "sofa")
	_body(Vector3(0.25, 0.9, 2.2), Vector3(4.85, 0.45, 1.2), fabric.darkened(0.1), "sofa")
	_body(Vector3(0.7, 0.4, 1.1), Vector3(3.3, 0.2, 1.2), Color(0.25, 0.17, 0.12))
	_body(Vector3(0.4, 0.5, 1.5), Vector3(-0.65, 0.25, 0.3), Color(0.2, 0.14, 0.1))
	_body(Vector3(0.08, 0.7, 1.2), Vector3(-0.8, 0.85, 0.3), Color(0.04, 0.04, 0.06), "tv")
	_deco(Vector3(3.0, 0.02, 2.4), Vector3(3.4, 0.01, 1.2), Color(0.45, 0.15, 0.17))  # tapete

	# Mesa de jantar e cadeiras
	_body(Vector3(1.4, 0.75, 0.9), Vector3(2.2, 0.375, -1.2), Color(0.4, 0.27, 0.17), "mesa")
	for c in [Vector3(1.6, 0.25, -0.45), Vector3(2.8, 0.25, -0.45), Vector3(1.6, 0.25, -1.95), Vector3(2.8, 0.25, -1.95)]:
		_body(Vector3(0.42, 0.5, 0.42), c, Color(0.3, 0.2, 0.14))

	# Cozinha
	_body(Vector3(3.4, 0.9, 0.7), Vector3(2.6, 0.45, -3.55), Color(0.85, 0.85, 0.82))
	_deco(Vector3(3.4, 0.6, 0.4), Vector3(2.6, 2.1, -3.75), Color(0.6, 0.5, 0.4))
	_body(Vector3(0.8, 1.8, 0.7), Vector3(0.45, 0.9, -3.55), Color(0.9, 0.9, 0.92), "geladeira")
	_body(Vector3(0.55, 0.3, 0.4), Vector3(2.0, 1.05, -3.6), Color(0.15, 0.15, 0.17), "microondas")
	var glass := _deco(Vector3(0.36, 0.22, 0.02), Vector3(1.95, 1.05, -3.39), Color(0.1, 0.12, 0.16))
	micro_glass_mat = glass.material_override as StandardMaterial3D

	# Quarto
	var bed := _body(Vector3(2.0, 0.5, 1.1), Vector3(-3.9, 0.25, 0.95), Color(0.85, 0.85, 0.9), "cama")
	_deco(Vector3(1.4, 0.08, 1.12), Vector3(0.3, 0.27, 0.0), Color(0.3, 0.35, 0.6), 0.0, bed)   # cobertor
	_deco(Vector3(0.45, 0.12, 0.8), Vector3(-0.7, 0.3, 0.0), Color(0.95, 0.95, 1.0), 0.0, bed)  # travesseiro
	_body(Vector3(0.95, 2.0, 0.6), Vector3(-1.62, 1.0, 3.65), Color(0.4, 0.28, 0.18), "armario")
	_body(Vector3(0.45, 0.5, 0.45), Vector3(-4.7, 0.25, 2.0), Color(0.4, 0.28, 0.18))
	_deco_mesh(_cyl(0.1, 0.16, 0.22), Vector3(-4.7, 0.62, 2.0), Color(1.0, 0.8, 0.5), 1.5)  # abajur

	# Banheiro
	_body(Vector3(1.1, 2.2, 1.1), Vector3(-4.35, 1.1, -3.35), Color(0.7, 0.85, 1.0), "chuveiro", 0.0, null, 0.25)
	_deco_mesh(_cyl(0.1, 0.1, 0.03), Vector3(-4.6, 2.0, -3.7), Color(0.7, 0.7, 0.75))
	_body(Vector3(0.8, 0.85, 0.5), Vector3(-2.0, 0.425, -3.65), Color(0.95, 0.95, 0.95), "pia")
	_body(Vector3(0.7, 0.8, 0.04), Vector3(-2.0, 1.6, -3.88), Color(0.7, 0.8, 0.9), "espelho")
	_body(Vector3(0.4, 0.42, 0.6), Vector3(-4.5, 0.21, -0.8), Color(0.95, 0.95, 0.95), "vaso")

	# Luzes internas (guardadas para dimmer/flicker)
	_house_light(Vector3(3.0, 2.4, 1.0), Color(1.0, 0.78, 0.5), 1.8, 7.0)
	_house_light(Vector3(2.5, 2.4, -2.6), Color(1.0, 0.95, 0.85), 1.6, 6.0)
	_house_light(Vector3(-3.0, 2.3, 2.0), Color(1.0, 0.75, 0.5), 1.4, 5.0)
	_house_light(Vector3(-3.0, 2.3, -2.0), Color(0.9, 0.95, 1.0), 1.4, 5.0)
	for p in [Vector3(3, 2.78, 1), Vector3(2.5, 2.78, -2.6), Vector3(-3, 2.78, 2), Vector3(-3, 2.78, -2)]:
		_deco(Vector3(0.4, 0.04, 0.4), p, Color(1.0, 0.9, 0.7), 2.0)

	# Luz da varanda
	var porch := OmniLight3D.new()
	porch.position = Vector3(2.5, 2.5, 4.6)
	porch.light_color = Color(1.0, 0.8, 0.5)
	porch.light_energy = 1.5
	porch.omni_range = 6.0
	add_child(porch)


func _build_yard() -> void:
	_body(Vector3(60, 0.1, 60), Vector3(0, -0.07, 2), Color(0.1, 0.24, 0.12))
	_deco(Vector3(1.2, 0.03, 6.0), Vector3(2.5, 0.0, 7.0), Color(0.55, 0.55, 0.55))  # caminho
	# Limites do quintal
	_invisible_wall(Vector3(30, 4, 0.5), Vector3(0, 2, 14.5))
	_invisible_wall(Vector3(0.5, 4, 25), Vector3(-14, 2, 2))
	_invisible_wall(Vector3(0.5, 4, 25), Vector3(14, 2, 2))
	_invisible_wall(Vector3(30, 4, 0.5), Vector3(0, 2, -9))
	# Mureta visual
	_deco(Vector3(28, 0.8, 0.15), Vector3(0, 0.4, 14.0), Color(0.75, 0.75, 0.72))
	# Árvores
	for tp in [Vector3(-9, 0, 6), Vector3(9, 0, 10), Vector3(-10, 0, 11), Vector3(10, 0, -6), Vector3(-9, 0, -6)]:
		_deco_mesh(_cyl(0.15, 0.2, 2.2), tp + Vector3(0, 1.1, 0), Color(0.3, 0.2, 0.12))
		_deco_mesh(_sphere(1.4), tp + Vector3(0, 3.0, 0), Color(0.1, 0.35, 0.15))
	# Poste de rua
	_deco_mesh(_cyl(0.05, 0.07, 4.0), Vector3(6, 2.0, 11), Color(0.15, 0.15, 0.17))
	_deco_mesh(_sphere(0.25), Vector3(6, 4.1, 11), Color(1.0, 0.85, 0.55), 2.5)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(6, 3.9, 11)
	lamp.light_color = Color(1.0, 0.85, 0.55)
	lamp.light_energy = 1.6
	lamp.omni_range = 12.0
	add_child(lamp)


func _build_man() -> void:
	man = Node3D.new()
	man.position = MAN_POS
	man.rotation_degrees.y = 12.0
	man.visible = false
	add_child(man)

	var skin := Color(0.33, 0.2, 0.14)
	var tunic := Color(0.92, 0.9, 0.84)
	var gold := Color(0.9, 0.72, 0.3)
	var hair := Color(0.07, 0.05, 0.05)

	_deco_mesh(_capsule(0.2, 0.75), Vector3(0, 0.22, 0), tunic, 0.0, man, Vector3(90, 0, 0))
	_deco_mesh(_cyl(0.205, 0.205, 0.08), Vector3(0, 0.22, 0.12), gold, 0.3, man, Vector3(90, 0, 0))  # cinto
	_deco_mesh(_sphere(0.14), Vector3(0, 0.2, -0.58), skin, 0.0, man)                                # cabeça
	_deco_mesh(_sphere(0.12), Vector3(0, 0.3, -0.58), hair, 0.0, man)                                # topo do cabelo
	_deco_mesh(TorusMesh.new(), Vector3(0, 0.55, -0.58), gold, 1.5, man).scale = Vector3(0.14, 0.14, 0.14)  # aura/halo

	# Dreads espalhados no chão
	for i in 14:
		var a := lerpf(-75.0, 75.0, float(i) / 13.0)
		var pv := Node3D.new()
		pv.position = Vector3(0, 0.1, -0.58)
		pv.rotation_degrees.y = a
		man.add_child(pv)
		_deco_mesh(_capsule(0.028, 0.6), Vector3(0, 0, -0.3), hair, 0.0, pv, Vector3(90, 0, 0))

	for s in [-1.0, 1.0]:
		_deco_mesh(_capsule(0.06, 0.5), Vector3(0.34 * s, 0.15, 0.1), skin, 0.0, man, Vector3(90, 15.0 * s, 0))
		_deco_mesh(_capsule(0.09, 0.8), Vector3(0.13 * s, 0.12, 0.85), Color(0.75, 0.73, 0.68), 0.0, man, Vector3(90, 6.0 * s, 0))
		_deco(Vector3(0.14, 0.1, 0.3), Vector3(0.13 * s, 0.06, 1.33), Color(0.35, 0.22, 0.12), 0.0, man)
		var w := _build_wing(man, s)
		w.position = Vector3(0.25 * s, 0.08, -0.2)
		w.rotation_degrees.x = -90.0
		man_wings.append(w)

	# Luz dourada, feixe do céu, cratera e penas pelo chão
	man_light = OmniLight3D.new()
	man_light.position = MAN_POS + Vector3(0, 1.2, 0.3)
	man_light.light_color = Color(1.0, 0.85, 0.5)
	man_light.light_energy = 0.0
	man_light.omni_range = 9.0
	add_child(man_light)

	beam_mat = StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color = Color(1.0, 0.95, 0.7, 0.0)
	var beam := MeshInstance3D.new()
	beam.mesh = _cyl(0.9, 0.9, 40.0)
	beam.material_override = beam_mat
	beam.position = Vector3(MAN_POS.x, 20.0, MAN_POS.z)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)

	crater = _deco_mesh(_cyl(2.4, 2.4, 0.03), Vector3(MAN_POS.x, 0.0, MAN_POS.z + 0.2), Color(0.12, 0.09, 0.07))
	crater.visible = false
	debris = Node3D.new()
	debris.visible = false
	add_child(debris)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 22:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(1.5, 3.5)
		var fpos := Vector3(MAN_POS.x + cos(ang) * dist, 0.03, MAN_POS.z + sin(ang) * dist)
		var f := _deco(Vector3(0.06, 0.01, 0.3), fpos, Color(0.97, 0.95, 0.9), 0.2, debris)
		f.rotation_degrees.y = rng.randf() * 360.0


func _build_wing(parent: Node3D, side: float) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	for layer in 2:
		var n := 9 if layer == 0 else 7
		for i in n:
			var t := float(i) / float(n - 1)
			var ang := lerpf(40.0, 100.0, t)
			var length := 1.5 + 0.9 * sin(t * PI)
			var width := 0.22
			if layer == 1:
				length *= 0.6
				width = 0.17
			var fp := Node3D.new()
			fp.rotation_degrees.z = -ang * side
			fp.position.z = 0.015 * i + (0.12 if layer == 1 else 0.0)
			pivot.add_child(fp)
			var col := Color(0.97, 0.95, 0.9).lerp(Color(0.82, 0.84, 0.92), t * 0.6)
			_deco(Vector3(width, length, 0.025), Vector3(0, length / 2.0, 0), col, 0.15, fp)
	return pivot


func _make_marmita(hot: bool) -> Node3D:
	var root := Node3D.new()
	root.rotation_degrees = Vector3(-15, 15, 0)
	_deco(Vector3(0.2, 0.06, 0.14), Vector3.ZERO, Color(0.9, 0.9, 0.95), 0.0, root)
	var food := Color(0.95, 0.55, 0.2) if hot else Color(0.6, 0.45, 0.3)
	_deco(Vector3(0.17, 0.02, 0.11), Vector3(0, 0.035, 0), food, 0.6 if hot else 0.0, root)
	return root


# ============================================================ HUD
func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.set_content_margin_all(12)
	return s


func _full_rect(parent: Control, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	crisis_rect = _full_rect(root, Color(0.85, 0.05, 0.05, 0.0))
	fade_rect = _full_rect(root, Color(0, 0, 0, 1))
	flash_rect = _full_rect(root, Color(1, 1, 1, 0))

	# Mira
	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.7)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -2
	cross.offset_right = 2
	cross.offset_top = -2
	cross.offset_bottom = 2
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)

	# Lista de missões
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16
	panel.offset_top = 16
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0, 0, 0, 0.45)))
	root.add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	vb.add_child(_label("MISSÕES", 18, Color(1.0, 0.88, 0.5)))
	for m in MISSIONS:
		var l := _label("", 15, Color.WHITE)
		vb.add_child(l)
		mission_labels.append(l)
	vb.add_child(_label("WASD mover | Mouse olhar | E ou clique: interagir | Esc: pausa", 12, Color(1, 1, 1, 0.55)))

	# Objetivo atual e timer do microondas
	objective_label = _label("", 20, Color(1.0, 0.88, 0.5))
	objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	objective_label.offset_left = -400
	objective_label.offset_right = 400
	objective_label.offset_top = 18
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(objective_label)

	micro_label = _label("", 22, Color(1.0, 0.8, 0.4))
	micro_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	micro_label.offset_left = -200
	micro_label.offset_right = 200
	micro_label.offset_top = 56
	micro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	micro_label.visible = false
	root.add_child(micro_label)

	# Prompt de interação
	prompt_label = _label("", 22, Color.WHITE)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	prompt_label.offset_left = -300
	prompt_label.offset_right = 300
	prompt_label.offset_top = 40
	prompt_label.offset_bottom = 80
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_constant_override("outline_size", 8)
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	root.add_child(prompt_label)

	# Legenda dos diálogos
	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_panel.offset_left = 120
	subtitle_panel.offset_right = -120
	subtitle_panel.offset_top = -150
	subtitle_panel.offset_bottom = -30
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_panel.add_theme_stylebox_override("panel", _panel_style(Color(0, 0, 0, 0.7)))
	subtitle_panel.visible = false
	root.add_child(subtitle_panel)
	subtitle_label = _label("", 22, Color(0.97, 0.97, 1.0))
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle_panel.add_child(subtitle_label)

	# Cartão de título
	title_label = _label("", 54, Color(1.0, 0.88, 0.5))
	title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.modulate.a = 0.0
	root.add_child(title_label)

	# "CRISE DE CLT!"
	crisis_label = _label("CRISE DE CLT!", 72, Color(1.0, 0.15, 0.15))
	crisis_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	crisis_label.offset_left = -400
	crisis_label.offset_right = 400
	crisis_label.offset_top = 110
	crisis_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crisis_label.add_theme_constant_override("outline_size", 14)
	crisis_label.add_theme_color_override("font_outline_color", Color.BLACK)
	crisis_label.visible = false
	root.add_child(crisis_label)

	# Pausa
	pause_root = Control.new()
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.visible = false
	root.add_child(pause_root)
	var pbg := ColorRect.new()
	pbg.color = Color(0, 0, 0, 0.65)
	pbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(pbg)
	var pc := CenterContainer.new()
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(pc)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	pc.add_child(pv)
	var pt := _label("PAUSADO", 36, Color(1.0, 0.88, 0.5))
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(pt)
	var resume := Button.new()
	resume.text = "Retomar"
	resume.custom_minimum_size = Vector2(300, 48)
	resume.pressed.connect(_toggle_pause)
	pv.add_child(resume)
	var quit := Button.new()
	quit.text = "Salvar e voltar ao menu"
	quit.custom_minimum_size = Vector2(300, 48)
	quit.pressed.connect(_go_menu)
	pv.add_child(quit)

	# Tela final
	end_root = Control.new()
	end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_root.visible = false
	root.add_child(end_root)
	var ebg := ColorRect.new()
	ebg.color = Color(0, 0, 0, 1)
	ebg.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_root.add_child(ebg)
	var ec := CenterContainer.new()
	ec.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_root.add_child(ec)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 16)
	ec.add_child(ev)
	var e1 := _label("FIM DO PRÓLOGO", 56, Color(1.0, 0.88, 0.5))
	e1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(e1)
	var e2 := _label("Um anjo no sofá. Uma reunião às 7h45. O Capítulo 1 vem aí.", 22, Color(0.9, 0.9, 1.0))
	e2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(e2)
	var back := Button.new()
	back.text = "Voltar ao menu"
	back.custom_minimum_size = Vector2(300, 52)
	back.pressed.connect(_go_menu)
	ev.add_child(back)


func _update_hud() -> void:
	var cur: int = STAGE_MISSION[stage]
	for i in mission_labels.size():
		var l := mission_labels[i]
		if i < cur:
			l.text = "[x] " + MISSIONS[i]
			l.modulate = Color(0.6, 0.9, 0.6, 0.75)
		elif i == cur:
			l.text = "[>] " + MISSIONS[i]
			l.modulate = Color(1.0, 0.88, 0.5)
		else:
			l.text = "[ ] " + MISSIONS[i]
			l.modulate = Color(1, 1, 1, 0.55)
	objective_label.text = "Objetivo: " + STAGE_OBJECTIVE[stage]
