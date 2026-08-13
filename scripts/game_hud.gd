extends CanvasLayer

signal start_wave_pressed
signal speed_selected(speed: int)
signal build_requested(tower_type: String)
signal upgrade_requested(branch: String)
signal sell_requested
signal priority_requested
signal ability_requested(index: int)
signal card_selected(index: int)
signal card_lock_requested(index: int)
signal reroll_requested
signal auction_card_requested(index: int)
signal auction_skip_requested
signal evolution_selected(index: int)
signal relic_selected(index: int)
signal risk_contract_requested
signal revive_requested
signal restart_requested
signal menu_requested
signal continue_requested

const Rules = preload("res://scripts/game_rules.gd")

var root: Control
var wave_label: Label
var gold_label: Label
var wave_timer_label: Label
var state_label: Label
var danger_label: Label
var message_label: Label
var synergy_label: Label
var hero_label: Label
var start_button: Button
var speed_buttons: Dictionary = {}
var ability_buttons: Array[Button] = []
var selection_panel: PanelContainer
var selection_box: VBoxContainer
var draft_overlay: Control
var draft_cards_box: HBoxContainer
var draft_reroll_button: Button
var draft_skip_button: Button
var draft_title: Label
var draft_subtitle: Label
var risk_contract_button: Button
var revive_button: Button
var outcome_overlay: Control
var outcome_title: Label
var outcome_text: Label
var outcome_continue: Button
var hover_help: Label

var gold_color := Color("#e4ba55")
var parchment := Color("#d8c49b")
var panel_dark := Color("#201f1b")
var panel_mid := Color("#343027")
var red_royal := Color("#87383b")

func _ready() -> void:
	_build_theme()
	_build_top_bar()
	_build_side_panels()
	_build_ability_bar()
	_build_selection_panel()
	_build_draft_overlay()
	_build_outcome_overlay()

func update_status(data: Dictionary) -> void:
	wave_label.text = "ONDA %d / 20" % int(data.wave) if int(data.wave) <= 20 else "INFINITO %d" % int(data.wave)
	gold_label.text = "%d OURO" % int(data.gold)
	var elapsed := floori(float(data.wave_elapsed))
	if str(data.state) == "combat":
		wave_timer_label.text = "TEMPO  %d:%02d" % [elapsed / 60, elapsed % 60]
	else:
		wave_timer_label.text = "TEMPO  --:--"
	wave_timer_label.modulate = parchment
	state_label.text = str(data.state_text).to_upper()
	danger_label.visible = bool(data.danger)
	if danger_label.visible:
		danger_label.text = "AMEACA AO TRONO - VELOCIDADE 1x"
	var hp_text := "CAIDO %.1fs" % float(data.hero_respawn) if not bool(data.hero_alive) else "%d / %d" % [int(data.hero_hp), int(data.hero_max_hp)]
	hero_label.text = "%s  %s" % [str(data.hero_name), hp_text]
	start_button.visible = str(data.state) == "prep"
	start_button.disabled = not bool(data.can_start)
	risk_contract_button.visible = str(data.state) == "prep" and bool(data.risk_available)
	risk_contract_button.button_pressed = bool(data.risk_active)
	risk_contract_button.text = "RISCO: ATIVO (+25% / +60%)" if bool(data.risk_active) else "ATIVAR CONTRATO DE RISCO"
	revive_button.visible = str(data.state) == "combat" and bool(data.revive_available)
	revive_button.disabled = not bool(data.revive_affordable)
	revive_button.text = "RESSUSCITAR - 500 OURO"
	for speed in speed_buttons:
		var button: Button = speed_buttons[speed]
		button.disabled = not bool(data.speed_unlocks.get(speed, false))
		button.button_pressed = int(data.speed) == int(speed)
		if button.disabled:
			button.tooltip_text = "Desbloqueie jogando a campanha."
	update_abilities(data.cooldowns, bool(data.hero_alive), str(data.state) == "combat", data.ability_names, data.ability_descriptions)

func update_synergies(categories: Dictionary) -> void:
	var lines: Array[String] = ["SINERGIAS"]
	if categories.is_empty():
		lines.append("Escolha cartas para formar conjuntos 2/4.")
	else:
		for category in ["Disparos", "Cerco", "Tempestade", "Sagrado", "Guardiao", "Realeza", "Necromancia", "Inverno", "Draconico"]:
			var count := int(categories.get(category, 0))
			if count > 0:
				lines.append("%s  %d/4" % [category, count])
				lines.append(Rules.category_bonus_text(category, count))
	synergy_label.text = "\n".join(lines)

