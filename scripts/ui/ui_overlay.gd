class_name UiOverlay extends UiScreen
## A plate over the current screen; Back closes it.

signal closed

var plate_rect := Rect2(460, 60, 1000, 960)
var title_key := ""


func build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.18, 0.08, 0.06, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	stage.add_child(UiCanvas.new(_paint_plate, Rect2(Vector2.ZERO, STAGE)))
	build_content()


func build_content() -> void:
	pass


func _paint_plate(c: UiCanvas) -> void:
	UiStyle.plate(c, plate_rect, UiStyle.CREAM, UiStyle.JADE, 48)
	var head := Rect2(plate_rect.get_center().x - 330, plate_rect.position.y - 28, 660, 100)
	UiStyle.plate(c, head, UiStyle.JADE, UiStyle.CREAM, 50, false)
	UiStyle.text(c, head.get_center(), tr(title_key), 56, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 590)


func back() -> void:
	AudioManager.play(&"ui_back")
	get_parent().remove_child(self)
	queue_free()
	closed.emit()


func handle(act: StringName, device: int) -> void:
	if act == &"start":
		act = &"accept"
	super.handle(act, device)
