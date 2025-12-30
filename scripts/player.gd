extends RigidBody3D

@export var move_force: float = 50.0  # Сила движения (нужно меньше, чем было, так как мы не сбрасываем скорость)
@export var max_speed: float = 10.0   # Максимальная скорость в м/с
@export var sensitivity: float = 0.003
@export var Linear_damp: float = 0.3

var mouse_move_x: float = 0
var mouse_move_y: float = 0
var cam_rot_x: float = 0
var cam: Camera3D
# Создадим виртуальный узел для головы, чтобы камера была на нужной высоте
var head_offset: Vector3 = Vector3(0, 0.8, 0) 

func _ready() -> void:
	cam = get_viewport().get_camera_3d()
	
	# Важно: Убедитесь, что в PhysicsMaterial Friction = 0.0!
	if physics_material_override:
		physics_material_override.friction = 0.0
		
	linear_damp = Linear_damp
	
	can_sleep = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	if event is InputEventMouseMotion:
		mouse_move_x = event.relative.x
		mouse_move_y = event.relative.y

func _physics_process(delta: float) -> void:
	# Обработка ввода для движения
	var direction = Vector3.ZERO
	
	# Используем basis.x и basis.z, но нам нужно игнорировать наклон капсулы,
	# если вдруг она наклонилась (хотя у нас стоит Lock Rotation).
	# Лучше брать глобальные вектора относительно поворота Y.
	var forward = -global_transform.basis.z
	var right = global_transform.basis.x
	
	if Input.is_action_pressed("move_forward"):
		direction += forward
	if Input.is_action_pressed("move_backward"):
		direction -= forward
	if Input.is_action_pressed("move_right"):
		direction += right
	if Input.is_action_pressed("move_left"):
		direction -= right
	
	direction = direction.normalized()
	
	# Применяем силу только если есть ввод. 
	# Остановку берет на себя Linear Damp в настройках RigidBody.
	if direction != Vector3.ZERO:
		apply_central_force(direction * move_force)

	if Input.is_action_pressed("ui_cancel"):
		get_tree().quit()

# Используем _integrate_forces для безопасного ограничения скорости
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# Получаем текущую скорость
	var velocity = state.linear_velocity
	var vertical_velocity = velocity.y # Сохраняем падение/прыжок
	velocity.y = 0 # Убираем Y для расчета горизонтальной скорости
	
	# Если превысили скорость, обрезаем её, но НЕ трогаем физику столкновений жестко
	if velocity.length() > max_speed:
		velocity = velocity.normalized() * max_speed
		# Возвращаем вертикальную скорость
		velocity.y = vertical_velocity
		state.linear_velocity = velocity

func _process(delta: float) -> void:
	if cam:
		# Поворот тела персонажа (только по Y)
		if mouse_move_x != 0:
			rotate_y(-mouse_move_x * sensitivity)
			mouse_move_x = 0
		
		# Поворот камеры (вверх-вниз)
		cam_rot_x -= mouse_move_y * sensitivity
		cam_rot_x = clamp(cam_rot_x, deg_to_rad(-90), deg_to_rad(90))
		mouse_move_y = 0
		
		# Синхронизация позиции камеры
		# Ставим камеру в позицию игрока + оффсет (чтобы была на уровне глаз)
		var target_pos = global_position + (global_transform.basis * head_offset)
		cam.global_position = target_pos
		
		# Применяем вращение к камере. 
		# Мы берем глобальный поворот тела и добавляем локальный наклон камеры
		cam.global_transform.basis = global_transform.basis
		cam.rotate_object_local(Vector3(1, 0, 0), cam_rot_x)
