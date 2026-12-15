# Observables

[OrderParameters.jl](OrderParameters.jl) accepts ODE and RC trajectories with rows `[S_a, θ_a, S_b, θ_b]`. Supply the sampling times for the same columns.

## Compute phase and overlap

```julia
include("src/Observable/OrderParameters.jl")
import .OrderParameters

time = collect(0.0:0.02:100.0)
a = time .+ 0.2 .* sin.(0.5 .* time)
b = time
data = permutedims(hcat(0.2 .* cos.(a), 0.2 .* sin.(a),
                        0.4 .* cos.(b), 0.4 .* sin.(b)))

phase = OrderParameters.calculate_phase_difference(data, time)
order = OrderParameters.calculate_phase_order_parameters(
    phase.phase_difference, phase.time; method=:crossings, smoothing_time=0.5,
)
M = OrderParameters.calculate_overlap(
    (-1, 1), (-1, 1), data[1:2, :], data[3:4, :]; grid_size=(50, 50),
)
gap = OrderParameters.calculate_delta_s(data; delta_s_threshold=0.005)
```

This example uses two synthetic orbits. The smoothing window is in time units.

## Interpret the results

- [Phase difference](PhaseSpaceDifference.jl). Each displacement defines a tangent angle. Unwrap both angle series and subtract component b from component a. For $N$ samples, the result has $N-1$ values at `time[2:end]`. Consecutive identical points have no tangent direction.
- [Drift and frequency](Eta.jl). `order.eta` is the absolute final phase difference divided by the elapsed time since `time_origin`. `order.T` is the estimated period, `order.f` is its reciprocal, and `order.omega` is $2π/T$. Check `order.period_details` when a period is uncertain. A small endpoint drift alone does not establish phase locking.
- [Overlap](OverlapM.jl). $M$ compares the two visit counts in each occupied bin. The grid dimensions are ordered as `(ny, nx)`. Samples outside the domain enter the nearest edge bin.
- [Section gap](DeltaS.jl). For the standard row order, keep $|S|<ε$ and $θ≥0$ for each component. The gap is the minimum retained $θ_b$ minus the maximum retained $θ_a$, clipped at zero. An empty section gives `NaN`. Swapping the rows within both pairs measures a gap in $S$ near $θ=0$.

The [physics module](../DynamicsMethods/PhysicalDynamics/README.md) computes the two mean energies.
