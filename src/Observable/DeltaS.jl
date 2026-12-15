# DeltaS.jl

# ============================================================
# Phase-space section gap ΔS
# ============================================================

"""
calculate_delta_s(show_p; delta_s_threshold=0.005)

For each component, keep samples whose first coordinate has absolute value
below the threshold and whose second coordinate is nonnegative. Subtract the
largest retained coordinate of component a from the smallest of component b.

Return zero for a negative gap and NaN if either selection is empty.
Rows [S_a, θ_a, S_b, θ_b] yield a θ gap near S = 0. Swapping the two rows
within each component yields an S gap near θ = 0.
"""
function calculate_delta_s(show_p; delta_s_threshold = 0.005)
    values_a = Float64[]
    values_b = Float64[]

    for i in axes(show_p, 2)
        if abs(show_p[1, i]) < delta_s_threshold &&
           show_p[2, i] >= 0
            push!(values_a, show_p[2, i])
        end

        if abs(show_p[3, i]) < delta_s_threshold &&
           show_p[4, i] >= 0
            push!(values_b, show_p[4, i])
        end
    end

    if isempty(values_a) || isempty(values_b)
        return NaN
    end

    return max(0.0, minimum(values_b) - maximum(values_a))
end
