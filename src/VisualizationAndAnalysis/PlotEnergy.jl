# PlotEnergy.jl

# ============================================================
# Mean component energies
# ============================================================

"""
plot_mean_energy_comparison(parameter_values, h1, h2, h1Pred, h2Pred; ...)

Plot the reference energies h1 and h2 alongside the predicted h1Pred and h2Pred.
Supply precomputed values in the same order and length as parameter_values.
Use critical_values to add optional markers.
"""
function plot_mean_energy_comparison(
    parameter_values,
    h1,
    h2,
    h1Pred,
    h2Pred;
    critical_values = Float64[],
    xlabel = "parameter",
    ylabel = "mean energy",
    max_plot_points = 5000,
    legend_position = :outertopright,
    size = (900, 600),
    dpi = 200,
)
    indices = _plot_indices(length(parameter_values), max_plot_points)
    x = parameter_values[indices]

    plt = plot(
        x,
        hcat(h1[indices], h2[indices]);
        label = ["Real H₁" "Real H₂"],
        linewidth = 2,
        color = [:blue :red],
        xlabel = xlabel,
        ylabel = ylabel,
        legend = legend_position,
        size = size,
        dpi = dpi,
    )

    plot!(
        plt,
        x,
        hcat(h1Pred[indices], h2Pred[indices]);
        label = ["Pred H₁" "Pred H₂"],
        linestyle = :dash,
        linewidth = 2,
        color = [:blue :red],
    )

    for value in critical_values
        vline!(
            plt,
            [value];
            linestyle = :dash,
            color = :black,
            label = "parameter=$value",
        )
    end

    return plt
end
