# Eta.jl

# ============================================================
# 1. Phase drift η
# ============================================================

"""
calculate_eta(phase_difference, time; time_origin=0.0)

Compute the finite-time drift from the final unwrapped phase difference.

    η = abs(phase_difference[end]) / (time[end] - time_origin)

The elapsed time must be positive. For a subinterval, retain the accumulated phase and
the time origin of the full trajectory. This endpoint formula uses the final
phase difference directly, without subtracting the initial difference, fitting a
slope, or applying a phase classification threshold.
"""
function calculate_eta(
    phase_difference,
    time;
    time_origin = 0.0,
)
    elapsed_time = time[end] - time_origin

    return abs(phase_difference[end]) / elapsed_time
end

# ============================================================
# 2. Helpers for period estimation
# ============================================================

# Centered moving average for period detection.
# Keep the raw phase difference and η unchanged.
# Use a positive odd window. A window of 1 leaves the data unchanged.
function _op_smooth(values, window)
    radius = div(window, 2)

    return [
        mean(view(
            values,
            max(firstindex(values), i-radius):
            min(lastindex(values), i+radius),
        ))
        for i in eachindex(values)
    ]
end

# Find local maxima and select the midpoint of each flat peak.
function _op_peak_indices(values)
    peaks = Int[]
    i = 2

    while i < length(values)
        if values[i] > values[i-1]
            right = i

            while right < length(values) &&
                  values[right+1] == values[i]
                right += 1
            end

            if right < length(values) &&
               values[right] > values[right+1]
                push!(peaks, div(i + right, 2))
            end

            i = right + 1
        else
            i += 1
        end
    end

    return peaks
end

# ============================================================
# 3. Period T, angular frequency ω, and frequency f of phase-difference oscillations
# ============================================================

# Estimate full cycles from crossings in the same direction. Leave η unchanged.
# Use equally spaced samples and express smoothing_time in the units of time.
function _op_crossing_period(values, time;
    smoothing_time = 20.0, smoothing_passes = 3,
    steady_fraction = 0.2, relative_tolerance = 0.08,
)
    n = length(values)
    dt = time[2] - time[1]
    window = max(1, floor(Int, smoothing_time / dt + 0.5))
    iseven(window) && (window += 1)
    smoothed = Float64.(values)
    for _ in 1:smoothing_passes
        smoothed = _op_smooth(smoothed, window)
    end
    steady_start = clamp(floor(Int, steady_fraction * n) + 1, 1, n)
    center = (minimum(smoothed[steady_start:end]) + maximum(smoothed[steady_start:end])) / 2
    centered = smoothed .- center
    upward = Float64[]
    downward = Float64[]
    last_index = 0
    last_value = 0.0
    for i in eachindex(centered)
        value = centered[i]
        value == 0 && continue
        if last_index != 0 && sign(value) != sign(last_value)
            crossing = if i == last_index + 1
                fraction = abs(last_value) / (abs(last_value) + abs(value))
                time[last_index] + fraction * (time[i] - time[last_index])
            else
                (time[last_index] + time[i]) / 2
            end
            push!(last_value < 0 ? upward : downward, crossing)
        end
        last_index = i
        last_value = value
    end
    # Estimate the center after steady_fraction, then find crossings over the full series.
    intervals = vcat(diff(upward), diff(downward))
    valid = sort(filter(x -> isfinite(x) && x >= 3dt, intervals))
    selected = Float64[]
    if !isempty(valid)
        logs = log.(valid)
        half_width = log1p(relative_tolerance)
        left = 1
        best_left = best_right = best_count = 1
        best_center = logs[1]
        for right in eachindex(logs)
            while logs[right] - logs[left] > 2half_width
                left += 1
            end
            count = right - left + 1
            midpoint = median(view(logs, left:right))
            if count > best_count || (count == best_count && midpoint > best_center)
                best_left, best_right, best_count, best_center = left, right, count, midpoint
            end
        end
        estimate = median(valid[best_left:best_right])
        selected = valid[abs.(logs .- log(estimate)) .<= half_width]
    end
    T = maximum(values) == minimum(values) ? Inf : (isempty(selected) ? NaN : mean(selected))
    return (
        T = T, omega = 2π / T, f = 1 / T,
        periods = intervals, selected_periods = selected,
        upward_crossings = upward, downward_crossings = downward,
        smoothed = smoothed, center = center,
    )
