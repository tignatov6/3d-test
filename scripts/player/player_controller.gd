extends CharacterBody3D

#region Export & Variables
@export_category("Character")
@export var base_speed : float = 5.0
@export var sprint_speed : float = 8.0
@export var crouch_speed : float = 2.5
@export var acceleration : float = 10.0
@export var jump_velocity : float = 4.5
@export var gravity_enabled : bool = true

# Ссылки на узлы сцены
@export_group("Nodes")
@export var HEAD : Node3D
@export var CAMERA : Camera3D
@export var WEAPON_SOCKET : Marker3D # Создай Marker3D внутри Camera3D
@export var HEADBOB_ANIMATION : AnimationPlayer
@export var JUMP_ANIMATION : AnimationPlayer
@export var CROUCH_ANIMATION : AnimationPlayer
@export var COLLISION_MESH : CollisionShape3D
@export var CEILING_CHECK : ShapeCast3D

# Ссылки на компоненты (Автоматический поиск)
@onready var input_comp: PlayerInput = $Components/PlayerInput
@onready var health_comp: HealthManager = $Components/HealthManager
@onready var weapon_comp: WeaponManager = $Components/WeaponManager
@onready var class_comp: ClassManager = $Components/ClassManager

# Состояние
var speed : float = base_speed
var state : String = "normal"
var gravity : float = ProjectSettings.get_setting("physics/3d/default_gravity")
var was_on_floor : bool = true

#endregion

func _enter_tree():
	set_multiplayer_authority(str(name).to_int())
	$StatusSynchronizer.set_multiplayer_authority(1)

func _ready():
	weapon_comp.setup(self, CAMERA, WEAPON_SOCKET,HEAD)
	
	if COLLISION_MESH and COLLISION_MESH.shape:
		COLLISION_MESH.shape = COLLISION_MESH.shape.duplicate()
	
	if not is_multiplayer_authority():
		if is_instance_valid(CAMERA):
			CAMERA.queue_free() # Удаляем камеру у чужих игроков
		return
	
	# Инициализация компонентов
	_connect_signals()

func _connect_signals():
	# Связываем Input с действиями
	input_comp.jump_pressed.connect(_on_jump)
	input_comp.sprint_toggled.connect(_on_sprint_toggle)
	input_comp.crouch_toggled.connect(_on_crouch_toggle)
	input_comp.fire_pressed.connect(weapon_comp.pull_trigger)
	
	# Связываем смерть
	health_comp.died.connect(_on_death)

func _physics_process(delta):
	if not is_multiplayer_authority(): return
	
	_handle_gravity(delta)
	_handle_movement(delta)
	_handle_rotation()
	_handle_headbob()
	_handle_jump_animation()
	
	was_on_floor = is_on_floor()

#region Movement Logic

func _handle_gravity(delta):
	if not is_on_floor() and gravity_enabled:
		velocity.y -= gravity * delta

func _handle_movement(delta):
	# Получаем вектор от компонента ввода
	var input_dir = input_comp.move_vector
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# Поворачиваем направление относительно головы (так как мы вращаем тело, а не голову по Y)
	direction = direction.rotated(Vector3.UP, HEAD.rotation.y) 
	# Исправление: В твоем оригинале вращалась HEAD, а тело стояло. 
	# Обычно в FPS вращают тело (self.rotation.y), а голову только вверх-вниз.
	# Но если ты хочешь сохранить старую логику:
	direction = input_dir.rotated(-HEAD.rotation.y)
	direction = Vector3(direction.x, 0, direction.y)
	
	if direction:
		velocity.x = lerp(velocity.x, direction.x * speed, acceleration * delta)
		velocity.z = lerp(velocity.z, direction.z * speed, acceleration * delta)
	else:
		velocity.x = lerp(velocity.x, 0.0, acceleration * delta)
		velocity.z = lerp(velocity.z, 0.0, acceleration * delta)
	
	move_and_slide()

func _handle_rotation():
	# Получаем дельту мыши от компонента ввода
	var look = input_comp.look_vector
	input_comp.look_vector = Vector2.ZERO # Сбрасываем после чтения
	
	HEAD.rotation.y -= look.x
	HEAD.rotation.x -= look.y
	HEAD.rotation.x = clamp(HEAD.rotation.x, deg_to_rad(-90), deg_to_rad(90))

#endregion

#region Actions & States

func _on_jump():
	if is_on_floor() and not CEILING_CHECK.is_colliding():
		velocity.y = jump_velocity
		JUMP_ANIMATION.play("jump", 0.25)

func _on_sprint_toggle(is_sprinting):
	if state == "crouching": return
	
	if is_sprinting:
		state = "sprinting"
		speed = sprint_speed
	else:
		state = "normal"
		speed = base_speed

func _on_crouch_toggle(is_crouching):
	if is_crouching:
		state = "crouching"
		speed = crouch_speed
		# RPC для анимации, чтобы другие видели
		play_crouch_anim.rpc(true)
	else:
		if not CEILING_CHECK.is_colliding():
			state = "normal"
			speed = base_speed
			play_crouch_anim.rpc(false)

func _on_death():
	print("Player Died!")
	# Логика респавна или экрана смерти
	set_physics_process(false)

#endregion

#region Visuals & RPC

func _handle_headbob():
	if velocity.length() > 1.0 and is_on_floor():
		var anim_name = "sprint" if state == "sprinting" else "walk"
		HEADBOB_ANIMATION.play(anim_name)
		HEADBOB_ANIMATION.speed_scale = (velocity.length() / base_speed)
	else:
		HEADBOB_ANIMATION.play("RESET", 0.5)

func _handle_jump_animation():
	if not was_on_floor and is_on_floor():
		JUMP_ANIMATION.play("land_center")

@rpc("call_local", "reliable")
func play_crouch_anim(crouching: bool):
	if crouching:
		CROUCH_ANIMATION.play("crouch")
	else:
		CROUCH_ANIMATION.play_backwards("crouch")

#endregion
