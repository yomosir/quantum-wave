extends CharacterBody2D

enum State { WAVE, PARTICLE }

@export var particle_speed := 250.0
@export var wave_speed := 400.0
@export var jump_velocity := -400.0
@export var wave_drain := 15.0
@export var particle_regen := 10.0
@export var switch_cost := 20.0

var current_state := State.PARTICLE
var energy := 100.0
var can_jump := false
var wave_time := 0.0

@onready var sprite := $Sprite2D
@onready var collision := $CollisionShape2D
@onready var particles := $CPUParticles2D
@onready var switch_particles := $SwitchParticles
@onready var switch_sound := $SwitchSound
@onready var jump_sound := $JumpSound

# 拖尾点
var trail_points := []
var max_trail_points := 20

func _ready():
	particles.emitting = false
	switch_particles.emitting = false
	update_visual()

func _physics_process(delta):
	wave_time += delta
	
	# 能量管理
	if current_state == State.WAVE:
		energy = max(0, energy - wave_drain * delta)
		if energy <= 0:
			current_state = State.PARTICLE
			update_visual()
	else:
		energy = min(100, energy + particle_regen * delta)
	
	Global.player_energy = energy
	
	# 输入处理
	handle_input(delta)
	
	# 形态切换
	if Input.is_action_just_pressed("switch_form"):
		switch_form()
	
	# 移动
	move_and_slide()
	
	# 更新拖尾
	if current_state == State.WAVE:
		update_trail()
	else:
		trail_points.clear()
	
	queue_redraw()

func handle_input(delta):
	var move_speed = wave_speed if current_state == State.WAVE else particle_speed
	
	# 水平移动
	var direction = Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed * 3 * delta)
	
	# 垂直移动（根据形态）
	if current_state == State.PARTICLE:
		# 粒子形态：重力+跳跃
		if not is_on_floor():
			velocity.y += get_gravity().y * delta
			can_jump = false
		else:
			can_jump = true
		
		if Input.is_action_just_pressed("jump") and can_jump:
			velocity.y = jump_velocity
			if jump_sound:
				jump_sound.play()
	else:
		# 波形态：正弦波运动
		velocity.y = sin(wave_time * 4.0) * 200.0
		collision.disabled = false  # 确保某些碰撞开启

func switch_form():
	if current_state == State.PARTICLE and energy >= switch_cost:
		current_state = State.WAVE
		energy -= switch_cost
	elif current_state == State.WAVE:
		current_state = State.PARTICLE
	else:
		return
	
	update_visual()
	
	# 播放切换特效
	switch_particles.emitting = true
	if switch_sound:
		switch_sound.play()

func update_visual():
	if current_state == State.WAVE:
		sprite.modulate = Color(0, 1, 1, 0.5)  # 半透明青色
		particles.emitting = true
		particles.color = Color(0, 1, 1)
		set_collision_mask_value(3, false)  # 不碰撞可穿透墙
	else:
		sprite.modulate = Color(1, 0.53, 0, 1)  # 橙色
		particles.emitting = false
		set_collision_mask_value(3, true)  # 碰撞可穿透墙

func update_trail():
	trail_points.append(global_position)
	if trail_points.size() > max_trail_points:
		trail_points.pop_front()

func _draw():
	if current_state == State.WAVE and trail_points.size() > 1:
		for i in range(trail_points.size() - 1):
			var alpha = float(i) / float(trail_points.size())
			draw_line(
				to_local(trail_points[i]),
				to_local(trail_points[i + 1]),
				Color(0, 1, 1, alpha * 0.5),
				3.0
			)

func collect_orb(value: int):
	Global.score += value
	energy = min(100, energy + 30)

func die():
	get_tree().reload_current_scene()