extends Control

const Rules = preload("res://scripts/rules.gd")
const SAVE_PATH = "user://street_save.json"
var money := 100
var reputation := 50
var xp := 0
var tricks := 3
var phase := "idle"
var opponent_cheats := false
var used_trick := false
var false_accusations := 0
var selection := 0
var cursor := 0.0
var clock := 0.0
var target := 0.5
var last_result := ""
var stats: Label
var story: Label
var hint: Label
var result: Label
var meter: ProgressBar
var actions: HBoxContainer
var trick_button: Button
var accuse_button: Button
var toss_button: Button
var start_button: Button
var pick_heads: Button
var pick_tails: Button

func _ready() -> void:
	load_game()
	build_ui()
	refresh()

func label_for(text_value: String, font_size: int, color := Color("e9edf8")) -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

func button_for(text_value: String, callback: Callable, parent: Container) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 16)
	scroll.add_child(column)
	column.add_child(label_for("УЛИЦА  /  ГЛАВА 01", 16, Color("e9b85a")))
	column.add_child(label_for("Орёл, решка\nи репутация", 38))
	stats = label_for("", 20, Color("73dbc5"))
	column.add_child(stats)
	column.add_child(label_for("Под фонарём тебя ждёт уличный игрок. Ставка — 10 монет.\nВыбери сторону, следи за его руками и реши, стоит ли рисковать доверием.", 18))
	story = label_for("Новая встреча. Чистая победа приносит +3 репутации, поражение — +1.", 23)
	story.custom_minimum_size.y = 70
	column.add_child(story)
	hint = label_for("", 19, Color("e9b85a"))
	hint.custom_minimum_size.y = 55
	column.add_child(hint)
	meter = ProgressBar.new()
	meter.max_value = 1.0
	meter.show_percentage = false
	meter.custom_minimum_size.y = 26
	column.add_child(meter)
	var picks := HBoxContainer.new()
	column.add_child(picks)
	pick_heads = button_for("● Орёл", func(): choose(0), picks)
	pick_tails = button_for("◐ Решка", func(): choose(1), picks)
	actions = HBoxContainer.new()
	column.add_child(actions)
	start_button = button_for("Поставить 10 →", start_round, actions)
	toss_button = button_for("Бросай монетку", resolve_toss, actions)
	var secondary := HBoxContainer.new()
	column.add_child(secondary)
	trick_button = button_for("Подменить монетку", begin_trick, secondary)
	accuse_button = button_for("Обвинить в мухлеже", accuse, secondary)
	button_for("Купить подмену · 20", buy_trick, column)
	result = label_for("", 20, Color("73dbc5"))
	column.add_child(result)
	column.add_child(label_for("ПОДМЕНА: останови бегунок около 50%. Чем выше репутация, тем шире окно.\nОБВИНЕНИЯ: первая ошибка −4; вторая ещё −10 и поражение.\nРазоблачение: победа и +3. Замеченная подмена: поражение и −10.\nПрототип • виртуальные монеты • прогресс сохраняется на устройстве", 15, Color("9aa7c1")))

func choose(value: int) -> void:
	if phase == "trick" or used_trick and phase == "watch":
		return
	selection = value
	refresh()

func buy_trick() -> void:
	if phase == "idle" and money >= 30:
		money -= 20
		tricks += 1
		result.text = "Подменная монетка куплена за 20."
		save_game()
		refresh()

func start_round() -> void:
	if phase != "idle" or money < 10:
		return
	money -= 10
	used_trick = false
	false_accusations = 0
	opponent_cheats = randf() < Rules.opponent_cheat_chance(reputation)
	clock = 0.0
	phase = "watch"
	story.text = "Он достаёт монетку и готовится к броску… Следи за движениями."
	result.text = "Ставка принята. Выбранную сторону можно изменить до броска."
	save_game()
	refresh()

