extends Node3D

# Early 3D blockout. Dimensions and buildings are approximations, not a survey.
var player: CharacterBody3D
var camera: Camera3D
var avatar: Node3D
var yaw := 0.0
var pitch := -0.08
var fpp := false
var running := false
var joy := Vector2.ZERO
var joy_touch := -1
var look_touch := -1
var base: Control
var knob: ColorRect
var punch_left := 0.0
var gait_time := 0.0
var anim: AnimationPlayer
var airborne_before := false
var land_left := 0.0
var jump_start_left := 0.0
var punch_clip := "Punch_Jab"
var last_mouse := Vector2.ZERO
var mouse_look := false
var mouse_joy := false

func center(z: float) -> float:
 return 1.15 * sin((z - 12.0) / 32.0) + 0.32 * sin(z / 10.0)

func material(color: Color) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = color
 m.roughness = 1.0
 return m

func block(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid := false) -> MeshInstance3D:
 var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
 parent.add_child(body)
 body.position = pos
 var mesh := MeshInstance3D.new()
 var shape := BoxMesh.new()
 shape.size = size
 mesh.mesh = shape
 mesh.material_override = material(color)
 body.add_child(mesh)
 if solid:
  var collision := CollisionShape3D.new()
  var box := BoxShape3D.new()
  box.size = size
  collision.shape = box
  body.add_child(collision)
 return mesh

