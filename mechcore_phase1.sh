#!/bin/bash
# ============================================================
# MECH//CORE - Phase 1: Project Structure & Data Layer
# Run in GitHub Codespaces shell
# ============================================================

echo "🔥 MECH//CORE Builder — Phase 1: Project Structure"
echo "===================================================="

PROJECT="MechCore"
mkdir -p $PROJECT
cd $PROJECT

# ── Directory Structure ──────────────────────────────────────
mkdir -p scenes/{robot,parts,weapons,arena,enemies,ui}
mkdir -p scripts/{core,systems,ai,physics}
mkdir -p data assets/{models,vfx,audio}

echo "✅ Directory structure created"

# ── project.godot ────────────────────────────────────────────
cat > project.godot << 'EOF'
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; but the file format allows editing it in your case.

config_version=5

[application]

config/name="MECH//CORE"
config/description="Physics-based modular robot combat game"
run/main_scene="res://scenes/arena/main_arena.tscn"
config/features=PackedStringArray("4.2", "Mobile")
config/icon="res://assets/icon.svg"

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[input]

move_left={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":65,"key_label":0,"unicode":97,"echo":false,"script":null)]
}
move_right={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":68,"key_label":0,"unicode":100,"echo":false,"script":null)]
}
move_forward={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":87,"key_label":0,"unicode":119,"echo":false,"script":null)]
}
move_back={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":83,"key_label":0,"unicode":115,"echo":false,"script":null)]
}
shoot={
"deadzone": 0.5,
"events": [Object(InputEventMouseButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"button_mask":1,"position":Vector2(0, 0),"global_position":Vector2(0, 0),"factor":1.0,"button_index":1,"pressed":false,"double_click":false,"script":null)]
}
jump={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":32,"key_label":0,"unicode":32,"echo":false,"script":null)]
}

[physics]

common/physics_ticks_per_second=60
3d/default_gravity=9.8

[rendering]

textures/canvas_textures/default_texture_filter=0
renderer/rendering_method="mobile"
EOF

echo "✅ project.godot created"