func update_abilities(cooldowns: Array, hero_alive: bool, in_combat: bool, names: Array, descriptions: Array) -> void:
	for index in ability_buttons.size():
		var remaining := float(cooldowns[index])
		ability_buttons[index].text = names[index] if remaining <= 0.0 else "%s  %.1fs" % [names[index], remaining]
		ability_buttons[index].disabled = not hero_alive or not in_combat or remaining > 0.0
		ability_buttons[index].tooltip_text = str(descriptions[index])

func show_message(text: String, color: Color = Color.WHITE) -> void:
	message_label.text = text
	message_label.modulate = color
	message_label.visible = not text.is_empty()

func set_help(text: String) -> void:
	hover_help.text = text

func hide_selection() -> void:
	selection_panel.visible = false

func show_empty_slot(gold: int, locked: bool = false, locked_until_wave: int = 0) -> void:
	_clear_children(selection_box)
	selection_panel.visible = true
	selection_box.add_child(_title("PONTO DE CONSTRUCAO"))
	if locked:
		selection_box.add_child(_body("PONTO EM RECUPERACAO\nA venda integral bloqueou este local durante a onda %d." % locked_until_wave))
		return
	selection_box.add_child(_body("Construa apenas durante a preparacao. Torres sao permanentes e invulneraveis."))
	for tower_type in Rules.TOWER_ORDER:
		var definition: Dictionary = Rules.TOWERS[tower_type]
		var button := _button("%s  -  %d ouro" % [definition.short_name, int(definition.cost)])
		button.disabled = gold < int(definition.cost)
		button.pressed.connect(func() -> void: build_requested.emit(tower_type))
		selection_box.add_child(button)
	selection_box.add_child(_small("Ataque: Arqueiros, Bombarda, Tempestade e Solar.\nEspecialistas: Cripta, Estandarte, Gelo e Poleiro."))

func show_tower(tower_data: Dictionary, gold: int) -> void:
	_clear_children(selection_box)
	selection_panel.visible = true
	selection_box.add_child(_title(str(tower_data.name).to_upper()))
	selection_box.add_child(_body("Nivel %d/5\nDano: %d   Alcance: %d\nCadencia: %.2fs" % [int(tower_data.level), int(tower_data.damage), int(tower_data.range), float(tower_data.cooldown)]))
	if int(tower_data.level) < 5:
		var cost := int(tower_data.upgrade_cost)
		if int(tower_data.level) == 2:
			for branch_id in tower_data.branches:
				var branch: Dictionary = tower_data.branches[branch_id]
				var branch_button := _button("%s  -  %d" % [branch.name, cost])
				branch_button.tooltip_text = branch.description
				branch_button.disabled = gold < cost
				branch_button.pressed.connect(func() -> void: upgrade_requested.emit(branch_id))
				selection_box.add_child(branch_button)
		elif int(tower_data.level) == 4:
			for mastery_id in tower_data.masteries:
				var mastery: Dictionary = tower_data.masteries[mastery_id]
				var mastery_button := _button("%s  -  %d" % [mastery.name, cost])
				mastery_button.tooltip_text = mastery.description
				mastery_button.disabled = gold < cost
				mastery_button.pressed.connect(func() -> void: upgrade_requested.emit(mastery_id))
				selection_box.add_child(mastery_button)
		else:
			var label := "Melhoria basica" if int(tower_data.level) == 1 else "Mecanismo da especializacao"
			var upgrade_button := _button("%s  -  %d ouro" % [label, cost])
			upgrade_button.disabled = gold < cost
			upgrade_button.pressed.connect(func() -> void: upgrade_requested.emit(""))
			selection_box.add_child(upgrade_button)
	else:
		selection_box.add_child(_small("EVOLUCAO COMPLETA"))
	var priority_button := _button("Alvo: %s" % str(tower_data.priority))
	priority_button.pressed.connect(func() -> void: priority_requested.emit())
	selection_box.add_child(priority_button)
	var sell_button := _button("Vender por %d ouro" % int(tower_data.sell_value), true)
	sell_button.pressed.connect(func() -> void: sell_requested.emit())
	selection_box.add_child(sell_button)

