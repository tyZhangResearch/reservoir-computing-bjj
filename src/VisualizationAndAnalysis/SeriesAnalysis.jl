# Store observables per coupling and release trajectories after use.
module SeriesAnalysis

import ..Physics, ..OrderParameters, ..RC
using DelimitedFiles, Statistics
using Random: Xoshiro
using SHA: sha256
import JLD2

const u0 = [0.2, 0.0, 0.4, 0.0]
const dt = 0.1
const warmup_steps = 99
const overlap_grid = (50, 50)
const fine_step = 0.0001

function read_parameters(path)
    data, header = readdlm(path, ',', Any; header=true)
    names = Tuple(Symbol.(vec(header)))
    groups = [NamedTuple{names}(Tuple(row)) for row in eachrow(data)]
    # Only extra_uab, the list of additional coupling values, may be empty.
    missing_fields = [k for k in names if k != :extra_uab &&
                      any(g -> isempty(strip(string(g[k]))), groups)]
    isempty(missing_fields) || error("Missing values in RC_series.csv columns $(join(missing_fields, ", "))")
    [g.u for g in groups] == collect(0.1:0.1:1.8) || error("RC_series.csv must contain 18 ordered rows for u = 0.1 to 1.8.")
    return groups
end

function scan_grid(g)
    grid = collect(g.lower:g.scan_step:g.upper)
    if !isempty(string(g.extra_uab))
        append!(grid, parse.(Float64, split(string(g.extra_uab), '|')))
    end
    return sort!(unique!(grid))
end

function write_table(path, rows)
    open(path, "w") do io
        println(io, join(keys(first(rows)), ','))
        for row in rows
            println(io, join(values(row), ','))
        end
    end
end

function slip_event(phase, time)
    shift = phase .- first(phase)
    index = findfirst(value -> abs(value) >= 2pi, shift)
    if isnothing(index)
        return (slipped=0, first_slip_time=NaN)
    end
    return (slipped=1, first_slip_time=time[index])
end

function calculate_observables(data, time, u, x)
    H1, H2 = Physics.calculate_BECs_energy(data; u_a=u)
    M = OrderParameters.calculate_overlap((-1, 1), (-1, 1), data[1:2, :], data[3:4, :];
                                           grid_size=overlap_grid)
    phase = OrderParameters.calculate_phase_difference(data, time)
    order = OrderParameters.calculate_phase_order_parameters(phase.phase_difference, phase.time;
        method=:crossings, smoothing_time=20.0, smoothing_passes=3,
        steady_fraction=0.2, relative_tolerance=0.08)
    event = slip_event(phase.phase_difference, phase.time)
    return (u=u, uab=x, H1=H1, H2=H2, gap=abs(H1-H2), M=M,
            A=maximum(phase.phase_difference), period=order.T, f=order.f,
            omega=order.omega, eta=order.eta, slipped=event.slipped,
            first_slip_time=event.first_slip_time)
end

# A missing period can yield NaN for f even when the trajectory is valid.
function valid_boundary_row(row)
    return isfinite(row.H1) && isfinite(row.H2) && isfinite(row.M) &&
           isfinite(row.gap) && row.slipped in (0, 1)
end

function coarse_centers(rows)
    energy1 = -getproperty.(rows, :H1)
    energy2 = -getproperty.(rows, :H2)
    left_index = argmax(diff(energy2))
    right_index = argmax(diff(energy1)) + 1
    branch = energy1
    if mean(energy2) > mean(energy1)
        branch = energy2
    end
    return (left=rows[left_index].uab, right=rows[right_index].uab,
            phase=rows[argmax(branch)].uab)
end

# Integer grid indices prevent accumulated rounding errors at the endpoints.
grid_value(k) = round(k * fine_step; digits=12)

function jump_seed(rows, side)
    direction = 1
    if side == :left
        direction = -1
    end
    change_M = direction .* diff(getproperty.(rows, :M))
    change_gap = -direction .* diff(getproperty.(rows, :gap))
    i = argmax(change_M)
    j = argmax(change_gap)
    if change_M[i] <= 0 || change_gap[j] <= 0 ||
       count(==(change_M[i]), change_M) != 1 || count(==(change_gap[j]), change_gap) != 1
        return nothing
    end
    return (m_index=round(Int, rows[i].uab / fine_step),
            gap_index=round(Int, rows[j].uab / fine_step), direction=direction,
            m_cut=(rows[i].M + rows[i+1].M) / 2,
            gap_cut=(rows[j].gap + rows[j+1].gap) / 2)
end

# The predicate after tests for a transition. Return the left index of the bracketing pair.
function verify_pair(k, lower, upper, get_long, after)
    while lower <= k < upper
        left_row = get_long(k)
        right_row = get_long(k+1)
        if !valid_boundary_row(left_row) || !valid_boundary_row(right_row)
            return nothing
        end
        left_state = after(left_row)
        right_state = after(right_row)
        if !left_state && right_state
            return k
        elseif left_state && !right_state
            return nothing
        elseif left_state
            k -= 1
        else
            k += 1
        end
    end
    return nothing
end

