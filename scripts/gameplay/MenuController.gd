extends Control

## =============================================================================
## MENU CONTROLLER - Simplified: Auto-start Treino with Mono/Masqueico
## -----------------------------------------------------------------------------

signal start_game(is_map: bool)

var network


func _ready():
    network = get_node("/root/NetworkManager")
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

    # Auto-start Treino (training mode) after 1 second
    var timer = Timer.new()
    timer.one_shot = true
    timer.wait_time = 1.0
    timer.timeout.connect(_auto_start_treino)
    add_child(timer)
    timer.start()


func _auto_start_treino():
    # Start local training mode (is_map = false = arena)
    network.game_started.emit(false)


func _on_PlayBtn_pressed():
    _start_game(true)


func _on_TrainBtn_pressed():
    _start_game(false)


func _start_game(is_map: bool):
    if network.is_connected:
        network.rpc_start_game(1, "Player", is_map)
    else:
        network.game_started.emit(is_map)