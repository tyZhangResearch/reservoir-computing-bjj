# OrderParameters.jl

module OrderParameters

using Statistics

# Load the routines for each observable.
include("PhaseSpaceDifference.jl")
include("Eta.jl")
include("OverlapM.jl")
include("DeltaS.jl")

# Tangent phases and their signed difference
export calculate_angle, calculate_angle_turns, calculate_phase_difference

# Phase drift, period, and frequency
export calculate_eta, calculate_period, calculate_phase_order_parameters

# Phase-space overlap and section gap
export calculate_overlap, calculate_delta_s

end
