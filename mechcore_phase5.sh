#!/bin/bash
# ============================================================
# MECH//CORE - Phase 5: Scene Files, Autoloads & Master Runner
# ============================================================

echo "🔥 MECH//CORE Builder — Phase 5: Scenes & Final Assembly"
echo "==========================================================="

cd MechCore

# ── scenes/robot/robot_base.tscn ────────────────────────────
cat > scenes/robot/robot_base.tscn << 'EOF'
[gd_scene load_steps=3 format=3 uid="uid://robot_base"]

[ext_resource type="Script" path="res://scripts/core/robot_controller.gd" id="1"]
[ext_resource type="Script" path="res://scripts/physics/robot_physics.gd" id="2"]

[node name="RobotBase" type="CharacterBody3D"]
script = ExtResource("1")

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
shape = CapsuleShape3D.new()

[node name="RobotPhysics" type="Node" parent="."]
script = ExtResource("2")

[node name="SocketCore" type="Node3D" parent="."]
position = Vector3(0, 0.5, 0)

[node name="SocketLegs" type="Node3D" parent="."]
position = Vector3(0, -0.8, 0)

[node name="SocketArmLeft" type="Node3D" parent="."]
position = Vector3(-0.6, 0.3, 0)

[node name="SocketArmRight" type="Node3D" parent="."]
position = Vector3(0.6, 0.3, 0)

[node name="SocketWeapon" type="Node3D" parent="."]
position = Vector3(0.6, 0.4, -0.3)

[node name="SocketHead" type="Node3D" parent="."]
position = Vector3(0, 1.1, 0)
EOF

echo "✅ robot_base.tscn"

# ── Generic part scenes (procedurally generated boxes) ──────
for PART_ID in core_light core_heavy legs_biped legs_spider legs_tank arm_light arm_heavy head_sensor; do
cat > scenes/parts/${PART_ID}.tscn << PARTEOF
[gd_scene load_steps=2 format=3 uid="uid://${PART_ID}"]

[ext_resource type="Script" path="res://scripts/core/part_base.gd" id="1"]

[node name="${PART_ID^}" type="Node3D"]
script = ExtResource("1")

[node name="MeshInstance3D" type="MeshInstance3D" parent="."]
mesh = BoxMesh.new()

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
shape = BoxShape3D.new()
PARTEOF
done
echo "✅ Part scenes created (core, legs, arms, head)"

# ── Weapon scenes ────────────────────────────────────────────
for WEAPON in laser_mk1 cannon_mk1 minigun_mk1; do
SCRIPT="weapon_laser"
if [ "$WEAPON" = "cannon_mk1" ]; then SCRIPT="weapon_cannon"; fi
cat > scenes/weapons/${WEAPON}.tscn << WEOF
[gd_scene load_steps=2 format=3 uid="uid://${WEAPON}"]

[ext_resource type="Script" path="res://scripts/core/${SCRIPT}.gd" id="1"]

[node name="${WEAPON^}" type="Node3D"]
script = ExtResource("1")

[node name="Muzzle" type="Node3D" parent="."]
position = Vector3(0, 0, -0.5)
WEOF
done
echo "✅ Weapon scenes created"

# ── Projectile scene ─────────────────────────────────────────
cat > scenes/weapons/projectile.tscn << 'EOF'
[gd_scene load_steps=3 format=3 uid="uid://projectile"]

[ext_resource type="Script" path="res://scripts/core/projectile.gd" id="1"]

[node name="Projectile" type="Area3D"]
script = ExtResource("1")

[node name="MeshInstance3D" type="MeshInstance3D" parent="."]
mesh = SphereMesh.new()
transform = Transform3D(0.1, 0, 0, 0, 0.1, 0, 0, 0, 0.1, 0, 0, 0)

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
shape = SphereShape3D.new()
EOF
echo "✅ projectile.tscn"

# ── Main Arena scene ─────────────────────────────────────────
cat > scenes/arena/main_arena.tscn << 'EOF'
[gd_scene load_steps=8 format=3 uid="uid://main_arena"]

