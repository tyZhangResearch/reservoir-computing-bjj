# RCTraining.jl
# Load order: RCConfig.jl → RCWeights.jl → RCCore.jl → RCTraining.jl
# Call warmup from RCWarmup.jl before training.

# ============================================================
# Fit one readout across several data segments
# ============================================================

"""
train(weights, config, data_groups; parameter_groups, initial_state=nothing,
      initial_states=nothing, train_steps=3000, group_train_steps=nothing,
      training_mode=:continuous, keep_states=false)

Use the same fixed W, Win, and B for every segment. The configuration supplies
leaking, square_nodes, and the ridge penalty.

Each element of data_groups is an input-by-time matrix supplied after warmup.
Match each with a vector of fixed controls or a matrix of controls by time step.
For example, use [[-0.072], [-0.03], [0.008]] for three single-parameter groups.
For two controls the first vector could be [-0.072, 1.2].

A segment with n pairs uses columns 1:n as inputs and 2:n+1 as targets.
After 99 warmup updates, columns 100:3100 of the input trajectory supply
3,000 pairs. The first target is column 101. Use group_train_steps to override
the common train_steps value for individual segments.

In :continuous mode, copy initial_state for the first group and carry r across
groups. Replace u with the next group's first observed input. In :independent
mode, copy initial_states[k] for each group. Each supplied state's u must match
the first column of its segment. All input–target pairs stay within one group.

Return Wout, training_final_state, V, and targets. The final r has consumed
the last training input and its matching u holds the last true target. The caller
can use this pair for prediction. Both modes build the joint matrices for the fit.
With keep_states=false the returned V and targets are nothing.
"""
function train(
    weights::RCWeights,
    config::RCConfig,
    data_groups::AbstractVector;
    parameter_groups,
    initial_state = nothing,
    initial_states = nothing,
    train_steps::Integer = 3000,
    group_train_steps = nothing, # Use train_steps unless the caller supplies one length per group.
    training_mode::Symbol = :continuous,
    keep_states::Bool = false,
)
    # Training expects explicit starting states from the caller.
    if training_mode === :continuous
        if initial_state === nothing || initial_states !== nothing
            throw(ArgumentError("Use initial_state alone for continuous training."))
        end
        state = RCState(copy(initial_state.r), copy(initial_state.u))
    elseif training_mode === :independent
        if initial_states === nothing || initial_state !== nothing
            throw(ArgumentError("Use initial_states alone for independent training."))
        end
        state = nothing
    else
        throw(ArgumentError("Set training_mode to :continuous or :independent."))
    end

    if group_train_steps !== nothing
        length(group_train_steps)==length(data_groups) || throw(ArgumentError("Provide one training length per data group."))
        all(n -> n isa Integer && n>0, group_train_steps) || throw(ArgumentError("Training lengths must be positive integers."))
    end

    # Collect each group's matrices for the joint readout fit.
    state_blocks = Matrix{Float64}[]
    target_blocks = Matrix{Float64}[]

    for k in eachindex(data_groups)
        data = data_groups[k]
        parameters = parameter_groups[k]

        # Copy the starting state for this independent segment.
        if training_mode === :independent
            source = initial_states[k]
            state = RCState(copy(source.r), copy(source.u))
        end

        if k == firstindex(data_groups) || training_mode === :independent
            if state.u != view(data, :, 1)
                throw(ArgumentError("The initial input u must match the first column of its training segment."))
            end
        end

        # Form the input–target pairs within this segment.
        n = isnothing(group_train_steps) ? train_steps : group_train_steps[k]
        Uin = data[:, 1:n]
        Utarget = data[:, 2:n+1]

        # Carry r across continuous segments and switch to the new segment's first input.
        # collect_states! processes every column of Uin once, including the first.
        state.u .= Uin[:, 1]
        V_group = collect_states!(
            state,
            weights,
            Uin;
            parameters = parameters,
            leaking = config.leaking,
            square_nodes = config.square_nodes,
        )

        # Pair the final reservoir state with the next observed input.
        state.u .= Utarget[:, end]
        push!(state_blocks, V_group)
        push!(target_blocks, Utarget)
    end

    # Fit one Wout across all groups.
    V = hcat(state_blocks...)
    targets = hcat(target_blocks...)
    Wout = fit_readout(V, targets; ridge = config.ridge)

    training_final_state = RCState(copy(state.r), copy(state.u))

    # Release the full training matrices unless requested.
    if !keep_states
        V = nothing
        targets = nothing
    end

    return (
        Wout = Wout,
        training_final_state = training_final_state,
        V = V,
        targets = targets,
    )
end
