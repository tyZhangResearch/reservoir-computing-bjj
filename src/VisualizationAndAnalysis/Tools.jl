# Tools.jl
# Load Physics and OrderParameters in the same parent module first.

module Tools

# ============================================================
# 1. Import trajectory generation and tangent angle functions
# ============================================================

using Plots

using ..Physics: generate_model_data
using ..OrderParameters: calculate_angle

# ============================================================
# 2. Shared plotting indices
# ============================================================

"""
_plot_indices(n, max_plot_points)

Return approximately uniform indices for a series of length n.
Set max_plot_points to a positive integer to cap the displayed sample count,
or use nothing to show every point. Subsampling can hide narrow peaks.
Zoom in or remove the limit to inspect fine details.
"""
function _plot_indices(n, max_plot_points)
    if max_plot_points === nothing || n <= max_plot_points
        return collect(1:n)
    end

    return unique(round.(
        Int,
        range(1, n, length = max_plot_points),
    ))
end

# ============================================================
# 3. Load the components in dependency order
# ============================================================

include("AnalysisData.jl")
include("ParamAssmbal.jl")
include("AnalysisLoss.jl")
include("AnalysisScrutiny.jl")
include("PlotPhaseSpace.jl")
include("PlotTimeSeries.jl")
include("PlotEnergy.jl")
include("PlotOrderParameters.jl")
include("PlotScrutiny.jl")

# plot_local_trajectories in PlotScrutiny.jl
# uses extract_points from AnalysisScrutiny.jl.

# ============================================================
# 4. Data and error analysis
# ============================================================

export find_matching_columns
export print_matrix_info
export prepare_reference_data

export MSELoss
export MAELoss
export RMSELoss
export L2Loss

# ============================================================
# 5. Parameter grids and local trajectory analysis
# ============================================================

export define_param_grid
export define_nonuniform_param_grid

export find_indices_with_offset
export calculate_index_ranges
export extract_points
export analyze_data

# ============================================================
# 6. Plotting
# ============================================================

export plot_time_series
export plot_time_series_comparison
export plot_phase_space
export plot_phase_space_comparison
export plot_mean_energy_comparison
export plot_local_trajectories
export plot_order_parameters

# Keep _plot_indices private to this module.

end # module Tools