func show_cards(cards: Array[Dictionary], categories: Dictionary, rerolls: int, owned: Dictionary, locked_index: int = -1, free_rerolls: bool = false) -> void:
	draft_overlay.visible = true
	draft_title.text = "CONSELHO DE GUERRA"
	draft_subtitle.text = "Escolha uma de quatro cartas. Voce pode preservar uma delas durante o rerrolamento."
	draft_reroll_button.visible = true
	draft_skip_button.visible = false
	_clear_children(draft_cards_box)
	for index in cards.size():
		var card: Dictionary = cards[index]
		var category_count := int(categories.get(card.category, 0))
		var rank := int(owned.get(card.id, 0))
		var detail := "GRAU %d -> %d/%d\n%s  %d -> %d\n%s" % [rank, rank + 1, int(card.max), card.category, category_count, category_count + 1, Rules.category_bonus_text(card.category, category_count + 1)]
		var panel := _choice_panel(card, detail, "ESCOLHER", func() -> void: card_selected.emit(index))
		var box: VBoxContainer = panel.get_child(0)
		var lock := _button("DESTRAVAR" if index == locked_index else "TRAVAR NO RERROLAMENTO", true)
		lock.set_meta("card_action", "lock")
		lock.pressed.connect(func() -> void: card_lock_requested.emit(index))
		box.add_child(lock)
		draft_cards_box.add_child(panel)
	draft_reroll_button.text = "NOVO SORTEIO GRATIS (+5% VIDA)" if free_rerolls else "NOVO SORTEIO (%d)" % rerolls
	draft_reroll_button.disabled = rerolls <= 0 and not free_rerolls

func show_auction(cards: Array[Dictionary], gold: int, price: int, owned: Dictionary) -> void:
	draft_overlay.visible = true
	draft_title.text = "LEILAO DE GUERRA"
	draft_subtitle.text = "Compre no maximo uma carta rejeitada por %d ouro ou continue sem comprar." % price
	draft_reroll_button.visible = false
	draft_skip_button.visible = true
	_clear_children(draft_cards_box)
	for index in cards.size():
		var card: Dictionary = cards[index]
		var rank := int(owned.get(card.id, 0))
		var panel := _choice_panel(card, "GRAU %d -> %d/%d" % [rank, rank + 1, int(card.max)], "COMPRAR - %d OURO" % price, func() -> void: auction_card_requested.emit(index))
		var choose: Button = panel.get_child(0).get_child(panel.get_child(0).get_child_count() - 1)
		choose.disabled = gold < price or rank >= int(card.max)
		draft_cards_box.add_child(panel)

func show_evolutions(card: Dictionary, evolutions: Array[Dictionary]) -> void:
	draft_overlay.visible = true
	draft_title.text = "EVOLUCAO: %s" % str(card.title).to_upper()
	draft_subtitle.text = "O grau 3 exige uma especializacao permanente para esta tentativa."
	draft_reroll_button.visible = false
	draft_skip_button.visible = false
	_clear_children(draft_cards_box)
	for index in evolutions.size():
		var evolution: Dictionary = evolutions[index]
		var display := {"title": evolution.title, "description": evolution.description, "rarity": "lendaria"}
		draft_cards_box.add_child(_choice_panel(display, "EVOLUCAO PERMANENTE DA CARTA", "EVOLUIR", func() -> void: evolution_selected.emit(index)))

func show_relics(relics: Array[Dictionary]) -> void:
	draft_overlay.visible = true
	draft_title.text = "TESOURO DO COMANDANTE"
	draft_subtitle.text = "Reliquias alteram toda a construcao da tentativa e nao ocupam o draft normal."
	draft_reroll_button.visible = false
	draft_skip_button.visible = false
	_clear_children(draft_cards_box)
	for index in relics.size():
		var relic: Dictionary = relics[index]
		draft_cards_box.add_child(_choice_panel(relic, "RELIQUIA UNICA", "REIVINDICAR", func() -> void: relic_selected.emit(index)))