func _ready() -> void:
 var environment := WorldEnvironment.new()
 var e := Environment.new()
 e.background_mode = Environment.BG_COLOR
 e.background_color = Color("a9c7cd")
 e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color = Color("e5e4d4")
 e.ambient_light_energy = 0.5
 environment.environment = e
 add_child(environment)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48, -32, 0)
 sun.light_energy = 0.65
 sun.shadow_enabled = true
 add_child(sun)
 block(self, Vector3(0,-0.28,70), Vector3(80,.5,200), Color("989b89"), true)
 for i in range(50):
  var z := float(i) * 3.0
  block(self, Vector3(center(z+1.5),0,z+1.5),Vector3(5.8,.08,3.1), Color("b2b1a7"))
  for side in [-1,1]:
   block(self, Vector3(center(z+1.5)+side*3.18,.03,z+1.5),Vector3(.55,.1,3.1),Color("c5beb1"))
 var left := [[2,5,4.4,3.4],[7.4,4.2,3.8,5.4],[12,5.4,4.4,3.0],[18,4.8,3.6,4.0],[23.3,5.6,4.5,5.6],[29.4,4.2,3.5,3.4],[34,4.4,3.3,3.3],[45,5.4,4,5.0],[51,5,4.6,3.2],[56.5,6,4.5,3.4],[63,4.5,3.6,5.4],[68.2,4.9,4.1,3.3],[74,5.2,3.9,3.8],[80,5.2,4.2,5.3],[86,4.5,3.7,3.1],[97,5,4.2,4.9],[103,5.3,3.9,3.4],[109,4.8,4,3.1],[115,5.5,4.2,5.2],[121,4.6,3.8,3.5],[126,5.2,4.1,3.8],[132,5.3,4.1,5],[138,5.4,3.8,3.2],[144,5,4.2,3.5]]
 var right := [[1,4.7,3.4,3.4],[6.3,5.4,4.3,3.3],[12.3,5,4.4,5.3],[18,4.6,3.2,3.4],[23.2,5.2,4.2,3.1],[29,5.5,4,4.8],[35,5.6,3.4,3.2],[46,5.1,4,3.5],[52,5.3,4.3,5.2],[58,4.8,3.5,3.4],[63,5.3,4,3.4],[69,4.6,3.5,4.9],[74,5.5,4.4,3.3],[80,5,4,3.0],[86,4.3,3.5,4.4],[97,5.3,4,3.4],[103,5,3.8,3.1],[109,5.4,4.5,5],[115,4.8,4,3.5],[120,5.5,4,3.3],[126,5,4.3,5.2],[132,5.5,4.2,3.3],[138,5.1,4,3.6],[144,5,3.5,4.2]]
 for side in [-1,1]:
  var rows: Array = left if side == -1 else right
  for row in rows:
   var z: float = row[0] + row[1]*0.5
   var depth: float = row[1]
   var width: float = row[2]
   var height: float = row[3]
   var x: float = center(z) + side * (3.55+width*.5)
   var wall_colors := [Color("c0b7aa"),Color("d1c4ad"),Color("aaa79d"),Color("c4b6a4"),Color("afa99b"),Color("a6b39b"),Color("c0a49b"),Color("c5bd97")]
   var index: int = int(z * 1.7 + side * 17) % wall_colors.size()
   block(self,Vector3(x,height*.5,z),Vector3(width,height,depth),wall_colors[absi(index)],true)
   # Low-cost pitched roof halves instead of a flat placeholder slab.
   var slope := .28
   var roof_width: float = width * .54
   var roof_color := Color("8d675a") if int(z) % 4 != 0 else Color("868a83")
   var roof_a := block(self,Vector3(x-width*.25,height+.28,z),Vector3(roof_width,.13,depth+.3),roof_color)
   roof_a.get_parent_node_3d().rotation.z = slope
   var roof_b := block(self,Vector3(x+width*.25,height+.28,z),Vector3(roof_width,.13,depth+.3),roof_color)
   roof_b.get_parent_node_3d().rotation.z = -slope
   var fx: float = x-side*(width*.5+.03)
   block(self,Vector3(fx,1.05,z-depth*.2),Vector3(.08,2.1,.8),Color("70675c"))
   block(self,Vector3(fx,1.55,z+depth*.22),Vector3(.08,.9,1.1),Color("718787"))
   if int(z) % 3 == 0:
    block(self,Vector3(fx-side*.38,2.32,z),Vector3(.8,.09,depth*.72),Color("999b91"))
   if height > 4.5:
    block(self,Vector3(fx,3.5,z),Vector3(.08,.8,1.1),Color("718787"))
   # Different frontage styles: shutters, colored lower walls, and simple gates.
   if int(z) % 4 == 0:
    block(self,Vector3(fx-side*.04,.75,z+depth*.20),Vector3(.09,1.5,1.45),Color("9b8873"))
    for slat in range(5):
     block(self,Vector3(fx-side*.10,.20+slat*.28,z+depth*.20),Vector3(.03,.025,1.43),Color("746b62"))
   if int(z) % 7 == 0:
    block(self,Vector3(fx-side*.04,.4,z),Vector3(.10,.8,depth*.85),Color("8d9180"))
   if int(z) % 5 == 0:
    # Simple overhanging shopfront and a neutral colored sign: no real logos.
    block(self,Vector3(fx-side*.5,2.18,z),Vector3(1.05,.08,depth*.72),Color("858f8a"))
    block(self,Vector3(fx-side*.98,1.96,z),Vector3(.04,.25,depth*.62),Color("a57755"))
   if int(z) % 6 == 0:
    # Waist-height boundary wall and evenly spaced fence uprights.
    var fence_x: float = fx-side*.46
    block(self,Vector3(fence_x,.28,z),Vector3(.13,.55,depth*.9),Color("a7a396"))
    for n in range(4):
     var fence_z: float = z-depth*.37+n*depth*.24
     block(self,Vector3(fence_x,.74,fence_z),Vector3(.055,.75,.055),Color("617871"))
 # Concrete drainage strips, deliberately simplified rather than survey data.
 for i in range(30):
  var dz := float(i)*5.0
  for side in [-1,1]:
   block(self,Vector3(center(dz+2.5)+side*3.36,.045,dz+2.5),Vector3(.12,.035,4.9),Color("7e7d73"))
 # Side lanes visible at gaps, not traversable beyond the immediate street.
 for crossing in [40.0,93.0]:
  var cx := center(crossing)
  block(self,Vector3(cx,.015,crossing),Vector3(16,.08,3.6),Color("aaa99d"))
 # Simple roadside carts, inspired by neighborhood food stalls; no real logos.
 for item in [[-1,17.5],[1,61.0],[-1,111.0]]:
  var side: int = item[0]
  var z: float = item[1]
  var x: float = center(z)+side*3.05
  block(self,Vector3(x,.55,z),Vector3(.8,.9,1.25),Color("66877a"),true)
  block(self,Vector3(x,1.65,z),Vector3(.9,.1,1.35),Color("b6b8a8"))
  block(self,Vector3(x,1.22,z-.55),Vector3(.08,.75,.08),Color("676d68"))
  block(self,Vector3(x,1.22,z+.55),Vector3(.08,.75,.08),Color("676d68"))
  block(self,Vector3(x,.14,z-.42),Vector3(.95,.25,.22),Color("373d3b"))
  block(self,Vector3(x,.14,z+.42),Vector3(.95,.25,.22),Color("373d3b"))
 # Utility poles and simplified overhead cable segments.
 for z in range(12,150,20):
  var x := center(float(z))-3.65
  block(self,Vector3(x,3.2,float(z)),Vector3(.16,6.4,.16),Color("5d625f"))
  if z < 132:
   var next_z := float(z+20)
   var next_x := center(next_z)-3.65
   var dx := next_x-x
   var cable := block(self,Vector3((x+next_x)*.5,6.15,float(z)+10),Vector3(.035,.035,sqrt(dx*dx+400)),Color("363b39"))
   cable.get_parent_node_3d().rotation.y = atan2(dx,20.0)
 _make_player()
 _make_ui()

