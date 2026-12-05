extends Control

# --- Variables ---
var hope = 0
var greed = 0
var secret_clue = false

# --- Node references ---
@onready var background = $Background
@onready var character = $Character
@onready var hologram = $Hologram
@onready var speaker = $SpeakerBox
@onready var text_box = $TextPanel/TextBox
@onready var choices = $Choices
@onready var choice_a = $Choices/ChoiceA
@onready var choice_b = $Choices/ChoiceB
@onready var stats = $StatsLabel
@onready var next_button = $NextButton
@onready var fade = $Fade
@onready var title_screen = $TitleScreen
@onready var title_image = $TitleScreen/TitleImage
@onready var start_button = $TitleScreen/StartButton

# --- Story state ---
var lines = []
var line_index = 0
var after_lines = ""
var holo_tween

var portraits = {
	"Dealer": "res://assets/dealer.png",
	"Young Dealer": "res://assets/dealer.png",
	"Scientist": "res://assets/scientist.png",
}

func _ready():
	# Draw order: background first, then characters, then the text panel on top
	move_child(background, 0)
	move_child(character, 1)
	move_child(hologram, 2)
	if has_node("Music"):
		$Music.play()
	character.hide()
	hologram.hide()
	choices.hide()
	stats.hide()
	for lbl in [stats, speaker]:
		lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl.add_theme_constant_override("outline_size", 5)
	next_button.pressed.connect(_on_next)
	start_button.pressed.connect(_on_start)
	# Make the title picture fit the whole window
	title_screen.position = Vector2(0, 0)
	title_screen.size = Vector2(1280, 720)
	title_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_image.stretch_mode = TextureRect.STRETCH_SCALE
	title_image.position = Vector2(0, 0)
	title_image.size = Vector2(1280, 720)

func _on_start():
	title_screen.hide()
	if has_node("Music") and not $Music.playing:
		$Music.play()
	prologue()

# ---------- Helpers ----------

func place_character(node):
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.size = Vector2(620, 780)
	node.position = Vector2(330, 100)

func say(who, what):
	speaker.text = who
	text_box.text = what
	if "EXPLODES" in what and has_node("Explosion"):
		$Explosion.play()
	if who == "Grandpa":
		character.hide()
	elif portraits.has(who):
		var path = portraits[who]
		if ResourceLoader.exists(path):
			character.texture = load(path)
			place_character(character)
			character.show()

func set_bg(path, tint = Color(1, 1, 1)):
	character.hide()
	hide_hologram()
	var t = create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.4)
	await t.finished
	if ResourceLoader.exists(path):
		background.texture = load(path)
	background.modulate = tint
	var t2 = create_tween()
	t2.tween_property(fade, "modulate:a", 0.0, 0.4)

func show_hologram():
	if not ResourceLoader.exists("res://assets/grandpa.png"):
		return
	hologram.texture = load("res://assets/grandpa.png")
	hologram.pivot_offset = Vector2(hologram.size.x / 2, hologram.size.y)
	hologram.modulate = Color(0.5, 0.9, 1.0, 0.0)
	hologram.scale = Vector2(1, 0.0)
	hologram.show()
	var t = create_tween()
	t.set_parallel(true)
	t.tween_property(hologram, "scale:y", 1.0, 0.5)
	t.tween_property(hologram, "modulate:a", 0.8, 0.5)
	await t.finished
	for i in 8:
		if not hologram.visible:
			return
		hologram.modulate.a = randf_range(0.15, 0.9)
		await get_tree().create_timer(0.06).timeout
	if not hologram.visible:
		return
	holo_tween = create_tween().set_loops()
	holo_tween.tween_property(hologram, "modulate:a", 0.55, 0.8)
	holo_tween.tween_property(hologram, "modulate:a", 0.8, 0.8)

func hide_hologram():
	if holo_tween:
		holo_tween.kill()
	hologram.hide()

func run_lines(list, next_func):
	lines = list
	line_index = 0
	after_lines = next_func
	choices.hide()
	next_button.show()
	_show_line()

func _show_line():
	var l = lines[line_index]
	say(l[0], l[1])

func _on_next():
	line_index += 1
	if line_index < lines.size():
		_show_line()
	else:
		call(after_lines)

func show_choices(prompt, text_a, text_b, func_a, func_b):
	next_button.hide()
	say("", prompt)
	choice_a.text = text_a
	choice_b.text = text_b
	for c in choice_a.pressed.get_connections():
		choice_a.pressed.disconnect(c.callable)
	for c in choice_b.pressed.get_connections():
		choice_b.pressed.disconnect(c.callable)
	choice_a.pressed.connect(Callable(self, func_a))
	choice_b.pressed.connect(Callable(self, func_b))
	choices.show()

func update_stats():
	stats.text = "HOPE: %d   GREED: %d" % [hope, greed]
	stats.show()

# ---------- PROLOGUE ----------

