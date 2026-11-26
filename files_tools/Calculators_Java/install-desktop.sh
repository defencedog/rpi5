#!/usr/bin/env bash
# Generates and installs ~/.local/share/applications/engineering-calculators.desktop
# with paths pointing to the current Calculators_Java directory.

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
LOCAL_DESKTOP="$BASE_DIR/engineering-calculators.desktop"
INSTALLED_DESKTOP="$APP_DIR/engineering-calculators.desktop"

mkdir -p "$APP_DIR"
chmod +x "$BASE_DIR/launch_calculators.sh"

cat >"$LOCAL_DESKTOP" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Engineering Calculators
GenericName=Process & Engineering Calculator Suite
Comment=Unified launcher for Steam/J, TankCalc, MathPad, GaX Psychrometrics & ODE Toolkit
Exec=$BASE_DIR/launch_calculators.sh
Path=$BASE_DIR
Icon=$BASE_DIR/icons/eng-calc-suite.png
Terminal=false
StartupNotify=true
Categories=Science;Engineering;Calculator;
Keywords=steam;tank;mollier;gas;thermodynamics;engineering;calculator;mathpad;condenser;units;periodic;ts;fitting;curve;matrix;plot;psychrometrics;humidity;ashrae;ode;differential;lorenz;
Actions=SteamJ;TankCalc;MathPadSteam;MathPadSteamGraph;MathPadGas;MathPadMollier;MathPadTS;MathPadCharts;MathPadUnit;MathPadPeriod;MathPadFitting;MathPadPlot;MathPadMatrix;MathPadCalc;Psychrometrics;ODEToolkit;

[Desktop Action SteamJ]
Name=Steam/J — Steam & HEI Condenser (Calc1)
Icon=$BASE_DIR/icons/calc1-steamj.png
Exec=$BASE_DIR/launch_calculators.sh steamj

[Desktop Action TankCalc]
Name=TankCalc — Storage Tank Volume & Mass (Calc2)
Icon=$BASE_DIR/icons/calc2-tankcalc.png
Exec=$BASE_DIR/launch_calculators.sh tankcalc

[Desktop Action MathPadSteam]
Name=MathPad — Steam & Water Properties (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-steam.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-steam

[Desktop Action MathPadSteamGraph]
Name=MathPad — Steam Props + Live Graphs (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-steam-graph.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-steam-graph

[Desktop Action MathPadGas]
Name=MathPad — Gas Properties & Tables (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-gas.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-gas

[Desktop Action MathPadMollier]
Name=MathPad — Mollier Chart h-s (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-mollier.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-mollier

[Desktop Action MathPadTS]
Name=MathPad — T-s Diagram Steam (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-ts.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-ts

[Desktop Action MathPadCharts]
Name=MathPad — Steam Charts 4-in-1 (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-charts.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-charts

[Desktop Action MathPadUnit]
Name=MathPad — Unit Converter (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-unit.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-unit

[Desktop Action MathPadPeriod]
Name=MathPad — Periodic Table (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-period.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-period

[Desktop Action MathPadFitting]
Name=MathPad — Curve Fitting (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-fitting.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-fitting

[Desktop Action MathPadPlot]
Name=MathPad — Function Plotter (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-plot.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-plot

[Desktop Action MathPadMatrix]
Name=MathPad — Matrix Calculator (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-matrix.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-matrix

[Desktop Action MathPadCalc]
Name=MathPad — Scientific Calculator (Calc3)
Icon=$BASE_DIR/icons/calc3-mathpad-calc.png
Exec=$BASE_DIR/launch_calculators.sh mathpad-calc

[Desktop Action Psychrometrics]
Name=GaX Psychrometrics — Moist Air Properties (Calc4)
Icon=$BASE_DIR/icons/calc4-psychrometrics.png
Exec=$BASE_DIR/launch_calculators.sh psychro

[Desktop Action ODEToolkit]
Name=ODE Toolkit — Differential Equations Solver (Calc5)
Icon=$BASE_DIR/icons/calc5-odetoolkit.png
Exec=$BASE_DIR/launch_calculators.sh odetoolkit
EOF

chmod +x "$LOCAL_DESKTOP"
cp "$LOCAL_DESKTOP" "$INSTALLED_DESKTOP"
chmod +x "$INSTALLED_DESKTOP"

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi

echo "Installed Start Menu launcher: $INSTALLED_DESKTOP"
