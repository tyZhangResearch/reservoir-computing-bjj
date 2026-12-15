# AnalysisScrutiny.jl
# Locate threshold events, build local windows, and filter phase-space samples.

# ============================================================
# 1. Find threshold exceedances
# ============================================================

"""
find_indices_with_offset(arr, threshold, offset)

Return indices where arr[i] > threshold. After each match, advance by offset
positions or at least one position. Pass abs.(arr) to detect either sign.
"""
function find_indices_with_offset(arr, threshold, offset)
    indices = Int[]
    i = 1

    while i <= length(arr)
        if arr[i] > threshold
            push!(indices, i)
            i += max(1, offset)
        else
            i += 1
        end
    end

    return indices
end

# ============================================================
# 2. Construct local index windows
# ============================================================

"""
calculate_index_ranges(indices, offset, length_data)

Extend each index by offset positions on both sides and clip the interval to
1:length_data. Return a two-row matrix of lower and upper bounds.
"""
function calculate_index_ranges(indices, offset, length_data)
    bounds_matrix = zeros(Int, 2, length(indices))

    for i in eachindex(indices)
        index = indices[i]

        bounds_matrix[1, i] = max(index - offset, 1)
        bounds_matrix[2, i] = min(index + offset, length_data)
    end

    return bounds_matrix
end

# ============================================================
# 3. Select samples in a phase-space region
# ============================================================

"""
extract_points(matrix, x_range, y_range)

Read a 2 × N matrix with rows x and y. Keep the samples inside the specified
rectangle, including its edges, in chronological order. This operation
selects existing samples without interpolating crossings.
"""
function extract_points(matrix, x_range, y_range)
    x_min, x_max = x_range
    y_min, y_max = y_range

    valid_indices = findall(
        (matrix[1, :] .>= x_min) .&
        (matrix[1, :] .<= x_max) .&
        (matrix[2, :] .>= y_min) .&
        (matrix[2, :] .<= y_max)
    )

    return matrix[:, valid_indices]
end

# ============================================================
# 4. Inspect local changes in tangent angle
# ============================================================

"""
analyze_data(data_dict; show_num=30, skip_offset=10,
             change_threshold=0.4, angle_function=calculate_angle)

Locate positive jumps in the raw tangent angle of a 2 × N trajectory.
change_threshold is in radians. skip_offset controls how far to advance
after a match. show_num sets the number of samples on either side.

The angle function returns (angle_semi, angle). The default comes from
OrderParameters. This routine returns the raw angle, index_ranges, and angle_semi.
The two displacements compared at index i share sample i + 1, which centers
the window. Raw angles may jump across the ±π branch cut. Use these windows
to inspect trajectories, without inferring phase locking from jumps alone.
"""
function analyze_data(
    data_dict;
    show_num = 30,
    skip_offset = 10,
    change_threshold = 0.4,
    angle_function = calculate_angle,
)
    angle_semi, angle = angle_function(data_dict)

    # Take first differences of the raw direction angles.
    differences = diff(angle)

    significant_change_indices = find_indices_with_offset(
        differences,
        change_threshold,
        skip_offset,
    )

    # Map each angle change to the shared trajectory sample.
    point_indices = significant_change_indices .+ 1

    index_ranges = calculate_index_ranges(
        point_indices,
        show_num,
        size(data_dict, 2),
    )

    return angle, index_ranges, angle_semi
end
