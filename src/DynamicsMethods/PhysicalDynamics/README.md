# Equations of motion and reference trajectories

[Physics.jl](Physics.jl) integrates the equations in [BECs.jl](BECs.jl). The state is `[S_a, θ_a, S_b, θ_b]`, with a population imbalance and a phase for each component. The parameters are `[u_ab, u]`. Both components have interaction strength $u$ and unit tunneling amplitude.

## Generate a trajectory

```julia
include("src/DynamicsMethods/PhysicalDynamics/Physics.jl")
import .Physics

u0 = [0.2, 0.0, 0.4, 0.0]
params = [-0.030, 1.2]
sol = Physics.solve_ode(u0, (0.0, 10.0), params, 0.1; ode_model=Physics.BECs!)
data = Array(sol)
energy_a, energy_b = Physics.calculate_BECs_energy(data; u_a=params[2])
```

The adaptive Vern9 solver uses relative and absolute tolerances of $10^{-14}$. The sampling interval `0.1` controls saved output times. The solver chooses its internal time steps. This example returns 101 columns including the initial condition.

`calculate_BECs_energy` averages each component's bare energy over the supplied columns. The coupling term is excluded. To restrict the averaging window, pass a view of the relevant columns.

## Scan multiple couplings

```julia
grid = [-0.080 1.2; -0.072 1.2; -0.030 1.2; 0.008 1.2; 0.010 1.2]
trajectories = Physics.generate_model_data(
    u0, (0.0, 10.0), grid, 0.1; modlefunc=Physics.BECs!,
)
```

Each row of `grid` is one parameter pair. `trajectories[k]` contains the state matrix for row `k`. The keyword `modlefunc` follows the spelling in the function signature.
