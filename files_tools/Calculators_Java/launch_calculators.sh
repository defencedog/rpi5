#!/usr/bin/env bash
# Unified Zenity Launcher for Engineering Java Calculators
# - Supports interactive Zenity GUI selection (single double-click or Ctrl+click multi-launch).
# - Stays open after launching calculators until the user clicks Close (or presses Esc).
# - Also supports direct CLI launch via argument (used by .desktop right-click actions).

set -uo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ICON_DIR="$BASE_DIR/icons"
MENU_ICON_DIR="$ICON_DIR/menu"
LOG_FILE="/tmp/eng-calculators-java.log"

# Select a Java runtime that still includes java.applet.Applet / javax.swing.JApplet.
# Users can override the runtime via ENG_CALC_JAVA=/path/to/java.
# (Java 26+/27 removed the Applet API under JEP 504; Java 17 LTS runs all 14 tools.)
find_compatible_java() {
    if [[ -n "${ENG_CALC_JAVA:-}" && -x "${ENG_CALC_JAVA}" ]]; then
        echo "${ENG_CALC_JAVA}"
        return 0
    fi

    local candidates=(
        "/usr/lib/jvm/java-17-openjdk-arm64/bin/java"
        "/usr/lib/jvm/temurin-17-jre-arm64/bin/java"
        "/usr/lib/jvm/default-java/bin/java"
    )
    for bin in "${candidates[@]}"; do
        if [[ -x "$bin" ]]; then
            echo "$bin"
            return 0
        fi
    done

    local found
    found="$(find /usr/lib/jvm -maxdepth 3 -path '*/bin/java' -executable 2>/dev/null \
        | grep -E '(java-17|temurin-17|java-11|java-21|java-8)' | head -n 1 || true)"
    if [[ -n "$found" ]]; then
        echo "$found"
        return 0
    fi

    command -v java 2>/dev/null || true
}

JAVA_BIN="$(find_compatible_java)"
if [[ -z "$JAVA_BIN" || ! -x "$JAVA_BIN" ]]; then
    zenity --error \
        --title="Engineering Calculators — Java Not Found" \
        --text="Could not locate a Java runtime (Java 17 recommended).\nPlease install openjdk-17-jre." \
        2>/dev/null || echo "ERROR: Java runtime not found." >&2
    exit 1
fi

JAVA_OPTS=(
    -Dawt.useSystemAAFontSettings=on
    -Dswing.aatext=true
)

launch_app() {
    local id="$1"
    local ts
    ts="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$ts] Launching '$id' using $JAVA_BIN" >>"$LOG_FILE"

    case "$id" in
        steamj)
            (
                cd "$BASE_DIR/Calc1" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc1/steam_props.jar" \
                    SteamApplication </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        tankcalc)
            (
                cd "$BASE_DIR/Calc2" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -jar "$BASE_DIR/Calc2/TankCalc.jar" </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-steam)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.st.StApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-steam-graph)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.st_g.StApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-gas)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.gas.GasApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-mollier)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.mollier.MollierApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-ts)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.chart_ts.TSApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-charts)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.chart.ChartApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-unit)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.unit.UnitApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-period)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.period.PeriodApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-fitting)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.fitting.FitApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-plot)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.plotting.PlotApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-matrix)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.matrix.MatrixApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        mathpad-calc)
            (
                cd "$BASE_DIR/Calc3" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" \
                    -cp "$BASE_DIR/Calc3/mp.jar" \
                    com.mathpad.wt.calc.CalcApplet </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        psychro)
            (
                cd "$BASE_DIR/Calc4" || exit 1
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" -Xmx192m \
                    -jar "$BASE_DIR/Calc4/GaxPsychrometrics.jar" </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        odetoolkit)
            (
                cd "$BASE_DIR/Calc5" || exit 1
                if [[ ! -f "$BASE_DIR/Calc5/lib/swing-layout-1.0.jar" ]] && command -v unzip >/dev/null 2>&1; then
                    mkdir -p "$BASE_DIR/Calc5/lib"
                    unzip -o -j "$BASE_DIR/Calc5/ODEToolkit.jar" "*.jar" -d "$BASE_DIR/Calc5/lib" >/dev/null 2>&1 || true
                fi
                nohup "$JAVA_BIN" "${JAVA_OPTS[@]}" -Xms128m -Xmx512m \
                    -cp "$BASE_DIR/Calc5/ODEToolkit.jar:$BASE_DIR/Calc5/lib/*" \
                    launch.ODEToolkit </dev/null >>"$LOG_FILE" 2>&1 &
            )
            ;;
        *)
            zenity --error \
                --title="Engineering Calculators" \
                --text="Unknown calculator ID: $id" \
                2>/dev/null || echo "Unknown calculator ID: $id" >&2
            return 1
            ;;
    esac
}

