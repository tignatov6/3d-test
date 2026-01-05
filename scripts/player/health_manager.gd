extends Node
class_name HealthManager

signal died
signal health_changed(current, max_hp)

# Синхронизируется через MultiplayerSynchronizer
@export var max_health: int = 100
var current_health: int = 100:
	set(value):
		current_health = value
		health_changed.emit(current_health, max_health)
		if current_health <= 0:
			died.emit()

func _ready():
	# Инициализация только на сервере
	if multiplayer.is_server(): 
		current_health = max_health

# Вызывается сервером
func take_damage(amount: int):
	if not multiplayer.is_server(): 
		return
	current_health -= amount
	print("Damage taken: ", amount, " HP Left: ", current_health)

func heal(amount: int):
	if not multiplayer.is_server(): 
		return
	current_health = min(current_health + amount, max_health)
