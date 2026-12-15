# PlotPhaseSpace.jl

# ============================================================
# 1. Phase portrait of two components
# ============================================================

"""
plot_phase_space(data; ...)

Return a plot of both components. rows_a and rows_b specify the horizontal
and vertical coordinate rows. For [S_a, θ_a, S_b, θ_b], the defaults (1,2)
and (3,4) put S on the horizontal axis. Use (2,1) and (4,3) to exchange axes.
"""
function plot_phase_space(
    data;
    rows_a = (1, 2),
    rows_b = (3, 4),
    labels = ("component a", "component b"),
    xlabel = "x",
    ylabel = "y",
    max_plot_points = 5000,
    legend_position = :topright,
    size = (700, 500),
    dpi = 200,
)
    indices = _plot_indices(Base.size(data, 2), max_plot_points)

    plt = plot(
        data[rows_a[1], indices],
        data[rows_a[2], indices];
        label = labels[1],
        xlabel = xlabel,
        ylabel = ylabel,
        legend = legend_position,
        size = size,
        dpi = dpi,
    )

    plot!(
        plt,
        data[rows_b[1], indices],
        data[rows_b[2], indices];
        label = labels[2],
    )

    return plt
end

# ============================================================
# 2. Reference and predicted phase portraits
# ============================================================

"""
plot_phase_space_comparison(show, predictions; ...)

Return four panels. The first two compare reference and predicted trajectories
for each component. The last two show both components together, first for the
reference and then for the prediction. Each input has one column per sample.
Trajectory lengths can differ. Use rows_a and rows_b to select coordinates.
"""
function plot_phase_space_comparison(
    show,
    predictions;
    rows_a = (1, 2),
    rows_b = (3, 4),
    xlabel = "x",
    ylabel = "y",
    layout = (2, 2),
    prediction_linestyle = :dash,  # Prediction line style in the comparison panels
    legend_position = :topright,
    max_plot_points = 5000,
    size = (1000, 700),
    dpi = 200,
)
    actual_indices = _plot_indices(
        Base.size(show, 2),
        max_plot_points,
    )

    prediction_indices = _plot_indices(
        Base.size(predictions, 2),
        max_plot_points,
    )

    show1 = plot(
        show[rows_a[1], actual_indices],
        show[rows_a[2], actual_indices];
        label = "actual a",
        title = "Component a",
    )

    plot!(
        show1,
        predictions[rows_a[1], prediction_indices],
        predictions[rows_a[2], prediction_indices];
        label = "predicted a",
        linestyle = prediction_linestyle,
    )

    show2 = plot(
        show[rows_b[1], actual_indices],
        show[rows_b[2], actual_indices];
        label = "actual b",
        title = "Component b",
    )

    plot!(
        show2,
        predictions[rows_b[1], prediction_indices],
        predictions[rows_b[2], prediction_indices];
        label = "predicted b",
        linestyle = prediction_linestyle,
    )

    show3 = plot(
        show[rows_a[1], actual_indices],
        show[rows_a[2], actual_indices];
        label = "actual a",
        title = "Actual",
    )

    plot!(
        show3,
        show[rows_b[1], actual_indices],
        show[rows_b[2], actual_indices];
        label = "actual b",
    )

    show4 = plot(
        predictions[rows_a[1], prediction_indices],
        predictions[rows_a[2], prediction_indices];
        label = "predicted a",
        title = "Predicted",
    )

    plot!(
        show4,
        predictions[rows_b[1], prediction_indices],
        predictions[rows_b[2], prediction_indices];
        label = "predicted b",
    )

    return plot(
        show1,
        show2,
        show3,
        show4;
        xlabel = xlabel,
        ylabel = ylabel,
        layout = layout,
        legend = legend_position,
        size = size,
        dpi = dpi,
    )
end
