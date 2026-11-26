# ODE Toolkit — Usage Manual

Harvey Mudd College ODE Toolkit (Phase 7, 2013) · Java GUI application · GPL-3.0

**Official site:** <https://odetoolkit.hmc.edu> · **Docs hub:** <https://odetoolkit.hmc.edu/documentation.html>

---

## Contents

1. [What is ODE Toolkit](#1-what-is-ode-toolkit)
2. [Installation on this machine](#2-installation-on-this-machine)
3. [First launch & UI tour](#3-first-launch--ui-tour)
4. [Writing ODEs — syntax rules](#4-writing-odes--syntax-rules)
5. [Operators](#5-operators)
6. [Built-in functions](#6-built-in-functions)
7. [Piecewise functions](#7-piecewise-functions)
8. [User-defined functions](#8-user-defined-functions)
9. [Solving: forward, backward, extending](#9-solving-forward-backward-extending)
10. [Initial conditions](#10-initial-conditions)
11. [Solvers & solver options](#11-solvers--solver-options)
12. [Plots: 2D, multi-graph, phase plots, 3D](#12-plots-2d-multi-graph-phase-plots-3d)
13. [Direction fields](#13-direction-fields)
14. [Equilibrium points](#14-equilibrium-points)
15. [The Data tab](#15-the-data-tab)
16. [Saving & opening workspaces (.ode files)](#16-saving--opening-workspaces-ode-files)
17. [Launcher extras: opening examples & .ode files from the command line](#17-launcher-extras-opening-examples--ode-files-from-the-command-line)
18. [Bundled examples library](#18-bundled-examples-library)
19. [Troubleshooting](#19-troubleshooting)

---

## 1. What is ODE Toolkit

ODE Toolkit is a Java program for **calculating, visualizing, and exploring solutions to ordinary differential equations (ODEs)**. It:

- solves systems of **first-order ODEs in normal form** (`x' = f(t, x, y, …)`),
- supports up to 3 state variables, with **2D plots, multi-graphs, phase plots, and 3D plots**,
- offers **direction fields**, **equilibrium-point finding**, and **orbital plotting**,
- ships with three solvers: **Runge-Kutta-Fehlberg 4/5 (RKF45)**, **Rosenbrock (stiff)**, and **Euler (demo only)**,
- saves entire workspaces — equations, solver settings, plot states, data — into `.ode` XML files.

It is a joint student/professor effort at Harvey Mudd College, in its seventh generation, developed in part with support from the NSF (DUE-0717490). The bundled jar is free software under the **GNU GPL v3**.

## 2. Installation on this machine

| Item | Location |
|---|---|
| Application | `~/Binaries/ODEToolkit/ODEToolkit.jar` (~3.1 MB, fat jar; embeds 7 nested library jars) |
| Nested libraries | `~/Binaries/ODEToolkit/lib/` (the 7 jars above, extracted — see below) |
| Launcher | `~/Binaries/ODEToolkit/ODEToolkit.sh` |
| Desktop entry | `~/.local/share/applications/odetoolkit.desktop` (also copied to `~/Binaries/ODEToolkit/odetoolkit.desktop`) |
| Menu icon | `~/.local/share/icons/hicolor/512x512/apps/odetoolkit.png` (from the official logo at `odetoolkit.hmc.edu/images/largelogo.jpg`, also the in-app icon) |
| Example workspaces | `~/Binaries/ODEToolkit/examples/*.ode` (11 files) |
| Full source | `~/Binaries/ODEToolkit/sourcecode.zip` (Eclipse project + GPL license) |

### Why the launcher script? (and why `lib/` exists)

The jar's classes are **Java 6 bytecode** (class-file major version 50), which any modern JVM can execute, so no Java 6 runtime is required. The script exists for two reasons:

**1. The jar-in-jar classpath problem (the important one).** `ODEToolkit.jar` is an Eclipse "fat jar" that keeps its libraries as *nested* jars and relies on the 2005-era `JarRsrcLoader` to put them on the classpath at runtime. That loader does not work on modern JVMs: launching with `java -jar ODEToolkit.jar` shows the splash screen, then aborts at `ui.TabbedOutputPanel` with

```
NoClassDefFoundError: org/jdesktop/layout/GroupLayout$Group
```

(the class is present in `lib/swing-layout-1.0.jar` — the loader simply never exposes it). The launcher avoids the loader entirely by using an **explicit classpath** over the extracted nested jars instead of `java -jar`:

```bash
java -cp ODEToolkit.jar:lib/* launch.ODEToolkit
```

That is exactly what `ODEToolkit.sh` runs. If `lib/` is ever deleted, the script re-extracts the nested jars from the fat jar automatically (via `unzip`, falling back to `python3`'s `zipfile`), so the folder stays self-healing and portable.

**2. JRE selection + heap.** The official docs recommend ≥ 256 MB heap (capped here at 512 MB for the SBC), and the launcher pins a known-good JRE. It auto-detects, in order: `$ODETOOLKIT_JAVA` → a `jre/` bundled in this folder → the **Zulu OpenJDK 17 (aarch64)** already on this machine → `java` on `PATH`:

```
~/Binaries/GeoGebra-Linux-Portable-5-2-857-0/zulu17.52.17-ca-jre17.0.12-linux_aarch64/bin/java
```

> **Historic note:** a JRE 6 for aarch64 was considered but does not exist (Java 6 predates ARM64 Linux support), and it would not have fixed this anyway — the failure was classpath plumbing, not the JVM version.

### Launching

- **Plasma app menu / desktop launcher** → “ODE Toolkit”
- **Terminal:**

```bash
~/Binaries/ODEToolkit/ODEToolkit.sh
```

- **Open a specific workspace** (`.ode` file or URL):

```bash
~/Binaries/ODEToolkit/ODEToolkit.sh -urlpath ~/Binaries/ODEToolkit/examples/LorenzAttractor.ode
~/Binaries/ODEToolkit/ODEToolkit.sh -urlpath /home/ukhan/Binaries/ODEToolkit/examples/Logistic.ode
```

A bare `.ode` filename also works — the script rewrites it into `-urlpath`:

```bash
~/Binaries/ODEToolkit/ODEToolkit.sh examples/Logistic.ode
```

(`-urlpath` accepts a local file path or an `http(s)://` URL; it is optional.)

### Transferring to another machine

The folder is a self-contained kit: `ODEToolkit.jar`, `lib/` (7 extracted nested jars), `ODEToolkit.sh`, `odetoolkit.desktop`, `odetoolkit.png`, `USAGE.md`, and `examples/`. Only the JRE is architecture-specific; the jar, nested `lib/` jars, examples, and docs are platform-independent files.

To move it:
1. Bundle a JRE 11/17 matching the target architecture into a `jre/` subfolder of `ODEToolkit/` — the launcher auto-detects `./jre/bin/java` first. Without a bundled JRE, set `ODETOOLKIT_JAVA=/path/to/java` or rely on a compatible `java` on `PATH`.
2. Carry `lib/` along, or simply let the launcher re-create it on first run (it re-extracts the nested jars if `lib/` is absent).
3. If the folder lands at a different path, update the `Exec=`, `Path=`, and `Icon=` lines in `odetoolkit.desktop`.
4. Copy `odetoolkit.desktop` to `~/.local/share/applications/` for the app menu, or just run `ODEToolkit.sh` from a terminal/shortcut.

## 3. First launch & UI tour

On startup a **splash screen** appears for ~3 s, then the main window (if it is hidden, it sits on the task bar/dock — click it there).

Layout of the main window:

```
+--------------------------------------------------------------+
| Menu bar: File | Edit | Graph Options | Solver Options | ... |
+----------------+---------------------------------------------+
|  Define ODE     |  [graph area: 2D plot / multi-graph /      |
|  [text box]     |   phase plot / 3D plot / Data tab]         |
|  [Enter ODE]    |  Tab bar:  x-t | y-t | y-x | Multi-Graph |  |
|  Initial conds: |              3D | Data                     |
|  t: [0] x: [0]  |                                                      |
|  y: [0]         |  [Pick Initial Conditions | Zoom | Pan]  <mouse tools>
|  Solve Span: 10 |  [Clear All]                                |
|  [Solve Fwd][Solve Back]                                       |
+--------------------------------------------------------------+
```

Key controls (as described in the official Tutorial 1):

| Control | Location | What it does |
|---|---|---|
| **Define ODE** text box | left side | Type your system of ODEs + parameters |
| **Enter ODE** button | below text box | Parses the definition; initial-condition boxes then appear |
| **Initial Conditions** | below Enter ODE | Boxes for `t`, and one per state variable |
| **Solve Span** | below ICs | Time interval length for each solve |
| **Solve Forward / Solve Backward** | under Solve Span | Integrate from the left/right end of the current solution |
| **Solver Options** button | lower left | Pick solver (RKF45 / Rosenbrock / Euler) and tune tolerances |
| **Graph Options** button | top of screen | Grid lines, labels, scaling, direction-field on/off |
| **Clear All** | top right | Remove all plotted curves/points |
| Mouse tools | above graph | **Pick Initial Conditions** (default), **Zoom**, **Pan** |

## 4. Writing ODEs — syntax rules

Hard rules (from the official tutorials):

1. **Only first-order systems in normal form.** Every equation has one derivative on the left: `x' = …`. Higher-order ODEs must be converted by introducing new state variables (see §8 example: harmonic oscillator).
2. **`t` is always the independent variable** — never define it.
3. **One ODE per line**, or separate equations with `;`.
4. **No implicit multiplication**: write `2*t`, never `2t`.
5. **No uppercase letters as state variables/parameters.**
6. **Parameters must be defined on their own line**: `a = 5`.
7. **Comments** use `/* … */` inside the Define ODE box.
8. Pasted text may not be recognized — retype it if an error appears.
9. Equation **order does not matter**; spaces around operators are ignored.

Example — Van der Pol oscillator:

```
x' = y
y' = b*(1 - x^2)*y - x + a*cos(c*t)
a = 0; b = .2; c = 2
```

Convert a second-order ODE `x'' + ω²x = 0` into:

```
v' = -omega^2*x
x' = v
omega = pi
```

## 5. Operators

| Operator | Meaning |
|---|---|
| `+` `-` | addition, subtraction |
| `*` `/` | multiplication, division |
| `^` | exponentiation |
| `%` | modulus (remainder) |
| `&&` `\|\|` | boolean AND / OR |
| `==` `!=` | equals / not equals |
| `>` `>=` `<` `<=` | comparisons |

## 6. Built-in functions

**Trigonometric** (radians): `sin` `cos` `tan` `cot` `asin` `acos` `atan`

**Hyperbolic**: `sinh` `cosh` `tanh` `asinh` `acosh` `atanh`

**Exponential / log / misc**:

| Function | Meaning |
|---|---|
| `exp(x)` | e^x |
| `ln(x)` | natural log |
| `log(x)` | base-10 log |
| `pow(x,y)` | x^y |
| `sqrt(x)` | square root |
| `abs(x)` | absolute value |
| `fact(x)` / `factorial(x)` | factorial of ⌊x⌋ |
| `ceil(x)` / `floor(x)` | ceiling / floor |
| `sign(x)` | sign |
| `sinc(x)` | sin(x)/x |
| `heaviside(x)` | Heaviside step |
| `min(…)` / `max(…)` | min / max over arguments |

**Engineering (signal) functions** (the built `SquareWave.ode` example uses `sqw`):

| Function | Meaning |
|---|---|
| `sqp(t, l)` | square **pulse** of length *l* at time *t* |
| `sqw(t, d, p)` | square wave, period *p*, duty cycle *d*% |
| `swp(t, l)` | sawtooth **pulse** of length *l* at *t* |
| `sww(t, d, p)` | sawtooth wave, duty *d*%, period *p* |
| `trp(t, l)` | triangle **pulse** of length *l* at *t* |
| `trw(t, d, p)` | triangle wave, duty *d*%, period *p* |
| `stair(t, l)` | stair function at *t* with length *l* |
| `step(t)` | unit step: 0 if t<0, else 1 |
| `data(t)` | interpolate from tabulated data |

Constants: `pi`, `e` are available.

## 7. Piecewise functions

Maple-style `piecewise` keyword: an alternating sequence of **conditions** (boolean expressions) and **values**, plus an optional final value. The first true condition wins; if none is true, the optional final value is used, otherwise 0.

```
f(t) = piecewise(t < 0, -1, t < 1, 1, 0)
```

A practical example from Tutorial 5 (drug-pulse model):

```
x' = -5.6*x + 48*pulsep(t, 1/48, 1/2)
y' = 5.6*x - 0.7*y
pulsep(t, w, p) = piecewise(t % p < w, 1)
```

## 8. User-defined functions

Define with `name(args) = expression`, then use it anywhere on the RHS. Arguments are **local** — a function argument named `x` shadows the state variable `x` inside that function only.

```
x' = f(x, y)
y' = f(y, -x)
f(w, z) = -w + 10*z
```

Functions may call each other and use parameters:

```
x' = f(x, y)
y' = f(y, -x)
f(w, z) = a*w + g(z)
g(u) = b*u
a = -1; b = 10
```

## 9. Solving: forward, backward, extending

- **Solve Forward** integrates from the current start time to `start + Solve Span`.
- **Solve Backward** integrates to `start − Solve Span`.
- Clicking **Solve Forward again** extends the curve forward from its right end by another Solve Span; backward works symmetrically.
- Auto-scaling does **not** fit the whole curve at once — it deliberately excludes curves that escape to infinity in finite time. Set explicit ranges via right-click on the graph → *Scaling → Set Window Ranges* (or Graph Options → Scaling), uncheck *Enable Auto-Scaling*.

## 10. Initial conditions

Two ways:

1. **Type values** into the boxes under *Enter ODE* (boxes `t:`, `x:`, `y:`, …).
2. **Pick Initial Conditions** tool (the default mouse action): just left-click a point on the graph.
   - Does **not** work on 3D graphs.

## 11. Solvers & solver options

Open **Solver Options** (button, lower left):

### RKF45 — Runge-Kutta-Fehlberg 4th/5th (default)

Adaptive step size; keeps absolute error < **Abs Tol** and fractional error < **Rel Tol** (Press et al., *Numerical Recipes*).

| Option | Meaning |
|---|---|
| Abs Tol / Rel Tol | error targets the step size adapts to |
| Min Step Size | below this, if tolerances still fail → solver error |
| Max Step Size | upper bound — **important for fast transients** (see Tutorial 5: shrink it below the duration of rapid changes, e.g. `0.00005`) |
| Points/Time | how many output points to graph per unit time |

### Rosenbrock (RB) — for stiff systems

Adaptive, semi-implicit, multi-stage; a generalization of RK that handles **stiff** ODEs that RKF45/Euler cannot. Same options as RKF45. The Lorenz example ships with `RB`.

### Euler

First-order, fixed step size — **inaccurate, included for demonstration only**. Its only option is **Points/Time** (step = Solve Span ÷ Points/Time).

## 12. Plots: 2D, multi-graph, phase plots, 3D

The tab bar under the graph changes with the number of state variables:

- **x-t**, **y-t**, … — one variable vs. time
- **y-x** — **phase plot** (state vs. state); for 3 variables also **z-x**, **z-y**
- **Multi-Graph** — several x-t / y-t curves on one graph
- **3D** — three-variable trajectories (drag to rotate; *Scale 3D* / *Label 3D* dialogs)
- **Data** — see §15

Interactions:

- **Zoom tool**: drag a box down-right to zoom in; drag up-left to zoom out (or right-click → *Zoom Box*).
- **Pan tool**: right-click → *Pan*, hold-drag to scroll.
- **Plot orbits**: set the Mouse Action to *Plot Orbits* (or right-click → *Plot Orbits*), click points on a 2D/phase graph — each click solves a new trajectory from there (see Tutorial 6 on the x'=y, y'=−x system).
- **Clear All** removes every curve and point.

## 13. Direction fields

Right-click the graph → **Direction Field** (toggle). **Direction Field Options** opens a dialog with sliders for **Length** and **Density** (update live), a **Color** dropdown, and **Line Type**: `None` (plain segments), `Dots`, or `Arrows`.

## 14. Equilibrium points

For planar autonomous systems: plot a direction field, set Mouse Action (or right-click) to **Find Equilibrium Point**, click anywhere — ODE Toolkit iteratively walks to the nearest equilibrium and marks it as a **blue dot**. Each found equilibrium is listed in the Data tab; one equilibrium per click.

## 15. The Data tab

- Every curve/orbit is numbered sequentially; equilibrium points get their own entries.
- Select a curve to see its **initial conditions**, its **solved data points** in columns, a **Color** dropdown to recolor it, a **Visible** checkbox, **View Solver Parameters** (which solver + tolerances/step limits were used), and **Delete Curve**.
- Selecting an equilibrium point shows its coordinates and a **Delete equilibrium point** button.

## 16. Saving & opening workspaces (.ode files)

- **File → Save / Save As** writes the *entire* workspace (definition, solver settings, every plotted curve and its data, equilibrium points, plot states) as XML with extension `.ode`.
- **File → Open** loads a `.ode`.
- **File → Open From Web…** loads one from a URL (e.g. `http://odetoolkit.hmc.edu/examplelib/Pendulum.ode`).
- The bundled `examples/*.ode` files are saved workspaces: the XML header holds the equation definition + solver parameters, then thousands of `<XMLPoint>` data records of the pre-solved curves — that is why they are large.

## 17. Launcher extras: opening examples & .ode files from the command line

```bash
# plain launch
~/Binaries/ODEToolkit/ODEToolkit.sh

# open an example (either form works)
~/Binaries/ODEToolkit/ODEToolkit.sh -urlpath /home/ukhan/Binaries/ODEToolkit/examples/Pendulum.ode
~/Binaries/ODEToolkit/ODEToolkit.sh examples/Pendulum.ode

# open a remote workspace (from the online example library)
~/Binaries/ODEToolkit/ODEToolkit.sh -urlpath "http://odetoolkit.hmc.edu/examplelib/LorenzAttractor.ode"
```

Underneath, this is `java -Xms128m -Xmx512m -cp ODEToolkit.jar:lib/* launch.ODEToolkit -urlpath <target>`; the script adds the JRE pin, the explicit-classpath fix, and the bare-`.ode` convenience.

## 18. Bundled examples library

Eleven workspaces in `~/Binaries/ODEToolkit/examples/` — use **Library** menu → online library (same set), or open the local copies:

| Example | Definition | Try |
|---|---|---|
| **Logistic** | `n' = r*n*(1 - n/k)` ; `r = 0.1`, `k = 100` | Population growth with carrying capacity |
| **Pendulum** | `x' = y`, `y' = -w^2*sin(x)`, `w = 1` | Small/large-angle oscillator |
| **VanderPolOscillator** | `x' = y`, `y' = b*(1-x^2)*y - x + a*cos(c*t)` ; `a=0, b=.2, c=2` | Non-conservative oscillator; set `a ≠ 0`, vary `b` |
| **Lotka-VolterraCompetition** | Two-species competition (`r1=r2=0.01`, `k1=k2=100`, `a=0.8`) | Coexistence vs. exclusion |
| **PredatorPreywithSatiation** | Holling-type functional response; `a=.5 b=1 c=.3 d=1 e=1 f=1 k=.3` | Bounded predator–prey |
| **HarvestedPredatorPrey** | Classic Lotka–Volterra with constant harvest `H = 7/5` | Overfishing collapse |
| **LorenzAttractor** | `x' = -10x + 10y`, `y' = 25x - y - xz`, `z' = -8/3 z + xy` (RB solver) | Chaos; stable below r≈24.28, never-crossing trajectories above |
| **SquareWave** | `y' = -y + f(t)`, `f(t) = sqw(t, 50, 25)` | System driven by a square wave |
| **Heart** | `x' = y`, `y' = -36x + 3*sin(4t)` | Parametric heart curve |
| **PainleveTranscendent** | `x' = y`, `y' = x^2 - t` | Poincaré–Lindelöf phenomenon |
| **FiniteMaximalSolution** | `y' = -t^2/((y+2)(y-3))` | Solution blows up in finite time |

(Also available online: <https://odetoolkit.hmc.edu/library.html>; the whole library is a downloadable zip from that page.)

## 19. Troubleshooting

| Symptom | Fix |
|---|---|
| Splash shows but no main window | The window is on the task bar / Plasma dock — click it there |
| Freezes after the splash | Kill all `java` ODEToolkit processes and relaunch; on a memory-constrained SBC relaunch via the `.sh` (heap is capped at 512 MB) |
| Freezes after running a while | OS memory limit hit — the launcher’s `-Xmx512m` covers the official “≥ 256 MB” recommendation; close other apps or raise `-Xmx` (2.0 GiB swap exists) |
| Launch fails (splash, then `NoClassDefFoundError: …GroupLayout$Group`) | This is the jar-in-jar classpath problem, **not** a JVM issue — launch via `ODEToolkit.sh` (explicit `-cp`, uses `lib/`), never `java -jar`. If `lib/` is missing, the script re-extracts it; if it cannot, run `unzip -o -j ODEToolkit.jar '*.jar' -d lib` |
| “Unsupported class file” version errors | Only relevant if a JVM rejects the bytecode — the jar is Java 6, so any modern JVM accepts it; `ODEToolkit.sh` pins Zulu 17 as a known-good JRE |
| Wrong/missing numbers after a sharp driving pulse | Lower **Max Step Size** below the transient’s duration (Tutorial 5: `0.00005` for the pulse example) |
| Stiff system (e.g. Lorenz) | Use the **Rosenbrock** solver instead of RKF45 |
| Syntax error on entry | Check: normal form only, one ODE per line/`;`, explicit `*`, no uppercase, parameter defined on its own line, no bad paste |
| .ode file too big / bloated | It stores every solved data point; *Clear All* then re-solve, or re-save from a fresh workspace |

### Official references

- Tutorials 1–6: <https://odetoolkit.hmc.edu/docs/tutorial1/index.html> … `tutorial6`
- Operators: <https://odetoolkit.hmc.edu/docs/operators.html> · Functions: <https://odetoolkit.hmc.edu/docs/functions.html>
- Solvers: <https://odetoolkit.hmc.edu/docs/solvers.html> · Running the toolkit: <https://odetoolkit.hmc.edu/docs/runningtoolkit.html>
- Troubleshooting: <https://odetoolkit.hmc.edu/docs/troubleshooting.html> · Examples guide: <https://odetoolkit.hmc.edu/docs/librarydownload.html>
- Javadoc: <https://odetoolkit.hmc.edu/javadoc-1.4/index.html> · History: <https://odetoolkit.hmc.edu/history.html>