[ext_resource type="Script" path="res://scripts/systems/arena_manager.gd" id="1"]
[ext_resource type="Script" path="res://scripts/core/player_input.gd"    id="2"]
[ext_resource type="Script" path="res://scripts/ai/enemy_ai.gd"           id="3"]
[ext_resource type="Script" path="res://scripts/systems/robot_assembler.gd" id="4"]
[ext_resource type="Script" path="res://scripts/ui/hud.gd"                id="5"]

[node name="MainArena" type="Node3D"]

[node name="ArenaManager" type="Node" parent="."]
script = ExtResource("1")

[node name="Environment" type="Node3D" parent="."]

[node name="Floor" type="StaticBody3D" parent="Environment"]

[node name="FloorMesh" type="MeshInstance3D" parent="Environment/Floor"]
mesh = PlaneMesh.new()
transform = Transform3D(20, 0, 0, 0, 1, 0, 0, 0, 20, 0, 0, 0)

[node name="FloorCollision" type="CollisionShape3D" parent="Environment/Floor"]
shape = BoxShape3D.new()

[node name="Wall_N" type="StaticBody3D" parent="Environment"]
transform = Transform3D(1,0,0, 0,1,0, 0,0,1, 0,2,-10)

[node name="WallMesh" type="MeshInstance3D" parent="Environment/Wall_N"]
mesh = BoxMesh.new()
transform = Transform3D(20,0,0, 0,4,0, 0,0,0.3, 0,0,0)

[node name="WallCollision" type="CollisionShape3D" parent="Environment/Wall_N"]
shape = BoxShape3D.new()

[node name="SpawnPoints" type="Node3D" parent="."]

[node name="PlayerSpawn" type="Marker3D" parent="SpawnPoints"]
transform = Transform3D(1,0,0, 0,1,0, 0,0,1, 0,0.5,-6)

[node name="EnemySpawn1" type="Marker3D" parent="SpawnPoints"]
transform = Transform3D(1,0,0, 0,1,0, 0,0,1, 0,0.5,6)

[node name="EnemySpawn2" type="Marker3D" parent="SpawnPoints"]
transform = Transform3D(1,0,0, 0,1,0, 0,0,1, -4,0.5,4)

[node name="CameraPivot" type="Node3D" parent="."]
transform = Transform3D(1,0,0, 0,1,0, 0,0,1, 0,5,0)

[node name="Camera3D" type="Camera3D" parent="CameraPivot"]
transform = Transform3D(1,0,0, 0,0.8,-0.6, 0,0.6,0.8, 0,6,10)
fov = 65.0

[node name="DirectionalLight3D" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.8,0.4,-0.4, -0.3,0.9,0.3, 0.5,-0.1,0.9, 0,10,0)
light_energy = 1.2
shadow_enabled = true

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]

[node name="HUD" type="CanvasLayer" parent="."]
script = ExtResource("5")

[node name="ArenaInitializer" type="Node" parent="."]
script = ExtResource("4")
EOF
echo "✅ main_arena.tscn"

# ── Arena initializer script ─────────────────────────────────
cat > scripts/systems/arena_initializer.gd << 'EOF'
class_name ArenaInitializer
extends Node

## Bootstraps the arena: assembles player + enemies, wires systems.

@onready var arena_manager: ArenaManager = $"../ArenaManager"
@onready var player_spawn:  Marker3D     = $"../SpawnPoints/PlayerSpawn"
@onready var enemy_spawn1:  Marker3D     = $"../SpawnPoints/EnemySpawn1"
@onready var enemy_spawn2:  Marker3D     = $"../SpawnPoints/EnemySpawn2"
@onready var camera_pivot:  Node3D       = $"../CameraPivot"
@onready var hud:           HUD          = $"../HUD"

var assembler:     RobotAssembler
var combat:        CombatSystem
var player_robot:  RobotController

