# Analysis and diagnostic plots

[Tools.jl](Tools.jl) provides parameter grids, time alignment, loss functions and diagnostic plots. [SeriesAnalysis.jl](SeriesAnalysis.jl) runs the per-group calculations for Step 6. Both modules import dependencies from their parent module.

## Inspect a reference window

```julia
include("src/DynamicsMethods/PhysicalDynamics/Physics.jl")
include("src/Observable/OrderParameters.jl")
include("src/VisualizationAndAnalysis/Tools.jl")
import .Physics, .Tools

reference = Tools.prepare_reference_data(
    [0.2, 0.0, 0.4, 0.0], (0.0, 10.0), [-0.03 1.2], 0.1;
    ode_model=Physics.BECs!, first_prediction_index=11, steps=50,
)
actual = reference.data
predicted = actual .+ 0.001  # Synthetic offset for this example
mae = Tools.MAELoss(actual, predicted)
mse = Tools.MSELoss(actual, predicted)
figure = Tools.plot_time_series_comparison(
    reference.time, actual, predicted; labels=["S_a", "θ_a", "S_b", "θ_b"],
)
```

Column 1 holds the ODE initial condition. To compare with a prediction made directly after warmup, use `first_prediction_index = warmup_steps + 2`. If you already have a trajectory dictionary, pass it to `Tools.prepare_reference_data` with `group_index`, `first_prediction_index` and `steps`.

## Select parameters and inspect trajectories

- [ParamAssmbal.jl](ParamAssmbal.jl) builds uniform and nonuniform grids. Each row contains one pair `[u_ab, u]`. The nonuniform grid concentrates samples near the upper limit of the first parameter.
- [AnalysisScrutiny.jl](AnalysisScrutiny.jl) locates changes in tangent angles. Wrapped angles can jump at $±π$. Use the [unwrapped phase difference](../Observable/README.md) to inspect phase slips.
- `max_plot_points` limits the displayed samples. Disable the limit with `nothing` when examining narrow features.

## Step 6

The [Step 6 notebook](../../Experiment/step6%20Linear_relationship.ipynb) loads `Physics`, `OrderParameters` and `RC` before `SeriesAnalysis`. It reads the 18 parameter rows, assigns independent groups to Julia threads and writes per-group observables.

`load_model` uses the group seed and saved recurrent scale to reconstruct `Win`, `W` and `B`. It [verifies the weights and prediction state](../../Experiment/README.md#model-verification) before the scans. `ode_scan` refines the ODE transitions. `rc_scan` uses the specified prediction grid. A phase slip occurs when the unwrapped phase difference changes by at least $2π$ from its first value. `fit_line` uses the finite RC boundary pairs. The [plotting scripts](../../PlotResult/README.md) read the saved tables.
