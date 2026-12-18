# Numerical experiments

Use [run_all.ipynb](run_all.ipynb) for a complete run. The [root guide](../README.md) lists the available modes. To inspect one calculation, open its notebook in a Julia kernel with the repository project active and run the cells in order, including the export cells.

## Steps 1–5 at $u=1.2$

[RC.toml](Parameters/RC.toml) specifies the five training couplings, random seed, network parameters and warmup lengths. The model takes $u_{ab}$ as its control input. Each prediction starts from the same saved reservoir state and matching input.

| Step | Notebook | Requires | Output used for |
|---|---|---|---|
| 1 | [Load or train the reservoir](step1%20RC_train.ipynb) | `RC.toml` and, by default, `RC_matrices.jld2` | Model and prediction start state for Steps 2, 3 (RC) and 4 |
| 2 | [Scan mean energies](step2%20RC_predict_energy.ipynb) | Step 1 | Figure 1 and the trajectories for Step 5 |
| 3 | [ODE sections](step3%20Poincare_sections_ODE.ipynb) and [RC sections](step3%20Poincare_sections_RC.ipynb) | Step 1 for the RC calculation | Figure 2 |
| 4 | [Measure the section gap](step4%20Critical_exponent.ipynb) | Step 1 | Figure 3 |
| 5 | [Calculate order parameters](step5%20Order_parameters.ipynb) | Step 2 full scan | Figures 4 and 5 |

### Training and prediction

Step 1 loads [RC_matrices.jld2](Parameters/RC_matrices.jld2) by default. This file contains the four matrices (`W`, `Win`, `B`, `Wout`), the reservoir state and next input (`prediction_start_r`, `prediction_start_u`), and the model settings. It contains no prediction trajectories. The notebook checks the settings against `RC.toml` and compares a 100,000-step RC forecast with the ODE at $u_{ab}=0.005$. This coupling lies between two training points, $-0.030$ and $0.008$. The RC predictions in Steps 2–4 start independently from the saved warmup state. Step 4 uses the critical couplings listed below.

To change the training settings or fit the model from scratch, set `use_saved_model = false` and rerun Steps 1–5. Step 1 writes the active model to `data/Step1_Training/` in either mode. The supplied matrices remain unchanged. The saved model requires the matching training settings in `RC.toml`.

**Why can the same seed give different predictions?** The seed controls random initialization. When the code fits the readout matrix `Wout`, different linear algebra libraries can round intermediate results differently. Even a small change in `Wout` can change the predicted state. The reservoir then uses that prediction as its next input, so the difference can grow over thousands of steps.

For example, Step 4 measures very small gaps near a fixed RC critical coupling. Retraining can shift the transition relative to that grid and affect the fitted exponent. Keep the supplied models for comparisons with the paper, including the independent models in Step 6.

The training procedure fits one readout on 3,000 input–target pairs per coupling, in the order $-0.080, -0.072, -0.030, 0.008, 0.010$. Training starts with a 99-step warmup and carries the reservoir state across the five segments. Prediction uses a separate 100-step warmup. The first predicted sample follows the saved input by one sampling interval.

### Energy and phase measurements

Step 2 scans $u_{ab}$ from $-0.150$ to $0.030$ in steps of $0.001$ and includes $-0.0332$. The full ODE run ends at $T=3000$ with $Δt=0.1$. The local scan from $-0.035$ to $-0.030$ uses a spacing of $0.0001$ and integrates to $T=1000$ with $Δt=0.01$. Both RC scans use 30,000 prediction steps at $Δt=0.1$.

Step 3 records the other component's coordinates when one component satisfies $|S|<0.005$ and $θ≤0$. Step 5 uses the full Step 2 trajectories to calculate the overlap, energies and phase observables. It exports phase differences at $u_{ab}=-0.035$ and $-0.032$ for Figure 4.

### Critical scaling

Step 4 uses the positive side of each section ($θ≥0$). Both methods use 80,000 samples at $Δt=0.1$ after 100 warmup steps. The first retained time is 10.1 and the last is 8010.0.

