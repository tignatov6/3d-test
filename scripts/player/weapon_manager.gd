extends Node3D
class_name WeaponManager

# Ссылки (устанавливаются из PlayerController)
var camera: Camera3D
var weapon_socket: Marker3D
var player_body: CharacterBody3D
var player_head: Node3D

@export var damage: int = 20
@export var fire_range: float = 100.0

func setup(_player, _camera, _socket, _head):
	player_body = _player
	camera = _camera
	weapon_socket = _socket
	player_head = _head

# Вызывается локально через сигнал от PlayerInput
func pull_trigger():
	# 1. Локальный эффект (звук, анимация)
	_play_local_effects()
	
	request_shot.rpc_id(1)

# Серверная логика
@rpc("any_peer", "call_local", "reliable")
func request_shot():
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	
	var origin = player_head.global_position
	var direction = -player_head.global_transform.basis.z
	
	# Рейкаст
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(origin, origin + direction * fire_range)
	query.exclude = [player_body] # Не попадать в себя
	
	var result = space.intersect_ray(query)
	
	if result:
		var collider = result.collider
		# Пытаемся найти компонент здоровья у цели
		# Предполагаем путь: Player -> Components -> HealthManager
		var health = collider.get_node_or_null("Components/HealthManager")
		if health:
			health.take_damage(damage)
	
	var destination = origin + direction * fire_range  # По умолчанию - конец луча
	if result:
		destination = result.position  # Если есть попадание, используем точку попадания
	
	# Сообщаем всем клиентам нарисовать трассер с точкой назначения
	play_remote_effects.rpc(origin, direction, destination)

@rpc("any_peer", "call_local", "unreliable")
func play_remote_effects(origin, direction,destanation):
	
	if multiplayer.get_remote_sender_id() != 1:
		return
	
	# Тут код для спавна трассера/звука у других игроков
	print("Игрок " + str(get_multiplayer_authority()) +" выстрелил!")
	
	DebugDraw3D.draw_line(origin,destanation,Color(1,0,0), 1)

func _play_local_effects():
	# Анимация отдачи и т.д.
	print("Вы выстрелили!")
