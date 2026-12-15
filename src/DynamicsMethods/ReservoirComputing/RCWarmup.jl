# RCWarmup.jl
# Load order
# RCConfig.jl → RCWeights.jl → RCCore.jl → RCWarmup.jl

# ============================================================
# Return the reservoir state and next input after warmup
# ============================================================

"""
warmup(weights, config, data; parameters, steps=100)

Start r at zero and process the first steps columns of data. Each observed
column counts as one reservoir update, including the initial ODE state when
present. Supply at least steps + 1 columns. Controls can be a fixed vector or a
matrix with one column per warmup update.

Return RCState(r, u) with a copy of data[:, steps+1] as the next input.
With steps=99, prediction starts from sample 100 and its first output corresponds
to sample 101. With steps=0, r stays zero and u holds the first sample.
Warmup leaves the data and model unchanged.
"""
function warmup(
    weights::RCWeights,
    config::RCConfig,
    data::AbstractMatrix;
    parameters,
    steps::Integer = 100,
)
    # Start each warmup with a zero reservoir state.
    state = RCState(config)

    # Process the measured inputs in sequence.
    for t in 1:steps
        step!(
            state,
            weights,
            view(data, :, t);
            parameters = parameters_at(parameters, t),
            leaking = config.leaking,
            square_nodes = config.square_nodes,
        )
    end

    # Keep the following observation as the next input.
    state.u .= data[:, steps + 1]
    return state
end
