#!/bin/bash
# ============================================================
# MECH//CORE — MASTER BUILDER
# Run this single script in GitHub Codespaces to build the
# entire project from scratch, automatically.
#
# Usage:
#   chmod +x mechcore_build_all.sh
#   ./mechcore_build_all.sh
# ============================================================

set -e  # Exit immediately on any error۳تق

echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║         MECH//CORE — FULL PROJECT BUILDER        ║"
echo "║     Physics-Based Modular Robot Combat Game      ║"
echo "╚══════════════════════════════════════════════════╝"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

run_phase() {
    local phase_num=$1
    local phase_script="$SCRIPT_DIR/mechcore_phase${phase_num}.sh"
    echo ""
    echo "┌─────────────────────────────────────────────────┐"
    echo "│  Running Phase ${phase_num}...                              │"
    echo "└─────────────────────────────────────────────────┘"
    chmod +x "$phase_script"
    bash "$phase_script"
    echo ""
    echo "✔ Phase ${phase_num} done."
    sleep 0.5
}

run_phase 1
run_phase 2
run_phase 3
run_phase 4
run_phase 5
run_phase 6

echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║   🎉  MECH//CORE BUILD COMPLETE!                 ║"
echo "║                                                  ║"
echo "║   Open the MechCore/ folder in Godot 4           ║"
echo "║   Import → Run → Press F5 to play                ║"
echo "╚══════════════════════════════════════════════════╝"
echo ""
