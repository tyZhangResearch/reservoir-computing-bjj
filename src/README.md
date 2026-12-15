# Julia source guide

The [experiment notebooks](../Experiment/README.md) load these modules with `include`. Use the examples in the module guides from the repository root after starting Julia with `julia --project=.` and running `import Pkg` followed by `Pkg.instantiate()`.

| Module | Entry point | Purpose |
|---|---|---|
| [Physics](DynamicsMethods/PhysicalDynamics/README.md) | `DynamicsMethods/PhysicalDynamics/Physics.jl` | Equations of motion, ODE trajectories and component energies |
| [RC](DynamicsMethods/ReservoirComputing/README.md) | `DynamicsMethods/ReservoirComputing/RC.jl` | Reservoir initialization, warmup, training and prediction |
| [OrderParameters](Observable/README.md) | `Observable/OrderParameters.jl` | Overlap, section gap, phase difference, drift and frequency |
| [Tools and SeriesAnalysis](VisualizationAndAnalysis/README.md) | `VisualizationAndAnalysis/Tools.jl` and `SeriesAnalysis.jl` | Diagnostic plots, parameter grids and the Step 6 calculation |

## Shared conventions

- A trajectory has one column per time sample. The four rows are `[S_a, θ_a, S_b, θ_b]`.
- The ODE uses `[u_ab, u]`, where $u$ is the common interaction strength. Each trained reservoir in these experiments receives `[u_ab]` as its control input.
- An ODE trajectory includes the initial condition in column 1. An RC forecast starts with the first new prediction. Align times before comparing columns.
- The experiment notebooks and Julia helpers support diagnostics. The [Python scripts](../PlotResult/README.md) generate the paper figures.