func _choice_panel(card: Dictionary, detail: String, action_text: String, action: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(270, 330)
	var rarity := str(card.get("rarity", "comum"))
	panel.add_theme_stylebox_override("panel", _style(Color("#2d2a24"), Rules.RARITY_COLORS.get(rarity, gold_color), 3, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var rarity_label := _small(rarity.to_upper())
	rarity_label.modulate = Rules.RARITY_COLORS.get(rarity, gold_color)
	box.add_child(rarity_label)
	box.add_child(_title(str(card.title).to_upper()))
	var description := _body(str(card.description))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(description)
	box.add_child(_small(detail))
	var choose := _button(action_text)
	choose.set_meta("card_action", "choose")
	choose.pressed.connect(action)
	box.add_child(choose)
	return panel

func hide_cards() -> void:
	draft_overlay.visible = false

func show_outcome(victory: bool, title: String, description: String, can_continue: bool = false) -> void:
	outcome_overlay.visible = true
	outcome_title.text = title
	outcome_title.modulate = gold_color if victory else Color("#d45c58")
	outcome_text.text = description
	outcome_continue.visible = victory and can_continue

func hide_outcome() -> void:
	outcome_overlay.visible = false

func _build_theme() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman"])
	theme.default_font = font
	theme.default_font_size = 16
	root.theme = theme

func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.size = Vector2(1244, 58)
	panel.add_theme_stylebox_override("panel", _style(Color(0.10, 0.10, 0.085, 0.96), Color("#a88f62"), 2, 8))
	root.add_child(panel)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	wave_label = _title("ONDA 1 / 20")
	wave_label.custom_minimum_size.x = 132
	box.add_child(wave_label)
	gold_label = _title("180 OURO")
	gold_label.modulate = gold_color
	gold_label.custom_minimum_size.x = 128
	box.add_child(gold_label)
	wave_timer_label = _title("TEMPO  --:--")
	wave_timer_label.custom_minimum_size.x = 145
	box.add_child(wave_timer_label)
	state_label = _body("PREPARACAO")
	state_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(state_label)
	for speed in [1, 2, 4]:
		var speed_button := _button("%dx" % speed)
		speed_button.toggle_mode = true
		speed_button.custom_minimum_size = Vector2(56, 38)
		speed_button.pressed.connect(func() -> void: speed_selected.emit(speed))
		speed_buttons[speed] = speed_button
		box.add_child(speed_button)
	danger_label = _title("")
	danger_label.position = Vector2(390, 82)
	danger_label.size = Vector2(500, 36)
	danger_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	danger_label.modulate = Color("#ef6b5c")
	danger_label.visible = false
	root.add_child(danger_label)
	message_label = _title("")
	message_label.position = Vector2(350, 112)
	message_label.size = Vector2(580, 32)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(message_label)

func _build_side_panels() -> void:
	var synergy_panel := PanelContainer.new()
	synergy_panel.position = Vector2(18, 92)
	synergy_panel.size = Vector2(246, 174)
	synergy_panel.add_theme_stylebox_override("panel", _style(Color(0.10, 0.11, 0.095, 0.9), Color(0.58, 0.49, 0.33, 0.75), 1, 8))
	root.add_child(synergy_panel)
	synergy_label = _small("SINERGIAS\nEscolha cartas para formar conjuntos 2/4.")
	synergy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	synergy_panel.add_child(synergy_label)
	hover_help = _small("Clique em um ponto dourado para construir. Clique no mapa para mover o defensor.")
	hover_help.position = Vector2(18, 276)
	hover_help.size = Vector2(246, 112)
	hover_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hover_help)

func _build_ability_bar() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 632)
	panel.size = Vector2(830, 70)
	panel.add_theme_stylebox_override("panel", _style(Color(0.10, 0.10, 0.085, 0.96), Color("#756348"), 2, 8))
	root.add_child(panel)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	hero_label = _body("GUARDIAO  180 / 180")
	hero_label.custom_minimum_size.x = 188
	box.add_child(hero_label)
	for index in 3:
		var button := _button(["Q  GOLPE SISMICO", "W  INVESTIDA REAL", "R  JULGAMENTO"][index])
		button.custom_minimum_size = Vector2(190, 42)
		button.pressed.connect(func() -> void: ability_requested.emit(index))
		ability_buttons.append(button)
		box.add_child(button)
	start_button = _button("INICIAR ONDA")
	start_button.position = Vector2(1040, 640)
	start_button.size = Vector2(222, 55)
	start_button.add_theme_stylebox_override("normal", _style(red_royal, Color("#d6aa58"), 2, 8))
	start_button.pressed.connect(func() -> void: start_wave_pressed.emit())
	root.add_child(start_button)
	risk_contract_button = _button("ATIVAR CONTRATO DE RISCO")
	risk_contract_button.position = Vector2(852, 632)
	risk_contract_button.size = Vector2(182, 32)
	risk_contract_button.toggle_mode = true
	risk_contract_button.visible = false
	risk_contract_button.pressed.connect(func() -> void: risk_contract_requested.emit())
	root.add_child(risk_contract_button)
	revive_button = _button("RESSUSCITAR - 500 OURO")
	revive_button.position = Vector2(852, 670)
	revive_button.size = Vector2(182, 32)
	revive_button.visible = false
	revive_button.pressed.connect(func() -> void: revive_requested.emit())
	root.add_child(revive_button)

func _build_selection_panel() -> void:
	selection_panel = PanelContainer.new()
	selection_panel.position = Vector2(942, 92)
	selection_panel.size = Vector2(320, 520)
	selection_panel.add_theme_stylebox_override("panel", _style(Color(0.10, 0.10, 0.085, 0.97), Color("#a88f62"), 2, 10))
	selection_panel.visible = false
	root.add_child(selection_panel)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	selection_panel.add_child(scroll)
	selection_box = VBoxContainer.new()
	selection_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_box.add_theme_constant_override("separation", 12)
	scroll.add_child(selection_box)

func _build_draft_overlay() -> void:
	draft_overlay = Control.new()
	draft_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draft_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	draft_overlay.visible = false
	root.add_child(draft_overlay)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.025, 0.03, 0.026, 0.93)
	draft_overlay.add_child(backdrop)
	draft_title = _title("CONSELHO DE GUERRA")
	draft_title.position = Vector2(240, 48)
	draft_title.size = Vector2(800, 55)
	draft_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	draft_title.add_theme_font_size_override("font_size", 32)
	draft_title.modulate = gold_color
	draft_overlay.add_child(draft_title)
	draft_subtitle = _body("Escolha uma carta. Investir em ouro agora significa recusar poder imediato.")
	draft_subtitle.position = Vector2(180, 105)
	draft_subtitle.size = Vector2(920, 45)
	draft_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	draft_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	draft_overlay.add_child(draft_subtitle)
	draft_cards_box = HBoxContainer.new()
	draft_cards_box.position = Vector2(76, 158)
	draft_cards_box.size = Vector2(1128, 350)
	draft_cards_box.add_theme_constant_override("separation", 16)
	draft_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	draft_overlay.add_child(draft_cards_box)
	draft_reroll_button = _button("NOVO SORTEIO")
	draft_reroll_button.position = Vector2(515, 545)
	draft_reroll_button.size = Vector2(250, 50)
	draft_reroll_button.pressed.connect(func() -> void: reroll_requested.emit())
	draft_overlay.add_child(draft_reroll_button)
	draft_skip_button = _button("CONTINUAR SEM COMPRAR")
	draft_skip_button.position = Vector2(515, 545)
	draft_skip_button.size = Vector2(250, 50)
	draft_skip_button.visible = false
	draft_skip_button.pressed.connect(func() -> void: auction_skip_requested.emit())
	draft_overlay.add_child(draft_skip_button)

