# RC.jl
# Load this module to access the reservoir implementation.

module RC

# ============================================================
# 1. Load the components in dependency order
# ============================================================

include("RCConfig.jl")
include("RCWeights.jl")
include("RCCore.jl")
include("RCWarmup.jl")
include("RCTraining.jl")
include("RCModel.jl")

# ============================================================
# 2. Model and training interfaces
# ============================================================

export RCConfig, RCModel, RCState
export TrainingSettings, PredictionSettings
export warmup, train_out!, predict

# ============================================================
# 3. Weights and low-level operations
# ============================================================

export RCWeights, initialize_weights
export generate_random_matrix, generate_block_matrix
export generate_sparse_matrix, generate_parameter_matrix
export step!, collect_states!, fit_readout, train

# The internal parameters_at helper handles fixed and time-dependent parameters.

end # module RC

# See README.md for state conventions and examples.
