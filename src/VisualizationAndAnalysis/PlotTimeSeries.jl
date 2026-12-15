# PlotTimeSeries.jl

# ============================================================
# 1. Time series for a single trajectory
# ============================================================

"""
plot_time_series(time, data; ...)

Plot one panel per row of data. Match time to the columns and labels to
the variables. Return the plot.
"""
function plot_time_series(
    time,
    data;
    labels = ["x$i" for i in axes(data, 1)],
    max_plot_points = 5000,
    size = (900, 700),
    dpi = 200,
)
    num_vars = Base.size(data, 1)
    indices = _plot_indices(Base.size(data, 2), max_plot_points)
    plots = []

    for i in 1:num_vars
        panel = plot(
            time[indices],
            data[i, indices];
            label = false,
            xlabel = "t",
            ylabel = labels[i],
        )

        push!(plots, panel)
    end

    return plot(
        plots...;
        layout = (num_vars, 1),
        size = size,
        dpi = dpi,
    )
end

# ============================================================
# 2. Reference and predicted time series
# ============================================================

"""
plot_time_series_comparison(time, show, predictions; ...)

Compare the reference and prediction in one panel per variable. Supply
equally sized matrices with aligned times in columns and one label per row.
The function plots both inputs without shifting time or phase.
"""
function plot_time_series_comparison(
    time,
    show,
    predictions;
    labels = ["x$i" for i in axes(show, 1)],
    prediction_linestyle = :dash,  # Use :solid for a solid prediction line.
    max_plot_points = 5000,
    legend_position = :outertopright,
    size = (900, 700),
    dpi = 200,
)
    num_vars = Base.size(show, 1)
    indices = _plot_indices(Base.size(show, 2), max_plot_points)
    plots = []

    for i in 1:num_vars
        panel = plot(
            time[indices],
            show[i, indices];
            label = "actual",
            xlabel = "t",
            ylabel = labels[i],
            legend = legend_position,
        )

        plot!(
            panel,
            time[indices],
            predictions[i, indices];
            label = "predicted",
            linestyle = prediction_linestyle,
        )

        push!(plots, panel)
    end

    return plot(
        plots...;
        layout = (num_vars, 1),
        size = size,
        dpi = dpi,
    )
end

"""
plot_time_series_comparison(Δt, predict_length, show, predictions; ...)

Construct relative times Δt, 2Δt, ..., predict_length * Δt. Pass an explicit
time vector to the other method when absolute times matter.
"""
function plot_time_series_comparison(
    Δt::Real,
    predict_length::Integer,
    show,
    predictions;
    kwargs...,
)
    time = range(Δt, step = Δt, length = predict_length)

    return plot_time_series_comparison(
        time,
        show,
        predictions;
        kwargs...,
    )
end
