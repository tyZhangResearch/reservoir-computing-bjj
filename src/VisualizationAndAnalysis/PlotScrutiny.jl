# PlotScrutiny.jl

# ============================================================
# Overlay local trajectory segments
# ============================================================

"""
plot_local_trajectories(data_dict, index_ranges; ...)

Plot windows from a 2 × N phase-space trajectory. Each column of index_ranges
gives the lower and upper sample indices. Set plot_filtered to retain only
points in the selected rectangle before sampling up to max_plot_points per
segment. Lines may connect retained samples across an excluded interval.
"""
function plot_local_trajectories(
    data_dict,
    index_ranges;
    plot_filtered = false,
    x_range = (-0.002, 0.002),
    y_range = (-0.002, 0.002),
    xlabel = "x",
    ylabel = "y",
    max_plot_points = 5000,
    size = (1000, 600),
    dpi = 200,
)
    plt = plot(
        xlabel = xlabel,
        ylabel = ylabel,
        legend = :outertopright,
        size = size,
        dpi = dpi,
    )

    for i in axes(index_ranges, 2)
        lower_bound = index_ranges[1, i]
        upper_bound = index_ranges[2, i]

        segment = data_dict[:, lower_bound:upper_bound]

        if plot_filtered
            segment = extract_points(segment, x_range, y_range)
        end

        indices = _plot_indices(Base.size(segment, 2), max_plot_points)

        plot!(
            plt,
            segment[1, indices],
            segment[2, indices];
            label = "segment $i",
        )
    end

    return plt
end