func _ready() -> void:
	assembler = RobotAssembler.new()
	add_child(assembler)

	combat = get_node("/root/CombatSystem")

	## Build player robot from saved build or default
	var save_sys: SaveSystem = get_node("/root/SaveSystem")
	var builds := save_sys.list_builds()
	var player_data: RobotData
	if builds.size() > 0:
		player_data = save_sys.load_build(builds[0])
	else:
		player_data = _default_player_build()

	player_robot = assembler.assemble(player_data, true)
	player_robot.global_position = player_spawn.global_position
	get_parent().add_child(player_robot)
	combat.register_robot(player_robot)

	## Wire player input
	var input_node := PlayerInput.new()
	input_node.robot        = player_robot
	input_node.camera_pivot = camera_pivot
	player_robot.add_child(input_node)

	## Make camera follow player
	camera_pivot.get_parent().remove_child(camera_pivot)
	player_robot.add_child(camera_pivot)
	camera_pivot.position = Vector3(0, 3, 0)

	## Bind HUD
	hud.bind_robot(player_robot)

	## Spawn enemies
	var enemies: Array = []
	var enemy_spawns := [enemy_spawn1, enemy_spawn2]
	var enemy_builds := [_default_enemy_build("tank"), _default_enemy_build("spider")]

	for i in enemy_spawns.size():
		var edata := enemy_builds[i]
		var enemy := assembler.assemble(edata, false)
		enemy.global_position = enemy_spawns[i].global_position
		get_parent().add_child(enemy)
		combat.register_robot(enemy)

		var ai := EnemyAI.new()
		ai.archetype = edata.get_meta("archetype", "tank")
		enemy.add_child(ai)
		ai.initialize(enemy)
		ai.set_target(player_robot)
		enemies.append(enemy)

	## Start match
	arena_manager.start_match(player_robot, enemies)
	arena_manager.countdown_tick.connect(hud.show_countdown)

func _default_player_build() -> RobotData:
	var d         := RobotData.new()
	d.build_name   = "Default"
	d.core_id      = "core_light_v1"
	d.legs_id      = "legs_biped_v1"
	d.arm_left_id  = "arm_light_v1"
	d.arm_right_id = "arm_light_v1"
	d.weapon_id    = "laser_mk1"
	return d

func _default_enemy_build(archetype: String) -> RobotData:
	var d := RobotData.new()
	d.set_meta("archetype", archetype)
	match archetype:
		"tank":
			d.build_name   = "Tank Enemy"
			d.core_id      = "core_heavy_v1"
			d.legs_id      = "legs_tank_v1"
			d.arm_left_id  = "arm_heavy_v1"
			d.arm_right_id = "arm_heavy_v1"
			d.weapon_id    = "cannon_mk1"
		"spider":
			d.build_name   = "Spider Enemy"
			d.core_id      = "core_light_v1"
			d.legs_id      = "legs_spider_v1"
			d.arm_left_id  = "arm_light_v1"
			d.arm_right_id = "arm_light_v1"
			d.weapon_id    = "minigun_mk1"
	return d
EOF
echo "✅ arena_initializer.gd"

# ── Autoloads (singletons) entry in project.godot ───────────
python3 - << 'PYEOF'
import re

with open("project.godot", "r") as f:
    content = f.read()

autoloads = """
[autoload]

PartsDatabase="*res://scripts/core/parts_database.gd"
GameEvents="*res://scripts/core/game_events.gd"
CombatSystem="*res://scripts/systems/combat_system.gd"
SaveSystem="*res://scripts/systems/save_system.gd"
"""

if "[autoload]" not in content:
    content += autoloads
    with open("project.godot", "w") as f:
        f.write(content)
    print("Autoloads injected into project.godot")
else:
    print("Autoloads already present")
PYEOF

echo "✅ Autoloads registered"

echo ""
echo "🎉 Phase 5 Complete! All scenes and assembly logic ready."
echo "   Run mechcore_phase6.sh for final verification."
