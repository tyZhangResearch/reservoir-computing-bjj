# ParamAssmbal.jl
# All pairs of parameter values, one pair per row.

# ============================================================
# 1. Uniform parameter grid
# ============================================================

"""
define_param_grid(a_start, a_end, a_length,
                  b_start, b_end, b_length; a_seq, b_seq)

Return all pairs [a, b] as a two-column matrix. The default sequences are
uniform. Supply explicit sequences with a_seq or b_seq to use their values
and lengths. For each a, iterate over all b before moving to the next a.
"""
function define_param_grid(
    a_start,
    a_end,
    a_length,
    b_start,
    b_end,
    b_length;
    a_seq = range(a_start, a_end, length = a_length),
    b_seq = range(b_start, b_end, length = b_length),
)
    grid_a = repeat(collect(a_seq)', length(b_seq), 1)
    grid_b = repeat(collect(b_seq), 1, length(a_seq))

    return hcat(vec(grid_a), vec(grid_b))
end

# ============================================================
# 2. Nonuniform parameter grid
# ============================================================

"""
define_nonuniform_param_grid(a_start, a_end, a_length,
                             b_start, b_end, b_length)

Return all pairs [a, b] as a two-column matrix. Successive intervals in a
halve toward a_end. Use at least two a values. The b grid is uniform.
"""
function define_nonuniform_param_grid(
    a_start,
    a_end,
    a_length,
    b_start,
    b_end,
    b_length,
)
    a_seq = zeros(Float64, a_length)
    a_seq[1] = Float64(a_start)

    total = Float64(a_end) - Float64(a_start)
    r = 0.5
    n = a_length - 1
    d = total * (1 - r) / (1 - r^n)

    for i in 2:a_length
        a_seq[i] = a_seq[i-1] + d
        d /= 2
    end

    a_seq[end] = Float64(a_end)

    b_seq = range(
        Float64(b_start),
        Float64(b_end),
        length = b_length,
    )

    grid_a = repeat(a_seq', b_length, 1)
    grid_b = repeat(b_seq, 1, a_length)

    return hcat(vec(grid_a), vec(grid_b))
end