func _build_outcome_overlay() -> void:
	outcome_overlay = Control.new()
	outcome_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outcome_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	outcome_overlay.visible = false
	root.add_child(outcome_overlay)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.025, 0.025, 0.02, 0.94)
	outcome_overlay.add_child(backdrop)
	var panel := PanelContainer.new()
	panel.position = Vector2(340, 150)
	panel.size = Vector2(600, 420)
	panel.add_theme_stylebox_override("panel", _style(Color("#25231e"), Color("#a88f62"), 3, 16))
	outcome_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	outcome_title = _title("VITORIA")
	outcome_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outcome_title.add_theme_font_size_override("font_size", 38)
	box.add_child(outcome_title)
	outcome_text = _body("")
	outcome_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outcome_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outcome_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(outcome_text)
	outcome_continue = _button("CONTINUAR NO INFINITO")
	outcome_continue.visible = false
	outcome_continue.pressed.connect(func() -> void: continue_requested.emit())
	box.add_child(outcome_continue)
	var restart := _button("NOVA TENTATIVA")
	restart.pressed.connect(func() -> void: restart_requested.emit())
	box.add_child(restart)
	var menu := _button("VOLTAR AO SALAO REAL", true)
	menu.pressed.connect(func() -> void: menu_requested.emit())
	box.add_child(menu)

func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", parchment)
	return label

func _body(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("#d8d1bd"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _small(text: String) -> Label:
	var label := _body(text)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("#b9b29f"))
	return label

func _button(text: String, subdued: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#f0e7d2"))
	button.add_theme_color_override("font_disabled_color", Color("#777265"))
	var normal_color := Color("#332f28") if not subdued else Color("#262521")
	button.add_theme_stylebox_override("normal", _style(normal_color, Color("#756348"), 1, 6))
	button.add_theme_stylebox_override("hover", _style(Color("#4a4132"), gold_color, 2, 6))
	button.add_theme_stylebox_override("pressed", _style(Color("#61463a"), Color("#e0b750"), 2, 6))
	button.add_theme_stylebox_override("disabled", _style(Color("#1f201d"), Color("#45463f"), 1, 6))
	return button

func _style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
