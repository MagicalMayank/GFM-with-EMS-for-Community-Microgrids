"""
analyse_results.py

Independently loads MATLAB-exported simulation time series from Results/scenario_*/
and recomputes all performance metrics to cross-check MATLAB's metrics_summary.csv.
"""

from pathlib import Path
import numpy as np
import pandas as pd


F_NOM_HZ = 50.0
V_NOM_V = 400.0
SOC_MIN_PCT = 20.0
SOC_MAX_PCT = 90.0
F_TOL_NOM_HZ = 0.10
F_TOL_SS_HZ = 0.02
SETTLE_HOLD_S = 1.0
T_DIST_S = 5.0


def compute_settling_time(t_post: np.ndarray, y_post: np.ndarray, target: float, tol: float, hold_steps: int, t_dist: float) -> float:
    """Return elapsed time after t_dist to enter and remain within target +/- tol."""
    in_band = np.abs(y_post - target) <= tol
    if len(in_band) < hold_steps or not np.all(in_band[-hold_steps:]):
        return float("nan")
    outside_idx = np.where(~in_band)[0]
    if len(outside_idx) == 0:
        return 0.0
    last_out = int(outside_idx[-1])
    if last_out + 1 < len(t_post):
        return float(t_post[last_out + 1] - t_dist)
    return float("nan")


def compute_metrics_from_csv(csv_path: Path, scenario_id: str, controller: str) -> dict:
    """Compute all frequency, RoCoF, voltage, power, and SOC metrics from one CSV."""
    df = pd.read_csv(csv_path)
    t = df["t_s"].to_numpy()
    dt = float(t[1] - t[0])
    f = df["freq_Hz"].to_numpy()
    v = df["V_V"].to_numpy()
    p_inv = df["P_inv_kW"].to_numpy()
    p_bat = df["P_bat_kW"].to_numpy()
    p_uns = df["P_unserved_kW"].to_numpy()
    soc_pct = 100.0 * df["SOC"].to_numpy()

    # Numerical differentiation df/dt matching MATLAB gradient(f, dt)
    rocof = np.gradient(f, dt)
    idx_post = np.where(t >= T_DIST_S)[0]
    t_post = t[idx_post]
    f_post = f[idx_post]
    p_post = p_inv[idx_post]

    idx_r = int(np.argmax(np.abs(rocof)))
    hold_steps = max(1, int(round(SETTLE_HOLD_S / dt)))

    delta_v_max = float(np.max(np.abs(v - V_NOM_V)))
    p_final = float(p_inv[-1])
    p_init = float(p_inv[max(0, int(idx_post[0]) - 1)])
    dp_ss = p_final - p_init
    if abs(dp_ss) > 1e-3:
        p_overshoot_pct = max(0.0, (float(np.max(p_post)) - p_final) * np.sign(dp_ss)) / abs(dp_ss) * 100.0
    else:
        p_overshoot_pct = 0.0

    _trapz = getattr(np, "trapezoid", None) or getattr(np, "trapz")

    return {
        "Scenario": scenario_id,
        "Controller": controller,
        "delta_f_max_Hz": float(np.max(np.abs(f - F_NOM_HZ))),
        "f_nadir_Hz": float(np.min(f_post)),
        "f_zenith_Hz": float(np.max(f_post)),
        "f_final_Hz": float(f[-1]),
        "max_abs_rocof_Hz_s": float(np.abs(rocof[idx_r])),
        "t_max_rocof_s": float(t[idx_r]),
        "settling_time_nom_s": compute_settling_time(t_post, f_post, F_NOM_HZ, F_TOL_NOM_HZ, hold_steps, T_DIST_S),
        "settling_time_ss_s": compute_settling_time(t_post, f_post, float(f[-1]), F_TOL_SS_HZ, hold_steps, T_DIST_S),
        "delta_V_max_V": delta_v_max,
        "V_min_V": float(np.min(v)),
        "V_max_V": float(np.max(v)),
        "delta_V_max_pct": 100.0 * delta_v_max / V_NOM_V,
        "SOC_init_pct": float(soc_pct[0]),
        "SOC_min_pct": float(np.min(soc_pct)),
        "SOC_final_pct": float(soc_pct[-1]),
        "E_bat_discharged_kWh": float(_trapz(p_bat, t) / 3600.0),
        "soc_limits_respected": bool((np.min(soc_pct) >= SOC_MIN_PCT - 1e-7) and (np.max(soc_pct) <= SOC_MAX_PCT + 1e-7)),
        "P_overshoot_pct": float(p_overshoot_pct),
        "P_settling_time_s": compute_settling_time(t_post, p_post, p_final, 0.5, hold_steps, T_DIST_S),
        "unserved_energy_kWh": float(_trapz(p_uns, t) / 3600.0),
    }


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    results_dir = repo_root / "Results"

    run_specs = [
        ("scenario_1", "scenario_1", "droop"),
        ("scenario_1", "scenario_1", "virtual_inertia"),
        ("scenario_2", "scenario_2", "droop"),
        ("scenario_2", "scenario_2", "virtual_inertia"),
        ("scenario_3", "scenario_3_high_soc", "droop"),
        ("scenario_3", "scenario_3_high_soc", "virtual_inertia"),
        ("scenario_3", "scenario_3_medium_soc", "droop"),
        ("scenario_3", "scenario_3_medium_soc", "virtual_inertia"),
        ("scenario_3", "scenario_3_low_soc", "droop"),
        ("scenario_3", "scenario_3_low_soc", "virtual_inertia"),
        ("scenario_4", "scenario_4", "droop"),
        ("scenario_4", "scenario_4", "virtual_inertia"),
    ]

    py_rows = []
    for folder, scen_id, ctrl in run_specs:
        csv_path = results_dir / folder / f"{scen_id}_{ctrl}.csv"
        py_rows.append(compute_metrics_from_csv(csv_path, scen_id, ctrl))

    df_py = pd.DataFrame(py_rows)
    out_csv = results_dir / "python_verified_metrics.csv"
    df_py.to_csv(out_csv, index=False)

    # Cross-check against MATLAB's metrics_summary.csv
    df_mat = pd.read_csv(results_dir / "metrics_summary.csv")
    numeric_cols = [
        "delta_f_max_Hz", "f_nadir_Hz", "f_final_Hz", "max_abs_rocof_Hz_s",
        "settling_time_ss_s", "delta_V_max_V", "SOC_min_pct", "E_bat_discharged_kWh",
        "unserved_energy_kWh"
    ]
    print("=== PYTHON INDEPENDENT METRIC VERIFICATION ===")
    max_diff = 0.0
    for col in numeric_cols:
        diff = np.max(np.abs(df_py[col].to_numpy() - df_mat[col].to_numpy()))
        max_diff = max(max_diff, float(diff))
        print(f"  {col:24s} max |Python - MATLAB| = {diff:.3e}")

    print(f"\nOverall max numerical discrepancy: {max_diff:.3e}")
    print(f"Saved verified metrics to: {out_csv}")


if __name__ == "__main__":
    main()