end

"""
calculate_period(phase_difference, time; method=:peaks, ...)

Estimate the mean period T of the signed, unwrapped phase difference at
strictly increasing times. Return T, omega = 2π/T, f = 1/T, and diagnostics.

With :peaks, average the time intervals between retained maxima. Use a positive
odd smooth_window (default 1). Keep peaks at or above min + peak_fraction *
(max - min), with peak_fraction = 0.5 by default. A fraction of zero disables
height filtering. min_peak_distance sets the minimum separation in time units
and defaults to zero. Inspect peak_indices, peak_times, and periods when a
waveform contains several peaks per cycle.

With :crossings, use equally spaced data. Smooth the signal and measure full
cycles between crossings in the same direction. Defaults are smoothing_time=20,
smoothing_passes=3, steady_fraction=0.2, and relative_tolerance=0.08. Inspect
the smoothed signal, center, crossing times, and retained intervals. The
smoothing duration targets the slow oscillations in these experiments.

A constant signal gives T=Inf and zero frequencies. If no usable intervals
remain, the period and frequencies are NaN. Neither method detrends the input,
classifies the dynamics, or alters η.
"""
function calculate_period(
    phase_difference,
    time;
    method::Symbol = :peaks,
    smoothing_time = 20.0,
    smoothing_passes::Int = 3,
    steady_fraction = 0.2,
    relative_tolerance = 0.08,
    smooth_window::Int = 1,
    peak_fraction = 0.5,
    min_peak_distance = 0.0,
)
    if method === :crossings
        return _op_crossing_period(phase_difference, time;
            smoothing_time, smoothing_passes, steady_fraction, relative_tolerance)
    elseif method !== :peaks
        throw(ArgumentError("Choose :peaks or :crossings for method."))
    end
    raw_range = maximum(phase_difference) - minimum(phase_difference)

    if raw_range == 0
        return (
            T = Inf,
            omega = 0.0,
            f = 0.0,
            peak_indices = Int[],
            peak_times = Float64[],
            periods = Float64[],
        )
    end

    values = _op_smooth(phase_difference, smooth_window)

    threshold = minimum(values) +
                peak_fraction * (maximum(values) - minimum(values))

    candidates = filter(
        i -> values[i] >= threshold,
        _op_peak_indices(values),
    )

    # Keep the higher peaks when candidates are too close.
    ranked = sort(candidates; by = i -> values[i], rev = true)
    peaks = Int[]

    for i in ranked
        if all(j -> abs(time[i] - time[j]) >= min_peak_distance, peaks)
            push!(peaks, i)
        end
    end

    sort!(peaks)

    peak_times = Float64.(time[peaks])
    periods = diff(peak_times)

    # A missing interval leaves the period and frequency undefined.
    T = isempty(periods) ? NaN : mean(periods)

    return (
        T = T,
        omega = 2π / T,
        f = 1 / T,
        peak_indices = peaks,
        peak_times = peak_times,
        periods = periods,
    )
end

# ============================================================
# 4. Phase order parameters
# ============================================================

"""
calculate_phase_order_parameters(phase_difference, time; time_origin=0.0, ...)

Compute the mean period T, omega = 2π/T, frequency f = 1/T, and endpoint
drift eta from one unwrapped phase difference. The time_origin keyword sets
the start of the elapsed time for eta. Other keywords pass to calculate_period.

The period_details field contains the diagnostics for the selected method.
The calculation does not classify trajectories or force small values to zero.
"""
function calculate_phase_order_parameters(
    phase_difference,
    time;
    time_origin = 0.0,
    period_kwargs...,
)
    eta = calculate_eta(
        phase_difference,
        time;
        time_origin = time_origin,
    )

    period = calculate_period(
        phase_difference,
        time;
        period_kwargs...,
    )

    return (
        T = period.T,
        omega = period.omega,
        f = period.f,
        eta = eta,
        period_details = period,
    )
end