func _process(delta: float) -> void:
	clock += delta
	if phase == "watch":
		var beat := fmod(clock, 5.0)
		if beat < 1.3:
			hint.text = "Он показывает обе стороны монетки."
		elif beat < 3.1:
			hint.text = "Его ладонь ныряет в рукав. Блеснула вторая монетка!" if opponent_cheats else "Он поправляет рукав свободной рукой. Монетка остаётся на виду."
		else:
			hint.text = "Он ждёт твоего решения. Можно бросать, обвинить или попробовать подмену."
	elif phase == "trick":
		cursor = (sin(clock * 4.0) + 1.0) / 2.0
		meter.value = cursor

func begin_trick() -> void:
	if phase == "trick":
		finish_trick()
		return
	if phase != "watch" or used_trick or tricks <= 0:
		return
	used_trick = true
	tricks -= 1
	save_game()
	phase = "trick"
	clock = 0.0
	hint.text = "Нажми «Спрятать руку», когда бегунок окажется около 50%."
	story.text = "Подмена! У тебя один шанс выполнить движение незаметно."
	refresh()

func finish_trick() -> void:
	var error := absf(cursor - target)
	if error <= Rules.tolerance(reputation):
		phase = "watch"
		story.text = "Подмена удалась. Твоя монетка даст выбранную сторону."
		result.text = "Предмет потрачен. Репутацию за этот раунд не получишь."
		refresh()
	else:
		reputation = maxi(0, reputation - 10)
		end_round(false, "Он поймал тебя за руку! Подмена замечена. Репутация −10.")

func accuse() -> void:
	if phase != "watch":
		return
	if opponent_cheats:
		reputation = mini(100, reputation + 3)
		end_round(true, "Ты показал подменную монетку. Противник признал обман! Репутация +3.")
	else:
		false_accusations += 1
		if false_accusations == 1:
			reputation = maxi(0, reputation - 4)
			result.text = "Доказательств нет. Репутация −4. Второе ложное обвинение завершит раунд поражением."
			refresh()
			save_game()
		else:
			reputation = maxi(0, reputation - 10)
			end_round(false, "Второе ложное обвинение. Он отказывается продолжать. Репутация −10.")

func resolve_toss() -> void:
	if phase != "watch":
		return
	var side := randi_range(0, 1)
	if used_trick:
		side = selection
	elif opponent_cheats:
		side = 1 - selection
	var won := side == selection
	var gain: int = Rules.honest_reward(won, used_trick, false_accusations > 0)
	reputation = mini(100, reputation + gain)
	end_round(won, "Выпал %s. Репутация +%d." % ["орёл" if side == 0 else "решка", gain])

func end_round(won: bool, message: String) -> void:
	if won:
		money += 20
	xp += 10 if won else 4
	phase = "idle"
	story.text = "Победа! +20 монет (включая ставку)." if won else "Поражение. Ставка потеряна."
	result.text = message
	hint.text = "У соперника была подменная монетка." if opponent_cheats else "В этом раунде соперник играл честно."
	if money < 10:
		money = 30
		result.text += " Прохожий дал 30 монет на новую попытку."
	save_game()
	refresh()

func refresh() -> void:
	stats.text = "Монеты: %d   /   Репутация: %d/100   /   Уровень: %d   /   Подмены: %d" % [money, reputation, 1 + xp / 50, tricks]
	pick_heads.text = "✓ Орёл" if selection == 0 else "Орёл"
	pick_tails.text = "✓ Решка" if selection == 1 else "Решка"
	pick_heads.disabled = phase == "trick" or used_trick and phase == "watch"
	pick_tails.disabled = pick_heads.disabled
	start_button.visible = phase == "idle"
	toss_button.visible = phase != "idle"
	toss_button.disabled = phase != "watch"
	accuse_button.disabled = phase != "watch"
	trick_button.text = "Спрятать руку!" if phase == "trick" else "Подменить монетку (%d)" % tricks
	trick_button.disabled = phase == "idle" or (phase == "watch" and (used_trick or tricks <= 0))
	meter.visible = phase == "trick"

func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"money": money, "reputation": reputation, "xp": xp, "tricks": tricks}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is Dictionary:
		money = maxi(0, int(data.get("money", 100)))
		if money < 10:
			money = 30
		reputation = clampi(int(data.get("reputation", 50)), 0, 100)
		xp = maxi(0, int(data.get("xp", 0)))
		tricks = maxi(0, int(data.get("tricks", 3)))
