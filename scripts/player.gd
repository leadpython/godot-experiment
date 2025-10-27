extends CharacterBody3D

@onready var animation_player: AnimationPlayer = $champ/AnimationPlayer
@onready var animation_tree: AnimationTree = $champ/AnimationTree
@onready var left_fist_hitbox: Area3D = $champ/Armature/Skeleton3D/left_hand/FistHitbox
@onready var right_fist_hitbox: Area3D = $champ/Armature/Skeleton3D/right_hand/FistHitbox
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var isRunning := true
var is_attacking := false
@export var speed: float = 2.0
@export var attack_speed: float = 2.0

var run_blend_val: float = 0
var jab_blend_val: float = 0
var left_hook_blend_val: float = 0
var power_cross_blend_val: float = 0
var straight_blend_val: float = 0
var blend_speed: float = 15

enum {IDLE,RUN,JAB,LEFT_HOOK,POWER_CROSS,STRAIGHT}
var currentAnimation := IDLE

func handle_animations(delta: float) -> void:
	match currentAnimation:
		IDLE:
			run_blend_val = lerpf(run_blend_val, 0, blend_speed * delta)
			jab_blend_val = lerpf(jab_blend_val, 0, blend_speed * delta)
			left_hook_blend_val = lerpf(left_hook_blend_val, 0, blend_speed * delta)
			power_cross_blend_val = lerpf(power_cross_blend_val, 0, blend_speed * delta)
			straight_blend_val = lerpf(straight_blend_val, 0, blend_speed * delta)
		RUN:
			run_blend_val = lerpf(run_blend_val, 1, blend_speed * delta)
			jab_blend_val = lerpf(jab_blend_val, 0, blend_speed * delta)
			left_hook_blend_val = lerpf(left_hook_blend_val, 0, blend_speed * delta)
			power_cross_blend_val = lerpf(power_cross_blend_val, 0, blend_speed * delta)
			straight_blend_val = lerpf(straight_blend_val, 0, blend_speed * delta)
		JAB:
			run_blend_val = lerpf(run_blend_val, 0, blend_speed * delta)
			jab_blend_val = lerpf(jab_blend_val, 1, blend_speed * delta)
			left_hook_blend_val = lerpf(left_hook_blend_val, 0, blend_speed * delta)
			power_cross_blend_val = lerpf(power_cross_blend_val, 0, blend_speed * delta)
			straight_blend_val = lerpf(straight_blend_val, 0, blend_speed * delta)
		LEFT_HOOK:
			run_blend_val = lerpf(run_blend_val, 0, blend_speed * delta)
			jab_blend_val = lerpf(jab_blend_val, 0, blend_speed * delta)
			left_hook_blend_val = lerpf(left_hook_blend_val, 1, blend_speed * delta)
			power_cross_blend_val = lerpf(power_cross_blend_val, 0, blend_speed * delta)
			straight_blend_val = lerpf(straight_blend_val, 0, blend_speed * delta)
		POWER_CROSS:
			run_blend_val = lerpf(run_blend_val, 0, blend_speed * delta)
			jab_blend_val = lerpf(jab_blend_val, 0, blend_speed * delta)
			left_hook_blend_val = lerpf(left_hook_blend_val, 0, blend_speed * delta)
			power_cross_blend_val = lerpf(power_cross_blend_val, 1, blend_speed * delta)
			straight_blend_val = lerpf(straight_blend_val, 0, blend_speed * delta)
		STRAIGHT:
			run_blend_val = lerpf(run_blend_val, 0, blend_speed * delta)
			jab_blend_val = lerpf(jab_blend_val, 0, blend_speed * delta)
			left_hook_blend_val = lerpf(left_hook_blend_val, 0, blend_speed * delta)
			power_cross_blend_val = lerpf(power_cross_blend_val, 0, blend_speed * delta)
			straight_blend_val = lerpf(straight_blend_val, 1, blend_speed * delta)
	update_tree()

