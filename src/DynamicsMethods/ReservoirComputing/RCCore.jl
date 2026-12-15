# RCCore.jl
# Load order
# RCConfig.jl → RCWeights.jl → RCCore.jl

using LinearAlgebra

# ============================================================
# 1. Reservoir state
# ============================================================

"""
RCState(r, u)

Pair the reservoir state r with the next input u. The reservoir has already
processed the history represented by r. It has yet to consume u.

After warmup on data[:, 1:99], r includes sample 99 and u holds sample 100.
warmup, train, and predict return both fields. The low-level step! and
collect_states! update only r, leaving the caller responsible for u.
"""
mutable struct RCState
    r::Vector{Float64}
    u::Vector{Float64}
end

# Initialize r to zero and supply the next input before prediction.
RCState(config::RCConfig) = RCState(
    zeros(config.res_size),
    zeros(config.in_size),
)

# ============================================================
# 2. Select the controls for a time step
# ============================================================

# A vector supplies the same controls at every step.
parameters_at(parameters::AbstractVector, t) = parameters

# A matrix supplies one column per step.
parameters_at(parameters::AbstractMatrix, t) = view(parameters, :, t)

# ============================================================
# 3. Update the reservoir once
# ============================================================

"""
step!(state, weights, u; parameters, leaking, square_nodes=:odd)

Advance state.r using the explicit input u. Leave state.u unchanged.
Pass the current controls as [u_ab] or [u_ab, u_a].

After the leaky tanh update, square odd nodes (:odd), even nodes (:even),
or no nodes (:none). The next update uses the transformed state.
"""
function step!(
    state::RCState,
    weights::RCWeights,
    u::AbstractVector;
    parameters::AbstractVector,
    leaking,
    square_nodes::Symbol = :odd,
)
    W = weights.W
    Win = weights.Win
    B = weights.B
    r = state.r

    r = (1 - leaking) .* r .+ leaking .* tanh.(W * r .+ Win * u .+ B * parameters)

    # Square the selected nodes. Use :none to keep every node unchanged.
    if square_nodes === :even
        even = 2:2:length(r)
        r[even] = r[even].^2
    elseif square_nodes === :odd
        odd = 1:2:length(r)
        r[odd] = r[odd].^2
    end

    state.r .= r

    return state
end

# ============================================================
# 4. Collect the training states
# ============================================================

"""
collect_states!(state, weights, inputs; parameters, leaking, square_nodes)

Drive the reservoir with measured inputs, one column per sample. Use a fixed
parameter vector or one column of parameters per input. Apply the same node
transformation during warmup, training, and prediction.

Return a matrix V with one row per node. Column t contains the state after
processing inputs[:, t]. The caller supplies the next-step targets.
On return, state.r holds the last collected state and state.u is unchanged.
"""
function collect_states!(
    state::RCState,
    weights::RCWeights,
    inputs::AbstractMatrix;
    parameters,
    leaking,
    square_nodes::Symbol = :odd,
)
    res_size = length(state.r)
    num_steps = size(inputs, 2)

    V = zeros(res_size, num_steps)

    for t in 1:num_steps
        step!(
            state,
            weights,
            view(inputs, :, t);
            parameters = parameters_at(parameters, t),
            leaking = leaking,
            square_nodes = square_nodes,
        )

        V[:, t] = state.r
    end

    return V
end

# ============================================================
# 5. Fit the readout by ridge regression
# ============================================================

"""
fit_readout(V, targets; ridge)

Use QR factorization of an augmented system to minimize

    ||Wout * V - targets||_F² + ridge * ||Wout||_F²

The norm is the Frobenius norm. Columns of V and targets correspond to
the same samples. Return Wout with one row per output and one column per node.
"""
function fit_readout(
    V::AbstractMatrix,
    targets::AbstractMatrix;
    ridge,
)
    n_states = size(V, 1)
    n_targets = size(targets, 1)

    A = [V'; sqrt(ridge) * I(n_states)]
    b = [targets'; zeros(n_states, n_targets)]

    F = qr(A)
    Wt = F \ b

    return Matrix(Wt')
end

# ============================================================
# 6. Closed-loop prediction
# ============================================================

"""
predict(initial_state, weights, Wout; parameters, leaking, square_nodes, steps)

Copy the initial state. At each step, drive the reservoir with the current input,
compute u = Wout * r, and feed that prediction into the next update. The output
and input dimensions must match. Use the training value of square_nodes and
supply a fixed control vector or a matrix with one column per update.

Return predictions and prediction_final_state. Column 1 predicts the sample
after initial_state.u. A run of zero steps produces an empty matrix and leaves
the state unchanged. The last predicted u accompanies the final r and has yet
to drive the reservoir. Pass this pair to the next call and concatenate the
prediction matrices column by column.
"""
function predict(
    initial_state::RCState,
    weights::RCWeights,
    Wout::AbstractMatrix;
    parameters,
    leaking,
    steps::Integer,
    square_nodes::Symbol = :odd,
)
    state = RCState(
        copy(initial_state.r),
        copy(initial_state.u),
    )

    predictions = zeros(size(Wout, 1), steps)

    for t in 1:steps
        step!(
            state,
            weights,
            state.u;
            parameters = parameters_at(parameters, t),
            leaking = leaking,
            square_nodes = square_nodes,
        )

        state.u .= Wout * state.r
        predictions[:, t] = state.u
    end

    return (
        predictions = predictions,
        prediction_final_state = state,
    )
end
