# PhaseSpaceDifference.jl

# ============================================================
# 1. Direction of successive displacements
# ============================================================

"""
calculate_angle(points)

Read a 2 × N trajectory with S and θ in rows 1 and 2. Return angle_semi
from atan(Δθ / ΔS) and the quadrant-aware angle from atan(Δθ, ΔS).
Use angle for unwrapping. A zero displacement has no direction and yields NaN.
"""
function calculate_angle(points)
    ΔS = diff(points[1, :])
    Δθ = diff(points[2, :])

    angle_semi = atan.(Δθ ./ ΔS)
    angle = atan.(Δθ, ΔS)

    for i in eachindex(angle)
        if ΔS[i] == 0 && Δθ[i] == 0
            angle_semi[i] = NaN
            angle[i] = NaN
        end
    end

    return angle_semi, angle
end

# ============================================================
# 2. Unwrapped tangent phase
# ============================================================

"""
calculate_angle_turns(points)

Return N - 1 unwrapped tangent angles for a 2 × N trajectory with N ≥ 2.
Compute atan(Δθ, ΔS) and compensate jumps beyond ±π with ∓2π.
Adjacent points must be distinct. Sample finely enough that the true
direction changes by less than π between successive displacements.
"""
function calculate_angle_turns(points)
    ΔS = diff(points[1, :])
    Δθ = diff(points[2, :])

    if any((ΔS .== 0) .& (Δθ .== 0))
        throw(ArgumentError("The tangent phase is undefined at consecutive identical points."))
    end

    raw_angles = atan.(Δθ, ΔS)

    n = length(raw_angles)
    turns = zeros(Int, n)
    angles = zeros(Float64, n)

    angles[1] = raw_angles[1]

    for i in 2:n
        angle_diff = raw_angles[i] - raw_angles[i-1]

        if angle_diff < -π
            turns[i] = turns[i-1] + 1
        elseif angle_diff > π
            turns[i] = turns[i-1] - 1
        else
            turns[i] = turns[i-1]
        end

        angles[i] = raw_angles[i] + turns[i] * 2π
    end

    return angles
end

# ============================================================
# 3. Tangent phase difference between components
# ============================================================

"""
calculate_phase_difference(data, time; rows_a=(1,2), rows_b=(3,4))

Each column of data represents one sample. Each row pair specifies (S, θ).
Return the unwrapped phase_a and phase_b, their signed difference a minus b,
and the right endpoint time of each displacement.

N input samples give N - 1 phase samples. Unwrap the full trajectory before
selecting a time interval to preserve accumulated turns.
"""
function calculate_phase_difference(
    data,
    time;
    rows_a = (1, 2),
    rows_b = (3, 4),
)
    phase_a = calculate_angle_turns(data[collect(rows_a), :])
    phase_b = calculate_angle_turns(data[collect(rows_b), :])

    return (
        time = collect(time[2:end]),
        phase_a = phase_a,
        phase_b = phase_b,
        phase_difference = phase_a .- phase_b,
    )
end
