extends Node

@onready var multiplayer_ui = $UI/Multiplayer

const PLAYER = preload("res://prefabs/player.tscn")

var peer = ENetMultiplayerPeer.new()

func _on_host_pressed() -> void:
	peer.create_server(25565)
	multiplayer.multiplayer_peer = peer
	
	multiplayer.peer_connected.connect(
		func(pid):
			print("Peer "+str(pid)+" has joined the game!")
			add_player(pid)
	)
	
	add_player(multiplayer.get_unique_id())
	multiplayer_ui.hide()
	
func _on_join_pressed() -> void:
	var connect_ip = str($UI/Multiplayer/VBoxContainer/connect_ip.text)
	if connect_ip == "":
		peer.create_client("localhost", 25565)
	else:
		peer.create_client(connect_ip, 25565)
	multiplayer.multiplayer_peer = peer
	multiplayer_ui.hide()
	
func add_player(pid):
	var player = PLAYER.instantiate()
	player.name = str(pid)
	add_child(player)