func _make_player() -> void:
 player = CharacterBody3D.new()
 add_child(player)
 player.position = Vector3(center(5),1.0,5)
 var collision := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius = .3
 capsule.height = 1.8
 collision.shape = capsule
 player.add_child(collision)
 avatar = load("res://assets/character/UAL1_Standard.glb").instantiate()
 player.add_child(avatar)
 avatar.position.y = -.90
 anim = avatar.find_child("AnimationPlayer",true,false)
 for clip in ["Idle","Walk","Jog_Fwd","Sprint","Jump"]:
  if anim.has_animation(clip): anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
 anim.play("Idle")
 camera = Camera3D.new()
 add_child(camera)
 camera.current = true
 camera.fov = 70

func _physics_process(delta: float) -> void:
 var keyboard := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
 var input := (joy + keyboard).limit_length(1.0)
 var dir := Vector3(input.x,0,-input.y).rotated(Vector3.UP,yaw)
 var speed := 6.5 if running or Input.is_key_pressed(KEY_SHIFT) else 3.5
 var accel := 12.0 if dir.length() > 0.1 else 16.0
 player.velocity.x = move_toward(player.velocity.x,dir.x*speed,accel*delta)
 player.velocity.z = move_toward(player.velocity.z,dir.z*speed,accel*delta)
 if not player.is_on_floor(): player.velocity.y -= 18.0*delta
 player.move_and_slide()
 player.position.z = clampf(player.position.z, 0.5, 149.0)
 var moving := dir.length() > .1
 if moving:
  avatar.rotation.y = atan2(dir.x,dir.z)
  gait_time += delta * (12.0 if speed > 4.0 else 8.0)
  if look_touch == -1 and not mouse_look:
   pitch = lerpf(pitch,-.08,1.0-exp(-2.2*delta))
 var in_air := not player.is_on_floor()
 if airborne_before and not in_air: land_left = 0.24
 airborne_before = in_air
 land_left = maxf(0.0,land_left-delta)
 jump_start_left = maxf(0.0,jump_start_left-delta)
 punch_left = maxf(0.0,punch_left-delta)
 var selected := "Idle"
 if punch_left > 0.0:
  selected = punch_clip
 elif in_air:
  selected = "Jump_Start" if jump_start_left > 0.0 else "Jump"
 elif land_left > 0.0:
  selected = "Jump_Land"
 elif moving:
  selected = "Sprint" if speed > 4.0 else "Walk"
 if anim and anim.current_animation != selected:
  anim.play(selected,.18)
 var pivot := player.position + Vector3(0,.45,0)
 var back := Vector3(0,0,-1).rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
 var desired := pivot + (back*.05 if fpp else back*4.0)
 if not fpp:
  var query := PhysicsRayQueryParameters3D.create(pivot,desired)
  query.exclude = [player.get_rid()]
  var hit := get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty():
   desired = hit.position + hit.normal*.16
 camera.position = desired
 camera.look_at(pivot-back*2.0,Vector3.UP)
 avatar.visible = not fpp

