# OverlapM.jl

# ============================================================
# Phase-space overlap M
# ============================================================

"""
calculate_overlap(x_range, y_range, data1, data2; grid_size=(100,100))

Compare two 2 × N trajectories with x in row 1 and y in row 2. Use the same
sampling interval and sample count. grid_size gives the y count first, then x.

    M = 1 - mean(((n1 - n2) / (n1 + n2))²)

Here n1 and n2 count visits to a bin. Average over bins visited by either
trajectory. Points outside the domain enter the nearest boundary bin, so
choose ranges that cover the trajectories. Two empty inputs give zero.
"""
function calculate_overlap(
    x_range,
    y_range,
    data1,
    data2;
    grid_size = (100, 100),
)::Float64
    x_min, x_max = x_range
    y_min, y_max = y_range

    nx, ny = grid_size
    n1 = zeros(Int, nx, ny)
    n2 = zeros(Int, nx, ny)

    for (data, counts) in ((data1, n1), (data2, n2))
        for (x, y) in zip(data[1, :], data[2, :])
            i = clamp(
                floor(Int, (y-y_min)/(y_max-y_min)*nx) + 1,
                1, nx,
            )
            j = clamp(
                floor(Int, (x-x_min)/(x_max-x_min)*ny) + 1,
                1, ny,
            )

            counts[i, j] += 1
        end
    end

    mask = (n1 .+ n2) .> 0
    C = sum(mask)

    C == 0 && return 0.0

    total = 0.0

    for i in 1:nx, j in 1:ny
        if mask[i, j]
            numerator = n1[i, j] - n2[i, j]
            denominator = n1[i, j] + n2[i, j]
            total += (numerator / denominator)^2
        end
    end

    return 1 - total / C
end
