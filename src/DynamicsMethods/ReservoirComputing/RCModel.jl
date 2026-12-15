# RCModel.jl
# Load order
# RCConfig.jl → RCWeights.jl → RCCore.jl
# → RCWarmup.jl → RCTraining.jl → RCModel.jl

using Random

# ============================================================
# 1. Training and prediction settings
# ============================================================

"""
TrainingSettings(; train_steps=3000, training_mode=:continuous, keep_states=false)

Each segment needs train_steps + 1 samples to form train_steps input–target pairs.
Prepare the segments and warm up before calling the training function.

In :continuous mode, only the first group uses initial_state. Subsequent groups
inherit r and switch to their own first input. In :independent mode, each group
uses its own initial_states[k]. Set keep_states=true to retain V and targets.
"""
Base.@kwdef struct TrainingSettings
    train_steps::Int = 3000
    training_mode::Symbol = :continuous
    keep_states::Bool = false
end

"""
PredictionSettings(; steps=20_000)

Request steps new predictions after the starting input. Pass initial_state to
predict explicitly. The model supplies leaking and square_nodes.
"""
Base.@kwdef struct PredictionSettings
    steps::Int = 20_000
end

# ============================================================
# 2. Model initialization
# ============================================================

"""
RCModel

Store the configuration, fixed weights (W, Win, B), seed, and most recent fit.
Training sets Wout, training_final_state, training_settings, and parameter_groups.
The optional training_states and training_targets fields hold the full matrices
only when keep_states is true. Unset fields contain nothing.

Warmup and prediction return their own states without replacing the training state.
"""
mutable struct RCModel
    config::RCConfig
    weights::RCWeights
    Wout::Union{Nothing, Matrix{Float64}}
    training_final_state::Union{Nothing, RCState}
    training_settings::Union{Nothing, TrainingSettings}
    parameter_groups::Vector{Union{Vector{Float64}, Matrix{Float64}}}
    training_states::Union{Nothing, Matrix{Float64}}
    training_targets::Union{Nothing, Matrix{Float64}}
    seed::Int
end

"""
RCModel(config; seed=560597, generate_input=generate_random_matrix, generate_hidden=generate_sparse_matrix)

Seed the current default random number generator and initialize Win, W, and B
in this order. Supply alternative input or recurrent weight generators as needed.
Call warmup and train_out! separately.
"""
function RCModel(
    config::RCConfig;
    seed::Integer = 560597,
    generate_input = generate_random_matrix,
    generate_hidden = generate_sparse_matrix,
)
    Random.seed!(seed)
    weights = initialize_weights(
        config;
        generate_input = generate_input,
        generate_hidden = generate_hidden,
    )

    return RCModel(
        config,
        weights,
        nothing,
        nothing,
        nothing,
        Union{Vector{Float64}, Matrix{Float64}}[],
        nothing,
        nothing,
        Int(seed),
    )
end

# ============================================================
# 3. Warm up the reservoir
# ============================================================

"""
warmup(model, data; parameters, steps=100)

Start with a zero reservoir state and process data[:, 1:steps] using the model's
fixed weights. Return a new RCState with data[:, steps+1] as its next input.
The model and its readout remain unchanged.
"""
function warmup(
    model::RCModel,
    data::AbstractMatrix;
    parameters,
    steps::Integer = 100,
)
    return warmup(
        model.weights,
        model.config,
        data;
        parameters = parameters,
        steps = steps,
    )
end

# ============================================================
# 4. Train the model
# ============================================================

"""
train_out!(model, data_groups; parameter_groups, initial_state=nothing,
           initial_states=nothing, settings=TrainingSettings(), group_train_steps=nothing)

Fit one readout across all segments and return the updated model. Each call
replaces the previous fit while retaining W, Win, and B. It also records the
settings, parameter groups, and final training state.

Pass a list of prepared segments even for one group, e.g. [data]. Match each
segment with a control vector or a matrix of controls. A segment with n training
pairs needs at least n + 1 columns. group_train_steps optionally sets n per group.

Use initial_state for :continuous training or initial_states for :independent
training. Each supplied state's u must equal the first column of its segment.
Training copies the states. Run warmup separately and keep its result for reuse.
With keep_states=false the model releases the training matrices after fitting.
"""
function train_out!(
    model::RCModel,
    data_groups::AbstractVector;
    parameter_groups,
    initial_state = nothing,
    initial_states = nothing,
    settings::TrainingSettings = TrainingSettings(),
    group_train_steps = nothing, # Optional training lengths for individual parameter groups
)
    trained = train(
        model.weights,
        model.config,
        data_groups;
        parameter_groups = parameter_groups,
        initial_state = initial_state,
        initial_states = initial_states,
        train_steps = settings.train_steps,
        group_train_steps = group_train_steps,
        training_mode = settings.training_mode,
        keep_states = settings.keep_states,
    )

    model.Wout = trained.Wout
    model.training_final_state = trained.training_final_state
    model.training_settings = settings
    model.parameter_groups = Union{Vector{Float64}, Matrix{Float64}}[
        Float64.(parameters) for parameters in parameter_groups
    ]
    model.training_states = trained.V
    model.training_targets = trained.targets

    return model
end

# ============================================================
# 5. Predict with the trained model
# ============================================================

"""
predict(model; initial_state, parameters, settings=PredictionSettings(), steps=settings.steps)

Run a closed-loop forecast from a supplied warmup, training, or prediction
state. The call preserves the model and starting state. Pass a fixed vector of
controls or one column per step. An explicit steps argument overrides settings.

The output has one column per new prediction. Use prediction_final_state to
continue a forecast and concatenate the two outputs without dropping a column.
"""
function predict(
    model::RCModel;
    initial_state::RCState,
    parameters,
    settings::PredictionSettings = PredictionSettings(),
    steps::Integer = settings.steps,
)
    return predict(
        initial_state,
        model.weights,
        model.Wout;
        parameters = parameters,
        leaking = model.config.leaking,
        steps = steps,
        square_nodes = model.config.square_nodes,
    )
end
