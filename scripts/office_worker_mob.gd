extends CharacterBody3D

@onready var body_hitbox: Area3D = $body_hitbox
@onready var animation_player: AnimationPlayer = $office_worker/AnimationPlayer
var isTakingPunch: bool = false
var isPassedOut: bool = false
var health: float = 100.0

func _ready() -> void:
	print("office worker is ready!")
	body_hitbox.monitoring = true
	body_hitbox.body_entered.connect(on_hit)
	body_hitbox.area_entered.connect(on_hit)
	animation_player.animation_finished.connect(back_to_idle)

func on_hit(node: Node3D) -> void:
	isTakingPunch = true
	animation_player.stop()
	print("got hit")
	health -= 10
	if health > 0:
		animation_player.play("taking_punch", -1, 2)
	else:
		isPassedOut = true
		animation_player.play("knocked_out", -1, 2)
		animation_player.seek(0.5, true)
		get_knocked_out()
		
func get_knocked_out() -> void:
	await get_tree().create_timer(5.0).timeout
	health = 100
	back_to_idle("")

func back_to_idle(anim_name: StringName) -> void:
	isTakingPunch = false

func _physics_process(delta: float) -> void:
	if not isTakingPunch:
		animation_player.play("idle")
