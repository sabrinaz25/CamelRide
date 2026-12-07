# Installing CamelRide

These steps take you from a clean machine to a running game. Run every command in a terminal.

## Supported platforms

| Platform | Status |
|---|---|
| macOS | Tested on macOS 26.6 (Tahoe), see below |
| Linux (Ubuntu / Debian) | Supported; package names are below |
| Windows | Use WSL2 (Ubuntu) with WSLg for the game window, then follow the Linux steps. WSLg needs Windows 11, or Windows 10 with an up-to-date WSL (`wsl --update` in PowerShell). |

**OCaml version:** these instructions install and were tested with OCaml 5.3.0. Dune 3.24 or newer is required.

## Tested setup

These instructions were followed from start to finish on a fresh copy of the code and a fresh opam switch by:

- **Tester:** Suhani Aggarwal (not the author of these instructions)
- **Operating system:** macOS 26.6 (Tahoe)
- **OCaml version:** 5.3.0
- **Dune version:** 3.24.2
- **Date:** December 6, 2026

The project uses:
- OCaml
- Dune 3.24+
- Raylib (graphics and game rendering)
- OUnit2 (automated testing)
- Unix (executable support)

Step 2 installs opam and git. On macOS, you also need [Homebrew](https://brew.sh) installed first.

## 1. Get the code

Unzip the submitted ZIP file, or clone the repository:

```sh
git clone https://github.com/sabrinaz25/CamelRide.git
```

Then move into the project folder (the one containing `dune-project`):

```sh
cd CamelRide
```

All of the game's images are included in the `assets/` folder, so there is nothing else to download.

## 2. Install system dependencies

Raylib requires graphics libraries and a C compiler to build its native components.

**macOS** (with [Homebrew](https://brew.sh)):

```sh
xcode-select --install
brew install opam git pkg-config
```

**Ubuntu / Debian / WSL2:**

```sh
sudo apt update
sudo apt install -y build-essential pkg-config opam git \
  libx11-dev libxrandr-dev libxi-dev libxcursor-dev \
  libxinerama-dev libgl1-mesa-dev
```

These packages provide the compiler, opam, graphics headers, and supporting libraries needed by Raylib.

## 3. Set up opam and create a fresh switch

If you have never used opam on this machine, initialize it first (skip this if `opam switch list` already works):

```sh
opam init -y
eval $(opam env)
```

Then create a separate switch for this project, which keeps its packages apart from your other OCaml work:

```sh
opam switch create camelride 5.3.0
eval $(opam env --switch=camelride --set-switch)
```

Check that it worked:

```sh
ocaml -version
```

It should print:

```text
The OCaml toplevel, version 5.3.0
```

Every time you open a new terminal, run:

```sh
eval $(opam env --switch=camelride --set-switch)
```

This activates the project's OCaml environment.

## 4. Install the OCaml packages

First, install Dune:

```sh
opam install dune -y
```

Then, from the `CamelRide` folder, install the project dependencies:

```sh
opam install . --deps-only --with-test -y
```

This reads `camelride.opam` and installs the dependencies specified by the project, including:

- `raylib` — graphics and rendering
- `ounit2` — automated testing
- Dune and other required OCaml packages

Raylib also installs its required OCaml bindings and supporting dependencies.

The first installation may take several minutes.

## 5. Build

From the repository root, run:

```sh
dune build
```

This compiles the CamelRide library and the game executable.

The executable is defined in `bin/dune` and is named `camelride`.

No output means the build completed successfully.

## 6. Run the tests

Run the complete test suite:

```sh
dune runtest
```

This runs the nine OUnit2 test suites:

- `test_camelride`
- `test_world`
- `test_obstacles`
- `test_player`
- `test_collision`
- `test_game`
- `test_coins`
- `test_hump`
- `test_leaderboard`

You should see output indicating that the tests completed successfully. The exact number of tests and runtime may change as the project evolves.

## 7. Which directory to run from

**Always run commands from the repository root** (the `CamelRide` folder containing `dune-project`).

The game loads its image assets using paths relative to the current working directory:

```text
assets/
```

The leaderboard is also saved as:

```text
leaderboard.csv
```

Running the game from another directory may cause the image assets to fail to load or the leaderboard to be saved in an unexpected location.

## 8. To Try It

Start the game:

```sh
dune exec camelride
```

This launches the CamelRide graphical window.

You should see the start screen with the CamelRide title and instructions.

**Game controls:**

| Key | Action |
|---|---|
| `S` | Start the game |
| `Space` | Hold to fly upward |
| `R` | Restart after game over |
| `Q` | Quit the game |

Once you press `S`, the camel begins moving through the scrolling environment.

Hold the space bar to activate the jetpack and fly upward. Avoid obstacles, collect coins, and collect the letters H-U-M-P to activate the HUMP suit.

Your score is calculated from the distance traveled and coins collected.

When the game ends, a leaderboard displays the top five runs, including their scores and dates. Your scores are automatically saved to `leaderboard.csv` in the repository root.

Close the game by pressing `Q` or closing the game window.

## Troubleshooting

| Problem | Fix |
|---|---|
| `Library "raylib" not found` / `Unbound module Raylib` | Make sure the CamelRide opam switch is active. Run `eval $(opam env --switch=camelride --set-switch)` and repeat the build. |
| `Library "ounit2" not found` | Run `opam install . --deps-only --with-test -y` again. |
| `The current project requires Dune 3.24 or later` | Run `opam install dune -y` and verify the active Dune version with `dune --version`. |
| Raylib installation fails during compilation | Check that the system dependencies in step 2 are installed, then retry `opam install . --deps-only --with-test -y`. |
| Game window does not open on WSL2 | Make sure WSLg or another supported graphical display environment is available. |
| `Failed to load texture` or missing image errors | Make sure you are running `dune exec camelride` from the repository root and that the `assets/` folder is present. |
| Leaderboard does not persist | Make sure the game has permission to write `leaderboard.csv` in the repository root. |

