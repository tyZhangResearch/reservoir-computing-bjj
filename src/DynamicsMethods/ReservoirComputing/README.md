# Parameter-aware reservoir computing

[RC.jl](RC.jl) exposes the reservoir model. The readout learns to predict the next physical state from the reservoir state. During a closed-loop forecast the output becomes the next input.

## Train and predict

The following small example illustrates the interface with synthetic data. The paper's five-point model uses [RC.toml](../../../Experiment/Parameters/RC.toml) and the [Step 1 notebook](../../../Experiment/step1%20RC_train.ipynb).

```julia
include("src/DynamicsMethods/ReservoirComputing/RC.jl")
import .RC

model = RC.RCModel(RC.RCConfig(res_size=40); seed=560597)
t = collect(0.0:0.1:20.0)
controls = [[-0.080], [-0.072]]
data = [permutedims(hcat(sin.(t), cos.(t), sin.(t .+ x), cos.(t .+ x)))
        for (x,) in controls]

start = RC.warmup(model, data[1]; parameters=controls[1], steps=20)
segments = [a[:, 21:121] for a in data]
RC.train_out!(model, segments;
    parameter_groups=controls,
    initial_state=start,
    settings=RC.TrainingSettings(train_steps=100, training_mode=:continuous),
)
forecast = RC.predict(model; initial_state=start, parameters=controls[1], steps=50)
```

`forecast.predictions` contains 50 new samples. Reuse `start` to compare forecasts at different couplings. To extend the same forecast, pass `forecast.prediction_final_state` as the next `initial_state`. Concatenate the two prediction matrices without dropping a column.

## Align inputs and targets

Each trajectory has one column per sample. A segment of $n+1$ columns supplies $n$ training pairs. For a warmup of 99 steps followed by 3,000 training pairs, the first group uses the following columns.

| Operation | Columns |
|---|---|
| Update the reservoir during warmup | 1–99 |
| Keep the next input in the warmup state | 100 |
| Training inputs | 100–3099 |
| Training targets | 101–3100 |

An `RCState` keeps the reservoir vector `r` and its next input `u` together. Here `u` denotes a state vector. The control parameter enters separately through `B * parameters`.

- In `:continuous` mode, later groups inherit the previous reservoir vector and use their own first input. The training order matters.
- In `:independent` mode, warm up each group separately and pass the resulting vector as `initial_states`. Both modes fit one shared readout.
- `parameter_dim` counts controls per update. Use a vector for a constant control and a matrix with one column per update for a varying control.
- Set `keep_states=true` in `TrainingSettings` to retain training states and targets for inspection.

## Implementation

| File | Responsibility |
|---|---|
| [RCConfig.jl](RCConfig.jl) | Dimensions, weight scales, leakage, node transformation and ridge penalty |
| [RCWeights.jl](RCWeights.jl) | Initialize recurrent, input and parameter weights |
| [RCCore.jl](RCCore.jl) | Update states, solve the readout and predict |
| [RCWarmup.jl](RCWarmup.jl) | Build a starting state from observed samples |
| [RCTraining.jl](RCTraining.jl) | Collect input–target pairs across groups |
| [RCModel.jl](RCModel.jl) | Model, settings and public methods |