# ── data/robot_parts.json ────────────────────────────────────
cat > data/robot_parts.json << 'EOF'
{
  "cores": {
    "core_light_v1": {
      "id": "core_light_v1",
      "name": "Light Core",
      "scene": "res://scenes/parts/core_light.tscn",
      "weight": 20.0,
      "max_energy": 100.0,
      "energy_regen": 5.0,
      "max_heat": 80.0,
      "heat_dissipation": 3.0,
      "armor": 30.0,
      "socket_slots": ["head", "arm_left", "arm_right", "legs", "weapon"]
    },
    "core_heavy_v1": {
      "id": "core_heavy_v1",
      "name": "Heavy Core",
      "scene": "res://scenes/parts/core_heavy.tscn",
      "weight": 60.0,
      "max_energy": 200.0,
      "energy_regen": 8.0,
      "max_heat": 150.0,
      "heat_dissipation": 6.0,
      "armor": 80.0,
      "socket_slots": ["head", "arm_left", "arm_right", "legs", "weapon", "utility"]
    }
  },
  "legs": {
    "legs_biped_v1": {
      "id": "legs_biped_v1",
      "name": "Biped Legs",
      "scene": "res://scenes/parts/legs_biped.tscn",
      "weight": 15.0,
      "energy_cost": 2.0,
      "heat_gen": 1.0,
      "speed": 8.0,
      "stability": 0.8,
      "can_jump": true,
      "jump_force": 10.0
    },
    "legs_spider_v1": {
      "id": "legs_spider_v1",
      "name": "Spider Legs",
      "scene": "res://scenes/parts/legs_spider.tscn",
      "weight": 25.0,
      "energy_cost": 4.0,
      "heat_gen": 2.0,
      "speed": 12.0,
      "stability": 1.0,
      "can_jump": false,
      "jump_force": 0.0
    },
    "legs_tank_v1": {
      "id": "legs_tank_v1",
      "name": "Tank Treads",
      "scene": "res://scenes/parts/legs_tank.tscn",
      "weight": 40.0,
      "energy_cost": 6.0,
      "heat_gen": 3.0,
      "speed": 4.0,
      "stability": 1.5,
      "can_jump": false,
      "jump_force": 0.0
    }
  },
  "arms": {
    "arm_light_v1": {
      "id": "arm_light_v1",
      "name": "Light Arm",
      "scene": "res://scenes/parts/arm_light.tscn",
      "weight": 8.0,
      "energy_cost": 1.0,
      "heat_gen": 0.5,
      "armor": 15.0,
      "weapon_slots": 1
    },
    "arm_heavy_v1": {
      "id": "arm_heavy_v1",
      "name": "Heavy Arm",
      "scene": "res://scenes/parts/arm_heavy.tscn",
      "weight": 20.0,
      "energy_cost": 2.5,
      "heat_gen": 1.5,
      "armor": 40.0,
      "weapon_slots": 2
    }
  },
  "weapons": {
    "laser_mk1": {
      "id": "laser_mk1",
      "name": "Laser MK1",
      "scene": "res://scenes/weapons/laser_mk1.tscn",
      "weight": 5.0,
      "energy_cost": 10.0,
      "heat_gen": 8.0,
      "damage": 25.0,
      "fire_rate": 0.2,
      "range": 40.0,
      "knockback": 2.0,
      "projectile_speed": 60.0,
      "type": "beam"
    },
    "cannon_mk1": {
      "id": "cannon_mk1",
      "name": "Cannon MK1",
      "scene": "res://scenes/weapons/cannon_mk1.tscn",
      "weight": 15.0,
      "energy_cost": 20.0,
      "heat_gen": 15.0,
      "damage": 80.0,
      "fire_rate": 1.5,
      "range": 30.0,
      "knockback": 15.0,
      "projectile_speed": 40.0,
      "type": "projectile"
    },
    "minigun_mk1": {
      "id": "minigun_mk1",
      "name": "Minigun MK1",
      "scene": "res://scenes/weapons/minigun_mk1.tscn",
      "weight": 12.0,
      "energy_cost": 5.0,
      "heat_gen": 12.0,
      "damage": 8.0,
      "fire_rate": 0.08,
      "range": 20.0,
      "knockback": 1.0,
      "projectile_speed": 50.0,
      "type": "projectile"
    }
  },
  "heads": {
    "head_sensor_v1": {
      "id": "head_sensor_v1",
      "name": "Sensor Head",
      "scene": "res://scenes/parts/head_sensor.tscn",
      "weight": 5.0,
      "energy_cost": 1.0,
      "heat_gen": 0.3,
      "armor": 10.0,
      "detection_range": 30.0,
      "scan_speed": 1.0
    }
  }
}
EOF

echo "✅ robot_parts.json created"

# ── data/balance_config.json ─────────────────────────────────
cat > data/balance_config.json << 'EOF'
{
  "physics": {
    "overload_threshold": 1.2,
    "critical_overload": 1.5,
    "overload_speed_penalty": 0.4,
    "overheat_shutdown_time": 3.0,
    "energy_empty_penalty": 0.6
  },
  "combat": {
    "part_break_threshold": 0.0,
    "knockback_mass_factor": 0.5,
    "destruction_impulse": 8.0,
    "part_break_particle_count": 20
  },
  "ai": {
    "chase_range": 25.0,
    "attack_range": 10.0,
    "retreat_health_threshold": 0.25,
    "path_update_rate": 0.3,
    "reaction_time": 0.2
  },
  "arena": {
    "match_duration": 240.0,
    "round_start_countdown": 3.0,
    "respawn_time": 5.0
  },
  "performance": {
    "max_active_projectiles": 50,
    "max_particles_per_explosion": 30,
    "lod_distance_near": 15.0,
    "lod_distance_far": 35.0,
    "physics_update_rate_far": 10
  }
}
EOF

echo "✅ balance_config.json created"

echo ""
echo "🎉 Phase 1 Complete!"
echo "   Project structure and data layer ready."
echo "   Run mechcore_phase2.sh next."
