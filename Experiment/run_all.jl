# From the repository root, run julia --threads=auto Experiment/run_all.jl
using Dates
using LinearAlgebra: BLAS

root = dirname(@__DIR__)
cd(root)
steps = get(ARGS, 1, "1:6")
draw = get(ARGS, 2, "true") == "true"
python = get(ARGS, 3, "")
steps in ("1:6", "1:5", "6", "plot") || error("Choose 1:6, 1:5, 6, or plot.")

# Prefer the specified interpreter. Install missing packages only in the project .venv.
function plot_python(path)
    local_python = joinpath(root, ".venv", Sys.iswindows() ? "Scripts/python.exe" : "bin/python")
    if isempty(path)
        path = isfile(local_python) ? local_python : (Sys.iswindows() ? "python" : "python3")
    end
    if success(pipeline(`$path -c "import numpy, matplotlib, scipy, h5py"`; stderr=devnull))
        return path
    end
    if !isfile(local_python)
        println("Creating the project environment in .venv")
        run(`$path -m venv .venv`)
    end
    run(`$local_python -m pip install -r PlotResult/requirements.txt`)
    return local_python
end

if draw || steps == "plot"
    python = plot_python(python)
    println("Python interpreter: ", python)
end

# Each notebook has its own namespace. Steps exchange results through data/.
function run_notebook(name)
    path = joinpath(@__DIR__, name)
    println(now(), "  Starting ", name)
    flush(stdout)
    scope = Module(gensym(:Experiment))
    Base.include_string(scope, "include(path) = Base.include(@__MODULE__, path)")
    for cell in JSON.parsefile(path)["cells"]
        cell["cell_type"] == "code" || continue
        Base.include_string(scope, join(cell["source"]), path)
    end
    println(now(), "  Finished ", name)
    flush(stdout)
end

if steps != "plot"
    ENV["GKSwstype"] = "100"  # Run without opening plot windows.
    BLAS.set_num_threads(1)
    println("Steps ", steps, ", Julia threads: ", Threads.nthreads())
    println("Results directory: ", joinpath(root, "data"))
    import Pkg
    Pkg.activate(root)
    Pkg.instantiate(; allow_autoprecomp=false)
    import JSON

    if steps != "6"
        run_notebook("step1 RC_train.ipynb")
        run_notebook("step2 RC_predict_energy.ipynb")
        run_notebook("step3 Poincare_sections_ODE.ipynb")
        run_notebook("step3 Poincare_sections_RC.ipynb")
        run_notebook("step4 Critical_exponent.ipynb")
        run_notebook("step5 Order_parameters.ipynb")
    end
    if steps != "1:5"
        run_notebook("step6 Linear_relationship.ipynb")
    end
end

# Plot only the selected experiments. Step 6 runs independently of Steps 1–5.
if draw || steps == "plot"
    cmd = `$python -X utf8 -u PlotResult/run_all.py`
    if steps == "1:5"
        cmd = `$cmd --first-five`
    elseif steps == "6"
        cmd = `$cmd --last-two`
    end
    run(cmd)
end
println(now(), "  Run complete")
