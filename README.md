# Reservoir computing for a two-species bosonic Josephson junction

This repository reproduces the numerical experiments and Figures 1–7 of *Reservoir computing for measure synchronization in a two-species bosonic Josephson junction: critical scaling and phase locking*.

The experiments compare numerical solutions of the ordinary differential equations (ODEs) with closed-loop predictions from a parameter-aware reservoir computer (RC). The repository provides the equations, fitted five-point model, training parameters and scripts needed to generate the data and figures.

## Run the experiments

Use Julia 1.11 and Python 3.12. For the notebook interface, select a Julia kernel. The terminal commands below run from the repository root.

1. Open [Experiment/run_all.ipynb](Experiment/run_all.ipynb).
2. Choose `steps` in the first code cell. Leave `draw = true` to generate the figures.
3. Select **Run All**. The notebook displays progress and saves a log in `data/log/`.

| `steps` | Calculation | Figures |
|---|---|---|
| `"1:6"` (default) | All experiments | 1–7 |
| `"1:5"` | Use the five-point model at $u=1.2$ and analyze its predictions | 1–5 |
| `"6"` | Evaluate a separate model at each of 18 values of $u$ | 6–7 |
| `"plot"` | Read existing results from both sets of experiments | 1–7 |

### Model selection

**To reproduce the paper, leave `use_saved_model = true` in [RC.toml](Experiment/Parameters/RC.toml).** This setting reuses the fitted weights and the state and input from which each prediction starts.

| Value | Steps 1–5 | Step 6 |
|---|---|---|
| `true` (default) | Load [the five-point model](Experiment/Parameters/RC_matrices.jld2) | Load [one model per interaction strength](Experiment/Parameters/RC_series/) |
| `false` | Train using [RC.toml](Experiment/Parameters/RC.toml) | Train using [RC_series.csv](Experiment/Parameters/RC_series.csv) |

**Why can retraining give different results with the same seed?** The seed controls random initialization. Matrix operations during training can round slightly differently across systems. In a closed-loop forecast, each prediction becomes the next input, so these small differences can grow over many steps, especially near a transition. Loading the supplied models avoids variation from retraining, though predictions can still differ slightly across systems.

Both modes compute new predictions. After changing the setting, rerun Step 1 before running Steps 2–5. Step 6 reads the setting independently. Use `steps = "plot"` to draw figures from existing results without running the simulations.

The launcher writes results to `data/` and figures to `PlotResult/pic/`. Running it again overwrites files with the same names.

### Terminal

Run all experiments and generate all figures with

```sh
julia --threads=auto Experiment/run_all.jl
```

To run Step 6 independently without generating figures, use

```sh
julia --threads=auto Experiment/run_all.jl 6 false
```

Step 6 processes up to 18 groups in parallel and writes [three summary tables](data/README.md#step-6-summary-tables) for Figures 6 and 7. Use a smaller thread count, such as `--threads=4`, to reduce peak memory use.

### Dependencies

The launcher activates the Julia environment defined by [Project.toml](Project.toml) and installs missing Julia dependencies. For plotting, it checks the Python interpreter set in the notebook, or looks for the repository's `.venv` and then the system Python. If plotting packages are missing, the launcher installs them in the repository's `.venv`. The first run may require internet access.

## Repository guide

| Directory | Contents |
|---|---|
| [Experiment](Experiment/README.md) | Notebook order, model parameters, sampling windows and scans |
| [src](src/README.md) | Julia implementations of the dynamics, reservoir, observables and analysis |
| [data](data/README.md) | Generated models, measurements and tables |
| [PlotResult](PlotResult/README.md) | Python scripts that prepare tables and save figures to `PlotResult/pic/` |
