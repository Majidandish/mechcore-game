#!/bin/bash
# ============================================================
# MECH//CORE - Phase 6: Verification & Summary
# ============================================================

echo "🔥 MECH//CORE Builder — Phase 6: Verification"
echo "================================================"

cd MechCore

ERRORS=0

check() {
    if [ -f "$1" ]; then
        echo "  ✅ $1"
    else
        echo "  ❌ MISSING: $1"
        ERRORS=$((ERRORS + 1))
    fi
}

echo ""
echo "── Data Layer ──────────────────────────────────────"
check "data/robot_parts.json"
check "data/balance_config.json"
check "project.godot"

echo ""
echo "── Core Scripts ────────────────────────────────────"
check "scripts/core/robot_data.gd"
check "scripts/core/parts_database.gd"
check "scripts/core/game_events.gd"
check "scripts/core/robot_controller.gd"
check "scripts/core/part_base.gd"
check "scripts/core/player_input.gd"
check "scripts/core/weapon_base.gd"
check "scripts/core/weapon_laser.gd"
check "scripts/core/weapon_cannon.gd"
check "scripts/core/projectile.gd"

echo ""
echo "── Systems ─────────────────────────────────────────"
check "scripts/systems/robot_assembler.gd"
check "scripts/systems/save_system.gd"
check "scripts/systems/combat_system.gd"
check "scripts/systems/arena_manager.gd"
check "scripts/systems/arena_initializer.gd"

echo ""
echo "── Physics ─────────────────────────────────────────"
check "scripts/physics/robot_physics.gd"

echo ""
echo "── AI ───────────────────────────────────────────────"
check "scripts/ai/enemy_ai.gd"

echo ""
echo "── UI ───────────────────────────────────────────────"
check "scripts/ui/hud.gd"

echo ""
echo "── Scenes ───────────────────────────────────────────"
check "scenes/robot/robot_base.tscn"
check "scenes/parts/core_light.tscn"
check "scenes/parts/core_heavy.tscn"
check "scenes/parts/legs_biped.tscn"
check "scenes/parts/legs_spider.tscn"
check "scenes/parts/legs_tank.tscn"
check "scenes/parts/arm_light.tscn"
check "scenes/parts/arm_heavy.tscn"
check "scenes/parts/head_sensor.tscn"
check "scenes/weapons/laser_mk1.tscn"
check "scenes/weapons/cannon_mk1.tscn"
check "scenes/weapons/minigun_mk1.tscn"
check "scenes/weapons/projectile.tscn"
check "scenes/arena/main_arena.tscn"

echo ""
echo "────────────────────────────────────────────────────"
if [ $ERRORS -eq 0 ]; then
    echo "✅ All files present. Project is complete!"
else
    echo "❌ $ERRORS file(s) missing. Re-run the relevant phase scripts."
fi

echo ""
echo "════════════════════════════════════════════════════"
echo "  MECH//CORE — Project Structure Summary"
echo "════════════════════════════════════════════════════"
echo ""
find . -not -path '*/\.*' | sort | sed 's|[^/]*/|  |g'

echo ""
echo "════════════════════════════════════════════════════"
echo "  NEXT STEPS — Open in Godot 4"
echo "════════════════════════════════════════════════════"
echo ""
echo "1. Download & install Godot 4 from https://godotengine.org"
echo "2. Open Godot → Import → select this MechCore/ folder"
echo "3. Open scenes/arena/main_arena.tscn"
echo "4. Add ArenaInitializer script to the ArenaInitializer node:"
echo "     Node > Attach Script > res://scripts/systems/arena_initializer.gd"
echo "5. Press F5 (Run Project)"
echo ""
echo "🎮 Controls:"
echo "   WASD       — Move robot"
echo "   Left click — Shoot"
echo "   Space      — Jump (if legs support it)"
echo "   Touch      — Left half = joystick, Right half = camera"
echo ""
echo "💾 Save a build in-game:"
echo "   robot_data.build_name = 'MyBuild'"
echo "   SaveSystem.save_build(robot_data)"
echo ""
echo "📤 Share a build:"
echo "   var code = robot_data.to_share_code()"
echo "   # Send code string to friend"
echo "   var imported = RobotData.from_share_code(code)"
echo ""
