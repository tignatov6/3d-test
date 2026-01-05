extends Node
class_name PlayerInput

# Сигналы для действий
signal jump_pressed
signal sprint_toggled(is_sprinting: bool)
signal crouch_toggled(is_crouching: bool)
signal fire_pressed
signal reload_pressed
signal pause_pressed

# Данные для чтения родителем
var move_vector: Vector2 = Vector2.ZERO
var look_vector: Vector2 = Vector2.ZERO # Дельта мыши
var mouse_sensitivity: float = 0.002

var was_crouching_input: bool = false

func _ready():
	# Включаем обработку только для локального игрока
	set_process(is_multiplayer_authority())
	set_process_unhandled_input(is_multiplayer_authority())
	
	if is_multiplayer_authority():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta):
	move_vector = Input.get_vector("move_backward","move_forward","move_left", "move_right")
	
	if Input.is_action_just_pressed("jump"):
		jump_pressed.emit()
	
	if Input.is_action_just_pressed("fire"):
		fire_pressed.emit()

	# Обработка удержания/переключения спринта и приседа
	# (Упрощенная логика, можно расширить настройки как в оригинале)
	if Input.is_action_pressed("sprint"):
		sprint_toggled.emit(true)
	else:
		sprint_toggled.emit(false)
		
	var is_crouching_now = Input.is_action_pressed("crouch")
	
	if is_crouching_now != was_crouching_input:
		was_crouching_input = is_crouching_now
		crouch_toggled.emit(is_crouching_now)
		
	if Input.is_action_just_pressed("ui_cancel"):
		pause_pressed.emit()
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_vector = event.relative * mouse_sensitivity
