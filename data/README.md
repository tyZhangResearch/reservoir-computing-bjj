# Generated data

The experiments create the directories below as needed. All generated data stay local and are excluded from Git.

| Directory | Contents |
|---|---|
| `log/` | Console logs from the launch notebook |
| `Step1_Training/` | `RC_train_u1.2.jld2` with weights, settings and the state used to start predictions |
| `Step2_Energy/` | Full and local coupling scans, including `Energy_full_u1.2.jld2` for Step 5 |
| `Step3_Poincare/` | Separate ODE and RC sections |
| `Step4_CriticalExponent/` | Coupling distances, section gaps and logarithms |
| `Step5_OrderParameters/` | Order parameters and the `PhaseDifference/` time series |
| `Step6_LinearRelationship/u_*/` | `ODE.csv` and `RC.csv` for each interaction strength |
| `Step6_LinearRelationship/` | Two boundary tables and the linear fit |
| `PlotSource/Experiment1-5/` | Prepared tables for Figures 1–5 |
| `PlotSource/Experiment6/` | Prepared tables for Figures 6 and 7 |

Step 1 writes the model used for the current run to `Step1_Training/`. The supplied five-point model stays in [Experiment/Parameters](../Experiment/Parameters/). Training inputs, targets and intermediate states are exported only when `use_saved_model = false`.

## Step 6 summary tables

Step 6 writes three summary tables after all 18 groups finish. Figures 6 and 7 use these files from the same run.

```text
data/Step6_LinearRelationship/
├── Boundaries_ODE.csv
├── Boundaries_RC.csv
└── Linear_fit.csv
```

To draw both figures, run the following command from the repository root.

```sh
python PlotResult/run_all.py --last-two
```

Each `u_*` directory contains the individual scans for that interaction strength. See the [plotting guide](../PlotResult/README.md) for dependencies and output formats.
