# ISCAS'85 circuit explorer

The public ISCAS'85 combinational benchmarks, opened in the [Gephi](https://gephi.org) desktop window. The project repository is [hosein135/local_gephi](https://github.com/hosein135/local_gephi). The layout follows `../neo4j`: a Nix flake pinned with tack, and a database built from a published dataset. Gephi shows the graph.

Gephi is **`pkgs.gephi`** from NixOS 25.05 (Gephi 0.10.1). There is no Postgres and no Neo4j service. The database is SQLite. Each circuit is also written as GEXF 1.3, the format Gephi 0.10 writes and opens.

The eleven netlists are the gate-level suite released by Franc Brglez and Hideo Fujiwara at ISCAS 1985 and reused ever since for test, synthesis, and physical design. They are stored in this repository under `database/iscas85/`. The old TalTech directory `https://www.pld.ttu.ee/~maksim/benchmarks/iscas85/bench/` is not available. What each circuit implements follows Hansen, Yalcin, and Hayes and the [USC SPORT-lab listing](https://sportlab.usc.edu/~msabrishami/benchmarks.html):

| Circuit | What it is |
| --- | --- |
| c17 | 6-NAND smoke test |
| c432 | 27-channel interrupt controller |
| c499 | 32-bit single-error-correcting circuit |
| c880 | 8-bit ALU |
| c1355 | 32-bit single-error-correcting circuit |
| c1908 | 16-bit error detector and corrector |
| c2670 | 12-bit ALU and controller |
| c3540 | 8-bit ALU |
| c5315 | 9-bit ALU |
| c6288 | 16×16 combinational multiplier |
| c7552 | 32-bit adder and magnitude comparator |

Three more databases are small enough to keep next to the bench files, in `database/lite/`. Each one is a `.bench` file, its own SQLite file, and a GEXF file:

| Database | What it is |
| --- | --- |
| half-adder | 1-bit half adder |
| full-adder | 1-bit full adder |
| mux2 | 2-to-1 multiplexer |

## Requirements

Linux, macOS, or WSL. `./run.sh` installs Nix 2.28.5 when `nix` is missing, and reuses a Nix that is already installed. The first build of `pkgs.gephi` compiles Gephi and its Maven dependencies, so it needs several gigabytes free and a while on a cold cache.

Gephi is the desktop program from Nix. `./run.sh` opens a circuit with gates laid out by logic level. The welcome screen and the new-release notice stay closed, and the import confirmation is accepted without a click. The overview draws with a software OpenGL driver, so the graph appears on a virtual machine whose hardware GL never finishes initializing. When `DISPLAY` already connects to an X server, the window appears on that desktop. Otherwise `./run.sh` starts a Nix TigerVNC X server and noVNC, the same display path as `../mmi_cad_dev`, and prints `http://127.0.0.1:6081/vnc.html?autoconnect=1&reconnect=1&resize=remote`. On macOS, start XQuartz so `DISPLAY` is set.

## Quick start

```bash
cd /path/to/gephi
bash run.sh
```

That builds the SQLite database and the GEXF files, then opens `c17` in Gephi.

```bash
bash run.sh c880             # open the 8-bit ALU
bash run.sh --gephi c880     # same
bash run.sh iscas85-catalog  # eleven circuits grouped by block
bash run.sh --prep-only      # Nix env, SQLite, and GEXF only
bash run.sh --vnc            # force TigerVNC + noVNC
bash run.sh --host-x         # require DISPLAY
bash run.sh --force-setup    # refresh the cached Nix env
```

## Manual Nix shell

```bash
nix develop devops --accept-flake-config
gephi-ic-load
gephi-ic-open c17
```

`gephi-ic-open` starts the display, then runs `gephi` on that circuit's `.gexf`. Do not use the operating system's `python`. Use `gephi-ic-load` and `gephi-ic-open` from the Nix shell.
