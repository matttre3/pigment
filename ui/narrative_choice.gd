class_name NarrativeChoicePanel
extends Panel

signal chosen(index: int)

@onready var title_label: Label = $Title
@onready var text_label: Label = $Body
@onready var buttons: Array[Button] = [$Option0, $Option1, $Option2]

func _ready() -> void:
	hide()
	for i: int in range(buttons.size()):
		buttons[i].pressed.connect(chosen.emit.bind(i))

func present(title: String, body: String, labels: PackedStringArray, disabled_indices: PackedInt32Array = []) -> void:
	title_label.text = title
	text_label.text = body
	for i: int in range(buttons.size()):
		var button: Button = buttons[i]
		button.visible = i < labels.size()
		button.disabled = disabled_indices.has(i)
		if button.visible:
			button.text = labels[i]
	show()
	for button: Button in buttons:
		if button.visible and not button.disabled:
			button.grab_focus()
			break
