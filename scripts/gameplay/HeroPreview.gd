extends Node3D

@export var kit_id: int = 1
@export var auto_rotate: bool = true

var hero_data
var model_instance: Node3D
var rotation_tween: Tween


func _ready():
    var dm = DataManager
    hero_data = dm.get_all_hero_data().get(kit_id)
    if hero_data:
        _load_model()


func setup(kit_id_: int):
    kit_id = kit_id_
    var dm = DataManager
    hero_data = dm.get_all_hero_data().get(kit_id)
    if hero_data:
        _load_model()


func _load_model():
    if model_instance:
        model_instance.queue_free()

    if ResourceLoader.exists(hero_data.modelo_path):
        var scene = ResourceLoader.load(hero_data.modelo_path)
        if scene:
            model_instance = scene.instantiate()
            add_child(model_instance)

            var anim = model_instance.get_node_or_null("AnimationPlayer")
            if anim and anim.has_animation("idle"):
                anim.play("idle")

            if auto_rotate:
                rotation_tween = create_tween()
                rotation_tween.set_loops()
                rotation_tween.tween_property(model_instance, "rotation:y", 2 * PI, 20.0).set_trans(Tween.TRANS_LINEAR)


func _exit_tree():
    if rotation_tween and rotation_tween.is_valid():
        rotation_tween.kill()