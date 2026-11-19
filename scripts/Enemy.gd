extends CharacterBody3D

@export var player_path : NodePath
@onready var nav_agent = $NavigationAgent3D
@onready var agent = $"."

var player = null
const speed = 5.0

# Enemy States
var following_player = false

func _ready() -> void:
	player = get_node(player_path)
	
func _physics_process(_delta: float) -> void:
	velocity = Vector3.ZERO
	var distance = agent.global_position.distance_to(player.global_position)
	if distance <= 35.0:
		following_player = true
		nav_agent.set_target_position(player.global_position)
		var next_nav_point = nav_agent.get_next_path_position()
		velocity = (next_nav_point - global_position).normalized() * speed
	else:
		following_player = false
	move_and_slide()
