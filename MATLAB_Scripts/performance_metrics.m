function metrics = performance_metrics(sim_out, params)
% PERFORMANCE_METRICS Automatically calculates frequency, RoCoF, voltage,
% active power, and battery SOC performance metrics from simulation output.
%
% Settling time conventions:
%   - settling_time_nom_s : Time after t_dist for frequency to enter and remain
%       within +/- f_tol_nom_Hz (0.10 Hz) of f_nom (50 Hz) for at least settle_hold_s.
%       Returns NaN if frequency does not settle within +/- 0.10 Hz of 50 Hz.
%   - settling_time_ss_s  : Time after t_dist for frequency to enter and remain
%       within +/- f_tol_ss_Hz (0.02 Hz) of its final post-disturbance value
%       for at least settle_hold_s.

    t      = sim_out.t;
    dt     = t(2) - t(1);
    f      = sim_out.freq_Hz;
    V      = sim_out.V_V;
    P_inv  = sim_out.P_inv_kW;
    P_bat  = sim_out.P_bat_kW;
    SOC    = sim_out.SOC;
    rocof  = sim_out.rocof_Hz_s;
    t_dist = sim_out.t_dist;

    idx_post = find(t >= t_dist);

    % --- A. Frequency Deviation, Nadir, Zenith ---
    f_post = f(idx_post);
    metrics.delta_f_max_Hz = max(abs(f - params.f_nom));
    metrics.f_nadir_Hz     = min(f_post);
    metrics.f_zenith_Hz    = max(f_post);
    metrics.f_final_Hz     = f(end);

    % --- B. Rate of Change of Frequency (RoCoF = df/dt via gradient) ---
    [metrics.max_abs_rocof_Hz_s, idx_r] = max(abs(rocof));
    metrics.t_max_rocof_s = t(idx_r);

    % --- C. Frequency Settling Time ---
    hold_steps = max(1, round(params.settle_hold_s / dt));
    metrics.settling_time_nom_s = compute_settling_time( ...
        t(idx_post), f_post, params.f_nom, params.f_tol_nom_Hz, hold_steps, t_dist);
    metrics.settling_time_ss_s = compute_settling_time( ...
        t(idx_post), f_post, f(end), params.f_tol_ss_Hz, hold_steps, t_dist);

    % --- D. Voltage Deviation ---
    metrics.delta_V_max_V   = max(abs(V - params.V_nom));
    metrics.V_min_V         = min(V);
    metrics.V_max_V         = max(V);
    metrics.delta_V_max_pct = 100.0 * metrics.delta_V_max_V / params.V_nom;

    % --- E. Battery SOC & Energy Metrics ---
    metrics.SOC_init_pct       = 100.0 * SOC(1);
    metrics.SOC_min_pct        = 100.0 * min(SOC);
    metrics.SOC_final_pct      = 100.0 * SOC(end);
    % Net discharged energy at DC terminals [kWh]
    metrics.E_bat_discharged_kWh = trapz(t, P_bat) / 3600.0;
    metrics.soc_limits_respected = (min(SOC) >= params.SOC_min - 1e-9) && ...
                                   (max(SOC) <= params.SOC_max + 1e-9);
    metrics.battery_limit_hit    = any(sim_out.limit_hit);

    % --- F. Additional Metrics (Active Power & Unserved Energy) ---
    P_post  = P_inv(idx_post);
    P_final = P_inv(end);
    P_init  = P_inv(max(1, idx_post(1) - 1));
    dP_ss   = P_final - P_init;
    if abs(dP_ss) > 1e-3
        overshoot = max(0.0, (max(P_post) - P_final) * sign(dP_ss)) / abs(dP_ss) * 100.0;
    else
        overshoot = 0.0;
    end
    metrics.P_overshoot_pct   = overshoot;
    metrics.P_settling_time_s = compute_settling_time( ...
        t(idx_post), P_post, P_final, 0.5, hold_steps, t_dist); % +/- 0.5 kW band
    metrics.unserved_energy_kWh = trapz(t, sim_out.P_unserved_kW) / 3600.0;
end

function t_settle = compute_settling_time(t_post, y_post, y_target, tol, hold_steps, t_dist)
% Returns elapsed time after t_dist when y_post enters and stays within
% y_target +/- tol through the end of the simulation (with at least hold_steps
% remaining). Returns NaN if never satisfied.
    in_band = abs(y_post - y_target) <= tol;
    N_p = length(in_band);
    t_settle = NaN;

    if N_p < hold_steps || ~all(in_band(end - hold_steps + 1 : end))
        return;
    end

    % Walk backward from the end to find the last sample outside the band
    last_out = find(~in_band, 1, 'last');
    if isempty(last_out)
        t_settle = 0.0;
    elseif last_out < N_p
        t_settle = t_post(last_out + 1) - t_dist;
    end
end
