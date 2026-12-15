# Generate the paper figures

The plotting scripts read saved [experiment results](../data/README.md). To generate the results and figures together, use the [Julia launcher](../Experiment/run_all.ipynb).

## Draw from existing results

Run these commands from the repository root with Python 3.12. If you manage a Python environment yourself, install the dependencies once with `python -m pip install -r PlotResult/requirements.txt`.

| Available results | Command |
|---|---|
| Steps 1–5 | `python PlotResult/run_all.py --first-five` |
| Step 6 summary tables | `python PlotResult/run_all.py --last-two` |
| All steps | `python PlotResult/run_all.py` |

[run_all.py](run_all.py) prepares the selected CSV tables before drawing the figures. [prepare_data.py](prepare_data.py) reads the fixed-$u$ results and writes `data/PlotSource/Experiment1-5/`. [prepare_linear.py](prepare_linear.py) copies the Step 6 boundaries and fit into `data/PlotSource/Experiment6/`.

| Figure | Quantity | Source |
|---|---|---|
| [1](plot_fig01.py) | Phase-space overlap $M$ and mean energies | Step 2 full scan |
| [2](plot_fig02.py) | Poincaré sections | Both Step 3 notebooks |
| [3](plot_fig03.py) | Section gap and fitted critical exponent | Step 4 logarithms |
| [4](plot_fig04.py) | Phase differences at two couplings | Step 5 phase time series |
| [5](plot_fig05.py) | Frequency $f$ and phase drift $η$ (`Fig05_order_parameters`) | Step 5 order parameters |
| [6](plot_fig06.py) | Negative transition points as functions of $u$ | Step 6 boundaries |
| [7](plot_fig07.py) | Linear relationship between transition points | Step 6 boundaries and saved fit |

## Redraw a single figure

Once the CSV tables exist, run a single script, for example `python PlotResult/plot_fig05.py`. If the experiment results change, rerun the corresponding command in the table above to refresh the CSV files first.

[config.json](config.json) sets the input directories, training markers, axis settings and export formats. Relative paths resolve from the configuration file's directory. To use another configuration, append `--config path/to/config.json`.

[plot_common.py](plot_common.py) applies the shared style and writes PNG (400 dpi), SVG and PDF files to `PlotResult/pic/`. The same directory contains `run_report.json` for the latest plotting command.
