# Physics.jl
# Physical model, component energies, and trajectory generation.

module Physics

using DifferentialEquations

include("BECs.jl")

export BECs!
export calculate_BECs_energy
export solve_ode, solutions_model, generate_model_data

# ============================================================
# 1. Integrate a single parameter set
# ============================================================

"""
solve_ode(u0, tspan, p, Δt; ode_model)

Integrate ode_model from u0 over tspan with parameters p using adaptive Vern9.
The saveat setting Δt controls the output sampling interval. The solver chooses
its internal step sizes. The returned solution includes the initial time and state.
"""
function solve_ode(u0, tspan, p, Δt; ode_model)
    prob = ODEProblem(ode_model, u0, tspan, p)

    sol = solve(
        prob,
        Vern9(),
        reltol = 1e-14,
        abstol = 1e-14,
        saveat = Δt,
    )

    return sol
end

# ============================================================
# 2. Integrate multiple parameter sets
# ============================================================

"""
solutions_model(u0, tspan, p_values, Δt; sol_model)

Solve one trajectory per row of p_values using the same initial state, time
span, and output interval. Return the solutions in row order.

For the coupled condensates, the rows give [u_ab, u_a].

    [-0.072  1.2;
     -0.030  1.2;
      0.008  1.2]
"""
function solutions_model(u0, tspan, p_values, Δt; sol_model)
    numRows = size(p_values, 1)

    solutions = [
        solve_ode(
            u0,
            tspan,
            p_values[p, :],
            Δt;
            ode_model = sol_model,
        )
        for p in 1:numRows
    ]

    return solutions
end

# ============================================================
# 3. Assemble the trajectory dictionary
# ============================================================

"""
generate_model_data(u0, tspan, Parameter_values, Δt; modlefunc)

Integrate modlefunc once per row of Parameter_values. Each integer key selects
a state-by-time matrix in parameter order. Column 1 holds u0.
The key "t" holds the first solution's sample times, shared by trajectories
that reach the same final time on the same output grid.
"""
function generate_model_data(u0, tspan, Parameter_values, Δt; modlefunc)
    # Solve all parameter sets.
    solutions = solutions_model(
        u0,
        tspan,
        Parameter_values,
        Δt;
        sol_model = modlefunc,
    )

    # Allocate the result dictionary.
    matrix_dict = Dict{Any,Any}()

    # Process each solution in parameter order.
    for (index, sol) in enumerate(solutions)
        # Stack successive states as columns.
        sol_out = reduce(hcat, sol.u)

        # Store the trajectory under its row index.
        matrix_dict[index] = sol_out
    end

    # Use the first solution's time axis.
    matrix_dict["t"] = solutions[1].t

    return matrix_dict
end

end # module Physics