func _input(event: InputEvent) -> void:
 if event is InputEventScreenTouch:
  if event.pressed:
   if event.position.x < get_viewport().get_visible_rect().size.x*.4:
    joy_touch = event.index
    _update_joy(event.position)
   elif event.position.y < get_viewport().get_visible_rect().size.y*.72:
    look_touch = event.index
  else:
   if event.index == joy_touch:
    joy_touch = -1
    joy = Vector2.ZERO
    if knob: knob.position = Vector2(35,35)
   if event.index == look_touch: look_touch = -1
 elif event is InputEventScreenDrag:
  if event.index == joy_touch: _update_joy(event.position)
  if event.index == look_touch: _look(event.relative)
 elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
  if event.pressed:
   if base.get_global_rect().grow(35).has_point(event.position):
    mouse_joy = true
    _update_joy(event.position)
   elif event.position.y < get_viewport().get_visible_rect().size.y*.72:
    mouse_look = true
  else:
   mouse_look = false
   mouse_joy = false
   joy = Vector2.ZERO
   if knob: knob.position = Vector2(35,35)
 elif event is InputEventMouseMotion:
  if mouse_joy: _update_joy(event.position)
  elif mouse_look: _look(event.relative)
 elif event is InputEventKey and event.pressed and not event.echo:
  if event.keycode == KEY_SPACE: _jump()
  if event.keycode == KEY_F: _punch()
  if event.keycode == KEY_V: _toggle_camera()

func _look(rel: Vector2) -> void:
 yaw -= rel.x*.005
 pitch = clampf(pitch-rel.y*.004,-.85,.75)

func _update_joy(pos: Vector2) -> void:
 var center_point := base.global_position + base.size*.5
 var displacement := (pos-center_point).limit_length(42.0)
 joy = displacement/42.0
 knob.position = Vector2(35,35)+displacement

func _jump() -> void:
 if player.is_on_floor():
  player.velocity.y = 6.0
  jump_start_left = .22

func _punch() -> void:
 if punch_left <= 0.0:
  punch_clip = "Punch_Cross" if punch_clip == "Punch_Jab" else "Punch_Jab"
  punch_left = .55

func _toggle_camera() -> void:
 fpp = not fpp

func _make_ui() -> void:
 var layer := CanvasLayer.new()
 add_child(layer)
 var label := Label.new()
 label.text = "BRANDAL CERIA  •  GODOT 3D BLOCKOUT\nPosisi dan bangunan masih perkiraan"
 label.position = Vector2(20,18)
 layer.add_child(label)
 base = ColorRect.new()
 base.color = Color(0.15,0.2,0.22,0.5)
 base.position = Vector2(32,570)
 base.size = Vector2(110,110)
 base.mouse_filter = Control.MOUSE_FILTER_IGNORE
 layer.add_child(base)
 knob = ColorRect.new()
 knob.color = Color(0.9,1.0,0.85,0.65)
 knob.size = Vector2(40,40)
 knob.position = Vector2(35,35)
 knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
 base.add_child(knob)
 var panel := HBoxContainer.new()
 panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
 panel.offset_left = -390
 panel.offset_top = -90
 panel.offset_right = -15
 panel.offset_bottom = -20
 layer.add_child(panel)
 for name in ["TPP / FPP", "LARI", "LOMPAT", "PUKUL"]:
  var button := Button.new()
  button.text = name
  button.custom_minimum_size = Vector2(86,60)
  panel.add_child(button)
  if name == "TPP / FPP": button.pressed.connect(_toggle_camera)
  if name == "LARI":
   button.button_down.connect(func(): running = true)
   button.button_up.connect(func(): running = false)
  if name == "LOMPAT": button.pressed.connect(_jump)
  if name == "PUKUL": button.pressed.connect(_punch)