# Direct CLI mode (e.g. from .desktop right-click actions or terminal)
if [[ $# -gt 0 ]]; then
    for arg in "$@"; do
        launch_app "$arg"
    done
    exit 0
fi

# Interactive Zenity launcher — persists until user clicks Close or presses Esc
if ! command -v zenity >/dev/null 2>&1; then
    echo "ERROR: zenity is not installed." >&2
    exit 1
fi

while true; do
    SELECTION="$(zenity --list --imagelist \
        --title="Engineering Calculators Suite" \
        --window-icon="$ICON_DIR/eng-calc-suite.png" \
        --text="<b>Engineering Java Calculators (16 Tools)</b>\nDouble-click or select (Ctrl+click for multiple) and click <b>Launch</b>. Stays open until you click <b>Close</b>." \
        --ok-label="Launch" \
        --cancel-label="Close" \
        --width=820 --height=680 \
        --multiple \
        --separator="|" \
        --column="" \
        --column="ID" \
        --column="Calculator" \
        --column="Suite" \
        --column="Description" \
        --hide-column=2 \
        --print-column=2 \
        "$MENU_ICON_DIR/calc1-steamj.png"              "steamj"              "Steam/J — Steam & Condenser"        "Calc1" "Steam/water properties & HEI surface condenser (SI & US)" \
        "$MENU_ICON_DIR/calc2-tankcalc.png"            "tankcalc"            "TankCalc — Storage Tank"            "Calc2" "Tank volume, dip tables, surface area, mass & 3D view" \
        "$MENU_ICON_DIR/calc3-mathpad-steam.png"       "mathpad-steam"       "MathPad — Steam & Water"            "Calc3" "Thermodynamic steam & water properties calculator" \
        "$MENU_ICON_DIR/calc3-mathpad-steam-graph.png" "mathpad-steam-graph" "MathPad — Steam Props + Graphs"     "Calc3" "Steam properties with live P-V, P-H, P-T, H-S & T-S plots" \
        "$MENU_ICON_DIR/calc3-mathpad-gas.png"         "mathpad-gas"         "MathPad — Gas Properties"           "Calc3" "Ideal & real gas properties & gas tables" \
        "$MENU_ICON_DIR/calc3-mathpad-mollier.png"     "mathpad-mollier"     "MathPad — Mollier Chart (h-s)"      "Calc3" "Interactive enthalpy-entropy (h-s) steam diagram" \
        "$MENU_ICON_DIR/calc3-mathpad-ts.png"          "mathpad-ts"          "MathPad — T-s Diagram (Steam)"      "Calc3" "Interactive temperature-entropy (T-s) steam diagram" \
        "$MENU_ICON_DIR/calc3-mathpad-charts.png"      "mathpad-charts"      "MathPad — Steam Charts (4-in-1)"    "Calc3" "Interactive H-S, P-H, P-T & T-S steam diagram suite" \
        "$MENU_ICON_DIR/calc3-mathpad-unit.png"        "mathpad-unit"        "MathPad — Unit Converter"           "Calc3" "Engineering & scientific SI / US unit conversions" \
        "$MENU_ICON_DIR/calc3-mathpad-period.png"      "mathpad-period"      "MathPad — Periodic Table"           "Calc3" "Interactive periodic table & atomic property lookup" \
        "$MENU_ICON_DIR/calc3-mathpad-fitting.png"     "mathpad-fitting"     "MathPad — Curve Fitting"            "Calc3" "Polynomial, exponential, Fourier & cubic spline regression" \
        "$MENU_ICON_DIR/calc3-mathpad-plot.png"        "mathpad-plot"        "MathPad — Function Plotter"         "Calc3" "2D mathematical expression & curve plotting" \
        "$MENU_ICON_DIR/calc3-mathpad-matrix.png"      "mathpad-matrix"      "MathPad — Matrix Calculator"        "Calc3" "Matrix algebra, determinant, inverse & linear systems" \
        "$MENU_ICON_DIR/calc3-mathpad-calc.png"        "mathpad-calc"        "MathPad — Scientific Calculator"    "Calc3" "Expression-based engineering scientific calculator" \
        "$MENU_ICON_DIR/calc4-psychrometrics.png"      "psychro"             "GaX Psychrometrics — Moist Air"     "Calc4" "ASHRAE psychrometric properties: DB, WB, DP, RH, W, H, V (SI/IP)" \
        "$MENU_ICON_DIR/calc5-odetoolkit.png"          "odetoolkit"          "ODE Toolkit — Differential Eqns"    "Calc5" "ODE numerical solver, phase portraits & 3D attractors (HMC)" \
        2>/dev/null)"

    EXIT_CODE=$?
    if [[ $EXIT_CODE -ne 0 ]]; then
        exit 0
    fi

    if [[ -n "$SELECTION" ]]; then
        IFS='|' read -r -a CHOSEN_IDS <<< "$SELECTION"
        for id in "${CHOSEN_IDS[@]}"; do
            [[ -n "$id" ]] && launch_app "$id"
        done
    fi
done
