# Reservoir computing for a two-species bosonic Josephson junction

This repository reproduces the numerical experiments and Figures 1–7 of *Reservoir computing for measure synchronization in a two-species bosonic Josephson junction: critical scaling and phase locking*.

The experiments compare numerical solutions of the ordinary differential equations (ODEs) with closed-loop predictions from a parameter-aware reservoir computer (RC). The repository provides the equations, fitted models, training parameters and scripts needed to generate the data and figures.

## Reference environment

| Component | Version or setting |
|---|---|
| Platform | Windows 10 (x86-64) |
| Julia | 1.11.5 with OpenBLAS_jll 0.3.27+1 (one BLAS thread) |
| ODE and reservoir computing | DifferentialEquations 8.0.3, StatsBase 0.34.6 |
| Julia data files and plots | JLD2 0.6.2, MAT 0.10.7, JSON 0.21.4, DelimitedFiles 1.9.1, Plots 1.40.20 |
| Python | 3.12.16 |
| Data preparation, fitting and figures | NumPy 2.3.5, SciPy 1.18.1, h5py 3.16.0, Matplotlib 3.11.2 |

Automatic installation follows [Project.toml](Project.toml) and [requirements.txt](PlotResult/requirements.txt) and may select other compatible versions.

## Run the experiments

Select a Julia 1.11.5 kernel for the notebooks. Run the terminal commands below from the repository root.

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

**To reproduce the paper**, keep `use_saved_model = true` in [RC.toml](Experiment/Parameters/RC.toml). **To train from the supplied hyperparameters**, change that line to `use_saved_model = false` before running [run_all.ipynb](Experiment/run_all.ipynb) or the terminal commands below. This switch controls both Step 1 and Step 6.

| `use_saved_model` | Steps 1–5 | Step 6 |
|---|---|---|
| `true` (default) | Load all four weight matrices from [the five-point model](Experiment/Parameters/RC_matrices.jld2) | Restore and verify [18 independent models](Experiment/Parameters/RC_series/), one per interaction strength |
| `false` | Step 1 trains one model at $u=1.2$ using the settings in [RC.toml](Experiment/Parameters/RC.toml). Steps 2–5 use its outputs. | Step 6 trains 18 independent models using the settings in each row of [RC_series.csv](Experiment/Parameters/RC_series.csv). |

With `false`, the code generates ODE trajectories at each model's five training couplings, initializes the reservoir from the specified seed and fits the readout `Wout` before prediction. The hyperparameters stay fixed. Training skips the supplied `.jld2` files in `Experiment/Parameters/` and leaves them unchanged.

Step 4 uses the Step 1 model for the RC critical exponent in Figure 3. Step 6 uses separate models for Figures 6 and 7, including its own model at $u=1.2$.

**What does Step 6 verify?** With `use_saved_model = true`, Julia rebuilds three weight matrices from each model's seed and saved scale. A different random number generator or sampling algorithm could produce different weights for the same seed. Before scanning, Step 6 [checks all 18 models](Experiment/README.md#model-verification) against SHA-256 checksums recorded from the fitted models used for the paper.

A successful check confirms that the four weight matrices and both prediction start vectors match the reference values bit for bit. A mismatch stops Step 6 before the ODE scans and identifies the affected group and array. The check covers the inputs to prediction. Subsequent floating-point calculations can still vary across systems.

**Why can retraining give different results with the same seed?** The seed controls random initialization. Matrix operations during training can round slightly differently across systems. In a closed-loop forecast, each prediction becomes the next input, so these small differences can grow over many steps, especially near a transition. Using the supplied readouts avoids this source of variation.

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