func update_tree() -> void:
	animation_tree["parameters/run_blend/blend_amount"] = run_blend_val
	animation_tree["parameters/jab_blend/blend_amount"] = jab_blend_val
	animation_tree["parameters/left_hook_blend/blend_amount"] = left_hook_blend_val
	animation_tree["parameters/power_cross_blend/blend_amount"] = power_cross_blend_val
	animation_tree["parameters/straight_blend/blend_amount"] = straight_blend_val

func _ready() -> void:
	var run_anim := animation_player.get_animation("run")
	var idle_anim := animation_player.get_animation("fighting_idle")
	if run_anim: run_anim.loop = true
	if idle_anim: idle_anim.loop = true
	connect_fist_hitboxes()

func _input(event: InputEvent) -> void:
	check_left_click(event)
	check_number_keys(event)
	
func handle_movement(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward") # Use camera axes so W = screen up, A/D = screen left/right
	var cam_right := _cam_right()
	var cam_forward := _cam_forward()
	var direction := (cam_right * input_dir.x + cam_forward * input_dir.y).normalized()
	
	if direction != Vector3.ZERO and not is_attacking:
		var target_rot := atan2(-direction.x, -direction.z) + PI  # keep +PI if mesh faces backward
		$champ.rotation.y = lerp_angle($champ.rotation.y, target_rot, delta * 15.0)

	var current_speed := speed * 3.0 if isRunning else speed
	if is_attacking:
		current_speed *= 0.4

	if direction != Vector3.ZERO:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		if not is_attacking:
			currentAnimation = RUN
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed)
		velocity.z = move_toward(velocity.z, 0.0, current_speed)
		if not is_attacking:
			currentAnimation = IDLE

func _physics_process(delta: float) -> void:
	# handle gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	handle_animations(delta)
	handle_movement(delta)
	move_and_slide()

func face_mouse() -> void:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse_pos)
	var to: Vector3 = from + camera.project_ray_normal(mouse_pos) * 1000.0

	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var result: Dictionary = space_state.intersect_ray(query)
	if result.size() > 0:
		var hit_pos: Vector3 = result["position"]
		var dir: Vector3 = (hit_pos - global_transform.origin)
		dir.y = 0.0
		dir = dir.normalized()
		var target_rot: float = atan2(-dir.x, -dir.z) + PI
		$champ.rotation.y = target_rot
	
func connect_fist_hitboxes() -> void:
	left_fist_hitbox.monitoring = true
	right_fist_hitbox.monitoring = true
	left_fist_hitbox.body_entered.connect(_on_left_fist_hit)
	left_fist_hitbox.area_entered.connect(_on_left_fist_hit)
	right_fist_hitbox.body_entered.connect(_on_right_fist_hit)
	right_fist_hitbox.area_entered.connect(_on_right_fist_hit)

func _on_left_fist_hit(other: Node) -> void:
	print("Left fist hit: ", other.name)
	
func _on_right_fist_hit(other: Node) -> void:
	print("Right fist hit: ", other.name)

# --- Camera-relative movement helpers ---
func _cam_right() -> Vector3:
	var r: Vector3 = camera.global_transform.basis.x
	r.y = 0.0
	return r.normalized()

func _cam_forward() -> Vector3:
	# Camera looks along -Z
	var f: Vector3 = camera.global_transform.basis.z
	f.y = 0.0
	return f.normalized()

func check_left_click(event: InputEvent) -> void:
	# on left-lick
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		face_mouse() # face mouse first before attacking
		if not is_attacking: # only attack when another attack is not underway
			is_attacking = true
			currentAnimation = JAB
			print("jab")
			
func check_number_keys(event: InputEvent) -> void:
	# Key Number Presses (1, 2, 3, 4)
	if event is InputEventKey and event.pressed and not is_attacking:
		match event.keycode:
			KEY_1:
				is_attacking = true
				currentAnimation = LEFT_HOOK
			KEY_2:
				is_attacking = true
				currentAnimation = STRAIGHT
			KEY_3:
				is_attacking = true
				currentAnimation = POWER_CROSS
				
