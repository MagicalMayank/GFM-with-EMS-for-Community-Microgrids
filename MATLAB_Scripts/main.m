%% MAIN.M - Master Simulation Script
% Runs Conventional Droop (Case A) and Droop with Virtual Inertia (Case B)
% across all four disturbance scenarios, validates consistency, computes
% performance metrics, exports CSV results, and generates Figures/*.png.

clear; clc; close all;

% Resolve repository root relative to MATLAB_Scripts/
script_dir  = fileparts(mfilename('fullpath'));
repo_root   = fileparts(script_dir);
results_dir = fullfile(repo_root, 'Results');
figures_dir = fullfile(repo_root, 'Figures');

% 1. Load parameters and disturbance scenarios
params    = system_parameters();
scenarios = disturbance_scenarios(params);

% 2. Run all scenarios for Case A ('droop') and Case B ('virtual_inertia')
fprintf('Running microgrid simulations...\n');

all_results.s1.droop = microgrid_model(scenarios.s1, 'droop', params);
all_results.s1.vi    = microgrid_model(scenarios.s1, 'virtual_inertia', params);

all_results.s2.droop = microgrid_model(scenarios.s2, 'droop', params);
all_results.s2.vi    = microgrid_model(scenarios.s2, 'virtual_inertia', params);

all_results.s3 = cell(1, length(scenarios.s3_cases));
for idx = 1 : length(scenarios.s3_cases)
    all_results.s3{idx}.droop = microgrid_model(scenarios.s3_cases{idx}, 'droop', params);
    all_results.s3{idx}.vi    = microgrid_model(scenarios.s3_cases{idx}, 'virtual_inertia', params);
end

all_results.s4.droop = microgrid_model(scenarios.s4, 'droop', params);
all_results.s4.vi    = microgrid_model(scenarios.s4, 'virtual_inertia', params);

% 3. Collect all runs for metrics calculation and CSV export
runs = {
    all_results.s1.droop,   fullfile(results_dir, 'scenario_1');
    all_results.s1.vi,      fullfile(results_dir, 'scenario_1');
    all_results.s2.droop,   fullfile(results_dir, 'scenario_2');
    all_results.s2.vi,      fullfile(results_dir, 'scenario_2');
    all_results.s3{1}.droop,fullfile(results_dir, 'scenario_3');
    all_results.s3{1}.vi,   fullfile(results_dir, 'scenario_3');
    all_results.s3{2}.droop,fullfile(results_dir, 'scenario_3');
    all_results.s3{2}.vi,   fullfile(results_dir, 'scenario_3');
    all_results.s3{3}.droop,fullfile(results_dir, 'scenario_3');
    all_results.s3{3}.vi,   fullfile(results_dir, 'scenario_3');
    all_results.s4.droop,   fullfile(results_dir, 'scenario_4');
    all_results.s4.vi,      fullfile(results_dir, 'scenario_4');
};

metric_rows = [];
for r = 1 : size(runs, 1)
    sim_out = runs{r, 1};
    out_dir = runs{r, 2};
    if ~exist(out_dir, 'dir'), mkdir(out_dir); end

    % Export time series CSV
    T_ts = table( ...
        sim_out.t, sim_out.freq_Hz, sim_out.rocof_Hz_s, sim_out.V_V, sim_out.V_pu, ...
        sim_out.P_ref_kW, sim_out.P_pv_kW, sim_out.P_load_kW, sim_out.P_inv_kW, ...
        sim_out.Q_inv_kvar, sim_out.P_bat_kW, sim_out.P_unserved_kW, sim_out.SOC, ...
        'VariableNames', {'t_s', 'freq_Hz', 'rocof_Hz_s', 'V_V', 'V_pu', ...
        'P_ref_kW', 'P_pv_kW', 'P_load_kW', 'P_inv_kW', ...
        'Q_inv_kvar', 'P_bat_kW', 'P_unserved_kW', 'SOC'});
    csv_name = sprintf('%s_%s.csv', sim_out.scenario_id, sim_out.controller_type);
    writetable(T_ts, fullfile(out_dir, csv_name));

    % Calculate metrics
    m = performance_metrics(sim_out, params);
    row = table( ...
        {sim_out.scenario_id}, {sim_out.controller_type}, ...
        m.delta_f_max_Hz, m.f_nadir_Hz, m.f_zenith_Hz, m.f_final_Hz, ...
        m.max_abs_rocof_Hz_s, m.t_max_rocof_s, ...
        m.settling_time_nom_s, m.settling_time_ss_s, ...
        m.delta_V_max_V, m.V_min_V, m.V_max_V, m.delta_V_max_pct, ...
        m.SOC_init_pct, m.SOC_min_pct, m.SOC_final_pct, ...
        m.E_bat_discharged_kWh, m.soc_limits_respected, m.battery_limit_hit, ...
        m.P_overshoot_pct, m.P_settling_time_s, m.unserved_energy_kWh, ...
        'VariableNames', {'Scenario', 'Controller', ...
        'delta_f_max_Hz', 'f_nadir_Hz', 'f_zenith_Hz', 'f_final_Hz', ...
        'max_abs_rocof_Hz_s', 't_max_rocof_s', ...
        'settling_time_nom_s', 'settling_time_ss_s', ...
        'delta_V_max_V', 'V_min_V', 'V_max_V', 'delta_V_max_pct', ...
        'SOC_init_pct', 'SOC_min_pct', 'SOC_final_pct', ...
        'E_bat_discharged_kWh', 'soc_limits_respected', 'battery_limit_hit', ...
        'P_overshoot_pct', 'P_settling_time_s', 'unserved_energy_kWh'});
    metric_rows = [metric_rows; row]; %#ok<AGROW>
end

writetable(metric_rows, fullfile(results_dir, 'metrics_summary.csv'));

fprintf('\n=== PERFORMANCE METRICS SUMMARY ===\n');
disp(metric_rows(:, {'Scenario', 'Controller', 'delta_f_max_Hz', 'max_abs_rocof_Hz_s', ...
    'settling_time_nom_s', 'settling_time_ss_s', 'delta_V_max_V', 'SOC_min_pct', ...
    'E_bat_discharged_kWh', 'unserved_energy_kWh'}));

% 4. Section 9 Model Validation Checks
fprintf('=== MODEL VALIDATION CHECKS ===\n');
init_f_err = abs(all_results.s1.droop.freq_Hz(1) - params.f_nom);
init_V_err = abs(all_results.s1.droop.V_V(1) - params.V_nom);
fprintf('Initial steady-state check (S1): |df(0)| = %.2e Hz, |dV(0)| = %.2e V\n', init_f_err, init_V_err);
fprintf('All SOC limits respected across all runs: %d\n', all(metric_rows.soc_limits_respected));

% Time-step sensitivity check on Scenario 1 (dt = 0.005 s vs dt = 0.001 s)
params_fine = params;
params_fine.dt = 0.001;
scen_fine = disturbance_scenarios(params_fine);
s1_A_fine = microgrid_model(scen_fine.s1, 'droop', params_fine);
s1_B_fine = microgrid_model(scen_fine.s1, 'virtual_inertia', params_fine);
mA_coarse = performance_metrics(all_results.s1.droop, params);
mA_fine   = performance_metrics(s1_A_fine, params_fine);
mB_coarse = performance_metrics(all_results.s1.vi, params);
mB_fine   = performance_metrics(s1_B_fine, params_fine);

fprintf('Time-step sensitivity (Scenario 1, dt=5 ms vs dt=1 ms):\n');
fprintf('  Case A df_max: %.5f Hz vs %.5f Hz | Max |RoCoF|: %.4f vs %.4f Hz/s\n', ...
    mA_coarse.delta_f_max_Hz, mA_fine.delta_f_max_Hz, mA_coarse.max_abs_rocof_Hz_s, mA_fine.max_abs_rocof_Hz_s);
fprintf('  Case B df_max: %.5f Hz vs %.5f Hz | Max |RoCoF|: %.4f vs %.4f Hz/s\n', ...
    mB_coarse.delta_f_max_Hz, mB_fine.delta_f_max_Hz, mB_coarse.max_abs_rocof_Hz_s, mB_fine.max_abs_rocof_Hz_s);

% 5. Generate publication figures
plot_results(all_results, metric_rows, params, figures_dir);
fprintf('All CSVs saved to Results/ and 7 PNG figures saved to Figures/.\n');
