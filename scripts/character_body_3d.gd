extends CharacterBody3D

@onready var head = $Node3D
@onready var camera = $Node3D/Camera3D
@onready var slide_check = $RayCast3D

var SPEED = 10.0
var BASE_SPEED = 10.0
const SPRINT_MULT = 1.4

const JUMP_VELOCITY = 4.5
const wall_jump_velocity = 4.5
const max_momentum = 10.0
var wall_jump_tracker = 0.0

var slide_direction = Vector3.ZERO
var slide_speed = 7
var slide_momentum = 0;

var sensitivity := 0.003
var pitch := 0.0

#States
var wall_jumping = false
var is_sliding = false
var is_running = false

#Head
const head_orignal_pos = 0

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * sensitivity)
		pitch = clamp(pitch - event.relative.y * sensitivity, deg_to_rad(-89), deg_to_rad(89))
		head.rotation.x = pitch

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	
	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	# Sprinting
	if  Input.is_action_pressed("run") and not is_sliding:
		is_running = true
		cameratransition(90)
		SPEED = (BASE_SPEED + slide_momentum) * SPRINT_MULT
	elif not is_sliding:
		SPEED = BASE_SPEED + slide_momentum
		is_running = false
	
	# Wall jumping
	if is_on_wall_only():
		if Input.is_action_just_pressed("ui_accept"):
			if wall_jump_tracker <= 2:
				velocity = get_wall_normal() * wall_jump_velocity * 2
				velocity.y = JUMP_VELOCITY * 2
				wall_jump_tracker += 1
				cameratransition(90)
				wall_jumping = true
	
	# floor tracker
	if is_on_floor_only():
		wall_jump_tracker = 0
		wall_jumping = false
	
	# Reset Fov When Idle
	if not is_sliding and not wall_jumping and not is_running:
		cameratransition(75)
	
	# Sliding
	if not is_sliding:
		slide_momentum = move_toward(slide_momentum, 0.0, delta * 6.0)
		
	if Input.is_action_just_pressed("slide") and is_on_floor() and not is_sliding:
		if direction.length() > 0:
			is_sliding = true
			slide_direction = direction
			slide_speed = clamp((SPEED * 1.3) + slide_momentum, BASE_SPEED * 1.5, BASE_SPEED * 2.5)
			cameratransition(90)
		
	if is_sliding:
		var floor_angle = get_floor_angle()
		var slope_dir := Vector3(get_floor_normal().x, 0.0, get_floor_normal().z)
		if floor_angle > 0.05 and is_on_floor() and slope_dir.dot(slide_direction) > 0.05:
			slide_speed += floor_angle * delta * 6.0
		else:
			slide_speed = move_toward(slide_speed, BASE_SPEED, delta * 5.0)
			
		slide_speed = clamp(slide_speed, BASE_SPEED, BASE_SPEED * 2.0)
		slide_momentum = clamp(slide_speed - BASE_SPEED, 0.0, max_momentum)
		
		velocity.x = slide_direction.x * slide_speed
		velocity.z = slide_direction.z * slide_speed
		
		if is_on_floor():
			velocity.y = -0.5 # Glued to floor to prevent bump bouncing
			
		head.position.y = move_toward(head.position.y, -1.0, delta * 15.0)
		
		# Exit Conditions
		if Input.is_action_just_pressed("ui_accept"):# Slide jump
			velocity.y = JUMP_VELOCITY + (slide_momentum * 0.25)
			is_sliding = false 
			head.position.y = head_orignal_pos
		elif slide_speed <= BASE_SPEED + 0.05 or Input.is_action_just_released("slide"):
			is_sliding = false 
			head.position.y = head_orignal_pos
	print(slide_momentum)
	move_and_slide()

# Camera Tweening
func cameratransition(target_fov: float):
	var tween = create_tween()
	tween.tween_property(camera, "fov", target_fov, 0.1)

func update_state():
	if is_on_wall_only():
		if Input.is_action_just_pressed("ui_accept"):
			velocity = get_wall_normal() * wall_jump_velocity
			velocity.y = JUMP_VELOCITY
