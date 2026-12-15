# AnalysisData.jl


# ============================================================
# 1. Prepare reference trajectories
# ============================================================

"""
prepare_reference_data(u0, tspan, physical_parameters, Δt;
                       ode_model, first_prediction_index, steps)

Solve the ODE from u0 for the supplied parameter rows and extract the requested
window from the first solution. Return data, time, and the corresponding column indices.
The integration interval must cover all requested samples.

Column 1 holds the initial state. After warmup, the first prediction corresponds
to warmup_steps + 2. After training on one continuous trajectory it corresponds
to warmup_steps + train_steps + 2. For multiple segments or a replaced starting
input, supply the index for the relevant reference trajectory.

Matching time indices alone does not guarantee matching initial states when
warmup and prediction use different physical parameters.
"""
function prepare_reference_data(
    u0,
    tspan,
    physical_parameters,
    Δt;
    ode_model,
    first_prediction_index::Integer,
    steps::Integer,
)
    data_dict = generate_model_data(
        u0, tspan, physical_parameters, Δt;
        modlefunc = ode_model,
    )

    return prepare_reference_data(data_dict;
        first_prediction_index=first_prediction_index, steps=steps)
end

"""
prepare_reference_data(data_dict; group_index=1, first_prediction_index, steps)

Extract data, time, and indices from a saved generate_model_data result.
Use group_index to select the trajectory without solving the ODE again.
"""
function prepare_reference_data(data_dict::AbstractDict;
    group_index::Integer=1, first_prediction_index::Integer, steps::Integer)
    indices = first_prediction_index:(first_prediction_index + steps - 1)

    return (
        data = data_dict[group_index][:, indices],
        time = collect(data_dict["t"][indices]),
        indices = indices,
    )
end

# ============================================================
# 2. Find matching columns
# ============================================================

"""
find_matching_columns(matrix, target)

Return the indices of columns exactly equal to target. Supply one target value
per matrix row. The comparison uses no tolerance.
"""
function find_matching_columns(matrix, target)
    matching_columns = Int[]

    for col in axes(matrix, 2)
        if matrix[:, col] == target
            push!(matching_columns, col)
        end
    end

    return matching_columns
end