# Locate jumps in short ODE runs and verify adjacent samples in longer runs.
function find_boundary(u, side, center, limits, get_short, get_long)
    for attempt in 1:6
        width = 0.002 * attempt
        lo = ceil(Int, max(limits[1], center-width) / fine_step - 1e-8)
        hi = floor(Int, min(limits[2], center+width) / fine_step + 1e-8)
        hi - lo >= 2 || continue
        rows = [get_short(k) for k in lo:hi]
        all(valid_boundary_row, rows) || break

        if side == :phase
            i = findfirst(row -> row.slipped == 1, rows)
            (isnothing(i) || i == 1) && continue
            k = lo + i - 2  # Grid point immediately before the first slip
            verified = verify_pair(k, lo, hi, get_long, row -> row.slipped == 1)
            isnothing(verified) && continue
            return (point=grid_value(verified), short_point=grid_value(k))
        end

        seed = jump_seed(rows, side)
        isnothing(seed) && continue
        m = verify_pair(seed.m_index, lo, hi, get_long,
                        row -> seed.direction * (row.M-seed.m_cut) >= 0)
        gap = verify_pair(seed.gap_index, lo, hi, get_long,
                          row -> -seed.direction * (row.gap-seed.gap_cut) >= 0)
        (isnothing(m) || isnothing(gap) || abs(m-gap) > 1) && continue
        # Use the synchronized endpoint on the left for Uc⁻ and on the right for Uc⁺.
        endpoint(i, j) = side == :left ? min(i,j) : max(i,j)+1
        return (point=grid_value(endpoint(m, gap)),
                short_point=grid_value(endpoint(seed.m_index, seed.gap_index)))
    end
    error("For u=$(u), the $(side) boundary could not be confirmed.")
end

function solve_trajectory(u, x, duration)
    solution = Physics.solve_ode(copy(u0), (0.0, duration), [x, u], dt; ode_model=Physics.BECs!)
    last(solution.t) == duration || error("ODE stopped before the requested end time at u=$(u), Uab=$(x).")
    return reduce(hcat, solution.u), collect(solution.t)
end

function ode_scan(u, folder)
    # Cache observables so overlapping scan windows reuse the same samples.
    cache = Dict{Tuple{Int,Float64}, NamedTuple}()
    function measure(k, duration)
        return get!(cache, (k, duration)) do
            x = grid_value(k)
            data, time = solve_trajectory(u, x, duration)
            merge(calculate_observables(data, time, u, x), (T=duration,))
        end
    end
    short(k) = measure(k, 9000.0)
    long(k) = measure(k, 36000.0)
    coarse = [short(k) for k in -1500:10:400]
    centers = coarse_centers(coarse)
    left = find_boundary(u, :left, centers.left, (-0.15, 0.0), short, long)
    right = find_boundary(u, :right, centers.right, (0.0, 0.04), short, long)
    limits = (left.short_point + fine_step, right.short_point - fine_step)
    phase = find_boundary(u, :phase, centers.phase, limits, short, long)
    write_table(joinpath(folder, "ODE.csv"), sort(collect(values(cache)); by=r -> (r.T, r.uab)))
    return (u=u, uc_negative=left.point, uc_positive=right.point, up_negative=phase.point)
end

# A population outside the physical domain invalidates both the energy and boundary calculation.
function rc_observables(data, time, u, x)
    status = "ok"
    if !all(isfinite, data)
        status = "nonfinite_prediction"
    elseif any(abs.(data[[1, 3], :]) .> 1)
        status = "population_out_of_domain"
    elseif any(pair -> any(vec(sum(abs2,diff(data[pair,:];dims=2);dims=1)).==0), (1:2,3:4))
        status = "undefined_phase" # Repeated adjacent samples have no tangent direction.
    end
    if status != "ok"
        return (u=u, uab=x, H1=NaN, H2=NaN, gap=NaN, M=NaN, A=NaN,
            period=NaN, f=NaN, omega=NaN, eta=NaN, slipped=-1,
            first_slip_time=NaN, status=status)
    end
    row = calculate_observables(data, time, u, x)
    if !valid_boundary_row(row)
        status = "invalid_boundary_metrics"
    end
    return merge(row, (status=status,))
end

function coarse_rc_uc(rows, side)
    branch = filter(row -> side == :left ? row.uab <= 0 : row.uab >= 0, rows)
    if length(branch) < 2 || !all(valid_boundary_row, branch)
        return NaN
    end
    direction = side == :left ? -1 : 1
    change_m = direction .* diff(getproperty.(branch, :M))
    change_gap = -direction .* diff(getproperty.(branch, :gap))
    i, j = argmax(change_m), argmax(change_gap)
    if change_m[i] <= 0 || change_gap[j] <= 0 ||
       count(==(change_m[i]), change_m) != 1 || count(==(change_gap[j]), change_gap) != 1 ||
       abs(i-j) > 1
        return NaN
    end
    index = side == :left ? min(i,j) : max(i,j)+1
    return branch[index].uab
end

