# RCWeights.jl
# Load order
# RCConfig.jl → RCWeights.jl

using Random
using LinearAlgebra
using StatsBase: sample

# ============================================================
# 1. Fixed weight matrices
# ============================================================

"""
RCWeights(W, Win, B)

Store the recurrent matrix W (res_size × res_size), input matrix Win
(res_size × in_size), and control matrix B (res_size × parameter_dim).
These matrices stay fixed. The model stores the fitted readout Wout separately.
"""
struct RCWeights
    W::Matrix{Float64}
    Win::Matrix{Float64}
    B::Matrix{Float64}
end

# ============================================================
# 2. Dense random input weights
# ============================================================

"""
Draw input weights uniformly from [-scale, scale].
"""
function generate_random_matrix(
    res_size::Int,
    in_size::Int;
    scale = 1.0,
    rng = Random.default_rng(),
)
    Win = (rand(rng, res_size, in_size) .- 0.5) * 2 * scale
    return Win
end

# ============================================================
# 3. Block input weights
# ============================================================

"""
Assign a separate block of reservoir nodes to each input.
When in_size does not divide res_size, the remaining nodes at the end have
zero direct input weights.
"""
function generate_block_matrix(
    res_size::Int,
    in_size::Int;
    scale = 1.0,
    rng = Random.default_rng(),
)
    q = div(res_size, in_size)
    Win = zeros(Float64, res_size, in_size)

    for i in 1:in_size
        rows = ((i - 1) * q + 1):(i * q)
        Win[rows, i] = (rand(rng, q) .- 0.5) * 2 * scale
    end

    return Win
end

# ============================================================
# 4. Random recurrent weights
# ============================================================

"""
Choose ceil(n² * p) distinct entries and draw their weights uniformly from
[-scale, scale]. Diagonal entries are allowed. The matrix can be asymmetric.
The implementation stores the result as a dense Matrix even when many entries are zero.
"""
function generate_sparse_matrix(
    n::Int,
    p::Real;
    scale = 1.0,
    rng = Random.default_rng(),
)
    num_nonzeros = ceil(Int, n * n * p)
    W = zeros(Float64, n, n)

    indices = sample(
        rng,
        1:(n * n),
        num_nonzeros;
        replace = false,
    )

    for idx in indices
        row, col = divrem(idx - 1, n)
        W[row + 1, col + 1] = (rand(rng) - 0.5) * 2 * scale
    end

    return W
end

# ============================================================
# 5. Control weights
# ============================================================

"""
Generate the control matrix B. A scalar bias_scaling applies to every column.
A vector provides one scale per column in parameter order. With [Uab, U],
column 1 multiplies Uab and column 2 multiplies U.
"""
function generate_parameter_matrix(
    res_size::Int,
    parameter_dim::Int;
    bias_scaling = 1.0,
    rng = Random.default_rng(),
)
    B = (rand(rng, res_size, parameter_dim) .- 0.5) * 2

    if bias_scaling isa Number
        B .*= bias_scaling
    else
        B .*= reshape(bias_scaling, 1, parameter_dim)
    end

    return B
end

# ============================================================
# 6. Initialize all fixed weights
# ============================================================

"""
Initialize Win, W, and B in that order using one generator, by default
Random.default_rng(). The default input and control weights are uniform.
The recurrent matrix has the prescribed connection fraction.

Custom generators must support these calls.

    generate_input(res_size, in_size; scale, rng)
    generate_hidden(res_size, p; scale, rng)

Use generate_block_matrix for block input connections. The recurrent matrix
must have a nonzero spectral radius. Scale it by res_radius / maximum(abs.(eigvals(W))).
"""
function initialize_weights(
    config::RCConfig;
    rng = Random.default_rng(),
    generate_input = generate_random_matrix,
    generate_hidden = generate_sparse_matrix,
)
    # Physical input weights
    Win = generate_input(
        config.res_size,
        config.in_size;
        scale = config.in_scale,
        rng = rng,
    )

    # Recurrent weights
    W = generate_hidden(
        config.res_size,
        config.p;
        scale = 1.0,
        rng = rng,
    )

    # Rescale W to the target spectral radius.
    current_radius = maximum(abs.(eigvals(W)))
    W .= W * (config.res_radius / current_radius)

    # Control weights
    B = generate_parameter_matrix(
        config.res_size,
        config.parameter_dim;
        bias_scaling = config.bias_scaling,
        rng = rng,
    )

    return RCWeights(W, Win, B)
end
