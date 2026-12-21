extends Control

const CHOICES := [
	"오늘은 용기를 내도 좋아요.",
	"잠깐 쉬어 가도 괜찮아요.",
	"작은 선택이 좋은 변화를 만들 거예요.",
	"마음이 가는 쪽으로 한 걸음 가 보세요."
]

var result_label: Label

func _ready() -> void:
	if ResourceLoader.exists("res://web_korean.otf"):
		theme = Theme.new()
		theme.default_font = load("res://web_korean.otf") as Font

	var background := ColorRect.new()
	background.color = Color("#171426")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.name = "VBoxContainer"
	column.add_theme_constant_override("separation", 28)
	column.custom_minimum_size.x = 520
	center.add_child(column)

	var title := Label.new()
	title.text = "운명의 선택"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color("#f5d98b"))
	column.add_child(title)

	result_label = Label.new()
	result_label.name = "Result"
	result_label.text = "버튼을 눌러 오늘의 문장을 확인하세요."
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.add_theme_font_size_override("font_size", 26)
	result_label.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(result_label)

	var button := Button.new()
	button.text = "운명 뽑기"
	button.custom_minimum_size = Vector2(0, 76)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(_on_choose_pressed)
	column.add_child(button)

func _on_choose_pressed() -> void:
	result_label.text = CHOICES.pick_random()
