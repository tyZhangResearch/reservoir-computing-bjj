# PlotOrderParameters.jl

# ============================================================
# Order parameter curves
# ============================================================

"""
plot_order_parameters(parameter_values, values; ...)

Plot a vector or a matrix with one row per parameter value and one column
per curve. Supply one label per curve. Lines follow input order and break
at NaN values. Sort the parameters first if needed.
"""
function plot_order_parameters(
    parameter_values,
    values;
    labels = ["value$i" for i in 1:Base.size(values, 2)],
    xlabel = "parameter",
    ylabel = "order parameter",
    max_plot_points = 5000,
    legend_position = :topright,
    size = (900, 600),
    dpi = 200,
)
    indices = _plot_indices(length(parameter_values), max_plot_points)

    matrix = values isa AbstractVector ?
             reshape(values, :, 1) : values

    return plot(
        parameter_values[indices],
        matrix[indices, :];
        label = reshape(collect(labels), 1, :),
        xlabel = xlabel,
        ylabel = ylabel,
        legend = legend_position,
        size = size,
        dpi = dpi,
    )
end
