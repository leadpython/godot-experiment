extends SpringArm3D

@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	# Unlock mouse, no camera rotation
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# (Optional) If you want fixed angle by code instead of editor:
	rotation_degrees = Vector3(-30, 45, 0)  # isometric view
	spring_length = 5