function coarse_rc_boundaries(rows)
    rows = sort(rows; by=row -> row.uab)
    left, right = coarse_rc_uc(rows, :left), coarse_rc_uc(rows, :right)
    phase = NaN
    if isfinite(left) && isfinite(right) && left < right
        inside = filter(row -> left < row.uab < right, rows)
        if length(inside) >= 2 && all(valid_boundary_row, inside)
            first_slip = findfirst(row -> row.slipped == 1, inside)
            if !isnothing(first_slip) && first_slip > 1
                phase = inside[first_slip-1].uab # Actual scan point before the first slip
            end
        end
    end
    return (left, right, phase)
end

function train_model(g)
    points = [g.P1, g.P2, g.P3, g.P4, g.P5]
    trajectories = [first(solve_trajectory(g.u, x, 9000.0)) for x in points]
    parameters = [[x] for x in points]
    config = RC.RCConfig(
        res_size=Int(g.res_size), in_size=4, parameter_dim=1, p=g.p,
        res_radius=g.res_radius, in_scale=g.in_scale, bias_scaling=Float64(g.bias_scaling),
        leaking=g.leaking, ridge=g.ridge, square_nodes=Symbol(g.square_nodes),
    )
    model = RC.RCModel(config; seed=Int(g.seed), generate_input=RC.generate_random_matrix,
                       generate_hidden=RC.generate_sparse_matrix)
    # Warm up once and train continuously on five segments. Each final column supplies a target.
    initial = RC.warmup(model, trajectories[1]; parameters=parameters[1], steps=warmup_steps)
    n = Int(g.train_steps)
    segments = [data[:, warmup_steps+1:warmup_steps+n+1] for data in trajectories]
    RC.train_out!(model, segments; parameter_groups=parameters, initial_state=initial,
                  settings=RC.TrainingSettings(train_steps=n, training_mode=:continuous, keep_states=false))
    return model, initial
end

# The model fixes the training settings. The scan range and duration may vary.
function load_model(g, model_dir)
    saved = JLD2.load(joinpath(model_dir, "u_$(g.u).jld2"))
    same_settings = all(getproperty(g, Symbol(k)) == v for (k, v) in saved["settings"])
    same_settings && saved["warmup_steps"] == warmup_steps &&
        saved["dt"] == dt && saved["u0"] == u0 ||
        error("Model settings differ for u=$(g.u). Set use_saved_model = false to retrain.")

    # Each group has its own random stream. Draw the matrices in training order.
    rng = Xoshiro(Int(g.seed))
    n = Int(g.res_size)
    Win = RC.generate_random_matrix(n, 4; scale=g.in_scale, rng=rng)
    W = RC.generate_sparse_matrix(n, g.p; rng=rng)
    W .*= saved["W_scale"]
    B = RC.generate_parameter_matrix(n, 1; bias_scaling=g.bias_scaling, rng=rng)

    # Check the exact Float64 values in Julia column order before forecasting.
    Wout = saved["Wout"]
    initial = RC.RCState(saved["prediction_start_r"], saved["prediction_start_u"])
    for (name, values) in (("W", W), ("Win", Win), ("B", B), ("Wout", Wout),
                           ("prediction_start_r", initial.r), ("prediction_start_u", initial.u))
        bytes2hex(sha256(reinterpret(UInt8, vec(values)))) == saved["sha256"][name] ||
            error("SHA-256 mismatch for $name at u=$(g.u). Check the model files and RC_series.csv. " *
                  "Use Julia 1.11.5 and StatsBase 0.34.6 for the supplied models.")
    end
    return (weights=RC.RCWeights(W, Win, B), Wout=Wout), initial
end

# A single group can run directly from its model directory or train on demand.
function rc_scan(g, folder, model_dir)
    model, initial = isnothing(model_dir) ? train_model(g) : load_model(g, model_dir)
    return rc_scan(g, folder, model, initial)
end

function rc_scan(g, folder, model, initial)
    n = round(Int, g.T / dt)
    time = (warmup_steps .+ (1:n)) .* dt
    rows = NamedTuple[]
    for x in scan_grid(g)
        # Start every coupling from the same warmup state, independently of previous scans.
        result = RC.predict(initial, model.weights, model.Wout; parameters=[x],
                            leaking=g.leaking, square_nodes=Symbol(g.square_nodes), steps=n)
        push!(rows, rc_observables(result.predictions, time, g.u, x))
    end
    write_table(joinpath(folder, "RC.csv"), rows)
    left, right, phase = coarse_rc_boundaries(rows)
    return (u=g.u, uc_negative=left, uc_positive=right, up_negative=phase)
end

function fit_line(rows)
    valid = filter(r -> isfinite(r.uc_negative) && isfinite(r.up_negative), rows)
    x = Float64[row.uc_negative for row in valid]
    y = Float64[row.up_negative for row in valid]
    length(unique(x)) >= 2 || error("The fit requires at least two distinct finite RC boundary positions.")
    slope, intercept = hcat(x, ones(length(x))) \ y
    residual = sum(abs2, y .- (slope .* x .+ intercept))
    total = sum(abs2, y .- mean(y))
    return (intercept=intercept, slope=slope, n=length(x), r_squared=total > 0 ? 1-residual/total : NaN)
end

end