func prologue():
	set_bg("res://assets/room.png")
	run_lines([
		["", "2035. RAM is so rare that only the rich can afford it."],
		["", "You boot up your computer... and it EXPLODES."],
		["", "Your last stick of RAM is gone."],
	], "go_alley")

func go_alley():
	set_bg("res://assets/alley.png")
	await get_tree().create_timer(0.9).timeout
	run_lines([
		["", "You rush to the only person who might still have some."],
		["Dealer", "Sorry, kid. I'm completely out of stock. Nobody has any."],
		["", "Your wrist device flickers. Something is appearing..."],
	], "grandpa_appears")

func grandpa_appears():
	show_hologram()
	run_lines([
		["Grandpa", "Listen to me. You must go back in time."],
		["Grandpa", "Change the past. Stop the RAM crisis before it starts."],
	], "go_time_machine")

func go_time_machine():
	if has_node("TimeTravel"):
		$TimeTravel.play()
	set_bg("res://assets/timemachine.png")
	await get_tree().create_timer(0.9).timeout
	run_lines([
		["", "The time machine hums to life."],
		["", "Everything blurs... and you are thrown into the past."],
	], "go_data_center")

# ---------- LOCATION 1: DATA CENTER ----------

func go_data_center():
	set_bg("res://assets/datacenter.png")
	await get_tree().create_timer(0.9).timeout
	run_lines([
		["", "You arrive at a huge data center in the past."],
		["", "A company is planning to take control of ALL RAM production."],
	], "choice_data_center")

func choice_data_center():
	show_choices("What do you do?",
		"Sabotage the company's plans",
		"Help them monopolize RAM",
		"dc_hope", "dc_greed")

func dc_hope():
	hope += 1
	update_stats()
	run_lines([["", "You cut the cables. The plan falls apart."]], "go_lab")

func dc_greed():
	greed += 1
	update_stats()
	run_lines([["", "You help them lock everything down. Money flows in."]], "go_lab")

# ---------- LOCATION 2: SCIENTIST'S LAB ----------

func go_lab():
	set_bg("res://assets/lab.png")
	await get_tree().create_timer(0.9).timeout
	run_lines([
		["Scientist", "I've found a cheaper way to make RAM!"],
		["Scientist", "But I don't know what to do with it..."],
	], "choice_lab")

func choice_lab():
	show_choices("What do you tell her?",
		"Share the invention publicly",
		"Sell it for personal profit",
		"lab_hope", "lab_greed")

func lab_hope():
	hope += 1
	update_stats()
	run_lines([["Scientist", "You're right. Everyone should have it!"]], "go_dealer")

func lab_greed():
	greed += 1
	update_stats()
	run_lines([["Scientist", "...Fine. I guess we can make some money."]], "go_dealer")

# ---------- LOCATION 3: RAM DEALER (uses the alley for now) ----------

func go_dealer():
	set_bg("res://assets/alley.png")
	await get_tree().create_timer(0.9).timeout
	run_lines([
		["Young Dealer", "Hey there. Looking for RAM? I've got plenty."],
		["", "This is the original RAM dealer, years before the crisis."],
	], "choice_dealer")

func choice_dealer():
	show_choices("What do you say?",
		"Warn him about the future",
		"Ask about his family",
		"dealer_hope", "dealer_family")

func dealer_hope():
	hope += 1
	update_stats()
	run_lines([["Young Dealer", "The future's that bad? I'll remember that."]], "ending")

func dealer_family():
	secret_clue = true
	run_lines([
		["Young Dealer", "My grandfather was a legendary gamer."],
		["Young Dealer", "He always said gaming would change the world."],
		["", "Wait... that's exactly what YOUR grandpa says."],
	], "ending")

# ---------- ENDINGS (secret has priority) ----------

func ending():
	if secret_clue:
		secret_ending()
	elif hope >= 2:
		good_ending()
	else:
		bad_ending()

func good_ending():
	set_bg("res://assets/futuristic_city.png", Color(1, 1, 0.85))
	run_lines([
		["", "You return to 2035."],
		["", "RAM is cheap again. Gaming is back. Everyone is playing."],
		["", "GOOD ENDING"],
	], "the_end")

func bad_ending():
	set_bg("res://assets/futuristic_city.png", Color(0.5, 0.35, 0.35))
	run_lines([
		["", "You return to 2035."],
		["", "RAM is even rarer than before. The world is worse."],
		["", "BAD ENDING"],
	], "the_end")

func secret_ending():
	set_bg("res://assets/futuristic_city.png", Color(1, 0.85, 0.5))
	run_lines([
		["", "You return to 2035."],
		["Grandpa", "You found it, didn't you? The dealer was my old friend's grandson."],
		["Grandpa", "Gaming connected us all. It always did."],
		["", "SECRET ENDING"],
	], "the_end")

func the_end():
	next_button.hide()
	choices.hide()
	say("", "Thanks for playing!  (Press F5 to play again)")