| Setting | ODE | RC |
|---|---:|---:|
| Critical coupling | 0.0086219705206 | 0.0085942415188 |
| Section threshold $ε$ | 0.002 | 0.005 |
| Grid points, including the critical coupling | 25 | 25 |

The grid approaches each critical coupling with successively halved intervals. The notebook saves the gap and distance. The [Figure 3 script](../PlotResult/plot_fig03.py) fits the log–log slope using finite logarithms. The critical endpoint has zero distance and does not enter the fit.

## Step 6 across 18 interaction strengths

[Step 6](step6%20Linear_relationship.ipynb) reads [RC_series.csv](Parameters/RC_series.csv) in ascending order from $u=0.1$ to $1.8$ in steps of $0.1$. Each row defines an independent model, including the row for $u=1.2$. Step 6 does not load the Step 1 model.

The `use_saved_model` switch in [RC.toml](Parameters/RC.toml) controls how Step 6 obtains each model. With `true`, it uses the fitted readout and prediction state in [RC_series/](Parameters/RC_series/). With `false`, it trains on the five couplings in the corresponding CSV row. Both modes take the scan grid and prediction duration from the CSV and leave the supplied model files intact.

| Fields | Meaning |
|---|---|
| `u`, `P1` through `P5` | Interaction strength and five training couplings in training order |
| `seed`, `res_size`, `p`, `leaking`, `res_radius`, `in_scale`, `bias_scaling`, `ridge`, `square_nodes` | Reservoir and readout settings |
| `train_steps`, `T` | Training pairs per coupling and RC prediction duration in time units |
| `lower`, `upper`, `scan_step` | Bounds and spacing of the RC scan |
| `extra_uab` | Additional couplings separated by a vertical bar |

Each RC model uses a 99-step warmup at its first training coupling and reuses this state to start each prediction. The ODE calculation scans the full range from $-0.150$ to $0.040$ at spacing $0.001$, refines candidate transitions at spacing $0.0001$ and checks nearby points by extending the duration from 9,000 to 36,000 time units. The RC calculation uses the row's scan grid and extra couplings. It extracts its own transitions directly from those predictions.

Each group writes its own [result tables](../data/README.md). After all groups finish, the notebook collects the boundaries and fits $U_p$ as a linear function of $U_c^-$ using RC rows with both coordinates finite.

### Model verification

With `use_saved_model = true`, Step 6 verifies that each group starts from the model used for the paper. A seed alone cannot identify the exact weights if the random number generator or sampling algorithm differs between environments.

Each `RC_series/u_*.jld2` file stores the fitted readout `Wout`, the state and input after 99 warmup steps, the training settings, the recurrent weight multiplier `W_scale` and reference SHA-256 checksums. Julia draws `Win`, `W` and `B` in training order with a separate `Xoshiro` generator for each group. It applies `W_scale` to `W` directly, without computing eigenvalues or fitting a readout.

Before any Step 6 ODE scan, the program checks all 18 groups.

| Check | What a match confirms |
|---|---|
| Model settings | The seed, five training points, training length and hyperparameters match the CSV row. The initial condition, sampling interval and warmup length match the experiment. |
| Weight checksums | The reconstructed `Win`, `W` and `B` and the stored `Wout` have the same `Float64` values, bit for bit, as the reference matrices. |
| Start state checksums | The reservoir state `prediction_start_r` and the next input `prediction_start_u` match the reference vectors bit for bit. |

These checks establish the starting conditions for prediction. The scan range, spacing, extra couplings and prediction duration come from the CSV and can vary independently. Floating-point arithmetic during a closed-loop prediction can still differ across computers, so a successful check does not guarantee identical trajectories, transition points or fitted slopes.

**If a check fails**, Step 6 stops before scanning and does not retrain automatically. For example, `SHA-256 mismatch for W at u=0.1` means that the reconstructed recurrent weights differ for that group. Check that the supplied `RC_series.csv` and `RC_series/` files belong together. Use Julia 1.11.5 with the repository project, which specifies StatsBase 0.34.6. The `false` setting trains independent models without checking them against the supplied models.
