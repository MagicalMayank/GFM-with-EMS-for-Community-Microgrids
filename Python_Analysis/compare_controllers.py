"""
compare_controllers.py

Generates a side-by-side comparison table comparing Conventional Droop (Case A)
against Droop with Virtual Inertia (Case B) from verified metrics.
"""

from pathlib import Path
import pandas as pd


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    results_dir = repo_root / "Results"
    df = pd.read_csv(results_dir / "python_verified_metrics.csv")

    scenarios = [
        "scenario_1",
        "scenario_2",
        "scenario_3_high_soc",
        "scenario_3_medium_soc",
        "scenario_3_low_soc",
        "scenario_4",
    ]

    lines = [
        "| Scenario | Case A Max df (Hz) | Case B Max df (Hz) | Case A Max |RoCoF| (Hz/s) | Case B Max |RoCoF| (Hz/s) | RoCoF Reduction (%) | Case A t_ss (s) | Case B t_ss (s) | Case A E_bat (kWh) | Case B E_bat (kWh) |",
        "| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]

    print("\n=== SIDE-BY-SIDE CONTROLLER COMPARISON (CASE A vs. CASE B) ===")
    for sc in scenarios:
        rA = df[(df["Scenario"] == sc) & (df["Controller"] == "droop")].iloc[0]
        rB = df[(df["Scenario"] == sc) & (df["Controller"] == "virtual_inertia")].iloc[0]
        rocof_red_pct = 100.0 * (rA["max_abs_rocof_Hz_s"] - rB["max_abs_rocof_Hz_s"]) / rA["max_abs_rocof_Hz_s"]
        lines.append(
            f"| `{sc}` | {rA['delta_f_max_Hz']:.4f} | {rB['delta_f_max_Hz']:.4f} | "
            f"{rA['max_abs_rocof_Hz_s']:.3f} | {rB['max_abs_rocof_Hz_s']:.3f} | "
            f"{rocof_red_pct:.2f}% | {rA['settling_time_ss_s']:.3f} | {rB['settling_time_ss_s']:.3f} | "
            f"{rA['E_bat_discharged_kWh']:.5f} | {rB['E_bat_discharged_kWh']:.5f} |"
        )

    table_md = "\n".join(lines) + "\n"
    print(table_md)

    out_md = results_dir / "controller_comparison.md"
    out_md.write_text(table_md, encoding="utf-8")
    print(f"Saved comparison table to: {out_md}")


if __name__ == "__main__":
    main()
