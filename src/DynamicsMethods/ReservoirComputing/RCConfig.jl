# RCConfig.jl
# Reservoir configuration with no dependencies on other project files.

"""
RCConfig(; ...)

Configure network dimensions, initialization, state updates, and readout training.

- res_size counts reservoir nodes. in_size counts physical inputs, four for [S_a, θ_a, S_b, θ_b].
- parameter_dim counts control inputs. Use 1 for [Uab] or 2 for [Uab, U].
  Keep that order during warmup, training, and prediction.
- p selects ceil(res_size² * p) distinct matrix entries without replacement.
- res_radius sets the target spectral radius of W. in_scale sets the input scale of Win.
- bias_scaling sets the scale of B in B * parameters. A scalar applies to all columns.
  A vector gives one scale per parameter in input order.
- leaking controls the state update. ridge regularizes the readout Wout.
- square_nodes selects :odd, :even, or :none after the leaky tanh update.
  Both the recurrence and the readout use the resulting state.

Pass the seed when constructing the model. Set the number of updates separately
for each stage. The configuration stores no weights, state, or physical parameter values.
"""
Base.@kwdef struct RCConfig
    # Network dimensions
    res_size::Int = 800
    in_size::Int = 4
    parameter_dim::Int = 1

    # Weight initialization
    p::Float64 = 1.0
    res_radius::Float64 = 0.18
    in_scale::Float64 = 1.09
    bias_scaling::Union{Float64, Vector{Float64}} = 1.09

    # State updates and readout training
    leaking::Float64 = 1.0
    ridge::Float64 = 1.0e-9
    square_nodes::Symbol = :odd
end
