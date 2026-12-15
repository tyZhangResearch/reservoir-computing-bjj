# AnalysisLoss.jl

using Statistics

# ============================================================
# 1. Matrix summary
# ============================================================

"""
print_matrix_info(matrix_name, matrix)

Print the dimensions, maximum, and minimum of a matrix.
"""
function print_matrix_info(matrix_name, matrix)
    matrix_size = size(matrix)
    matrix_max = maximum(matrix)
    matrix_min = minimum(matrix)

    println(
        "$matrix_name size: $matrix_size; " *
        "max: $matrix_max; min: $matrix_min."
    )
end

# ============================================================
# 2. Time series errors
# ============================================================

"""
MSELoss(x, y)

Return the mean squared error per variable as a column matrix.
Supply equally sized matrices with variables in rows and aligned times in
columns. The function does not shift the phases.

    MSE_i = mean((x_i - y_i)²)
"""
function MSELoss(x::AbstractMatrix, y::AbstractMatrix)
    return mean((x .- y) .^ 2; dims = 2)
end

"""
MAELoss(x, y)

Return one mean absolute error per variable as a column matrix.
Use equally sized matrices with aligned times in columns.
"""
function MAELoss(x::AbstractMatrix, y::AbstractMatrix)
    return mean(abs.(x .- y); dims=2)
end

"""
RMSELoss(x, y)

Return one root mean squared error per variable as a column matrix.

    RMSE_i = sqrt(MSE_i)
"""
function RMSELoss(x::AbstractMatrix, y::AbstractMatrix)
    return sqrt.(MSELoss(x, y))
end

"""
L2Loss(x, y)

Return the Euclidean distance over time for each variable as a column matrix.

    L2_i = sqrt(sum((x_i - y_i)²))

The distance depends on the number of samples. Use RMSELoss for an error
normalized by sample count.
"""
function L2Loss(x::AbstractMatrix, y::AbstractMatrix)
    return sqrt.(sum((x .- y) .^ 2; dims = 2))
end
