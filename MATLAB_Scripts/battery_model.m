function [SOC_next, P_bat_actual_kW, P_inv_actual_kW, limit_hit] = battery_model(SOC_k, P_inv_req_kW, params, dt)
% BATTERY_MODEL Computes constrained battery charge/discharge power and
% updates discrete State of Charge (SOC).
%
% Sign convention:
%   P_bat > 0 : battery discharging (supporting microgrid)
%   P_bat < 0 : battery charging    (absorbing excess PV power)
%
% Equations:
%   Discharging: SOC(k+1) = SOC(k) - (P_bat * dt) / (eta_bat_dis * 3600 * E_bat)
%   Charging:    SOC(k+1) = SOC(k) - (eta_bat_chg * P_bat * dt) / (3600 * E_bat)

    % 1. Convert requested AC inverter power to required DC battery power
    if P_inv_req_kW >= 0
        P_bat_req_kW = P_inv_req_kW / params.eta_inv;
    else
        P_bat_req_kW = P_inv_req_kW * params.eta_inv;
    end

    % 2. Compute BMS SOC-dependent power derating limits
    if SOC_k <= params.SOC_min
        dis_scale = 0.0;
    elseif SOC_k < params.SOC_low_knee
        dis_scale = (SOC_k - params.SOC_min) / (params.SOC_low_knee - params.SOC_min);
    else
        dis_scale = 1.0;
    end

    if SOC_k >= params.SOC_max
        chg_scale = 0.0;
    elseif SOC_k > params.SOC_high_knee
        chg_scale = (params.SOC_max - SOC_k) / (params.SOC_max - params.SOC_high_knee);
    else
        chg_scale = 1.0;
    end

    P_bat_max_avail = params.P_bat_max_kW * dis_scale; % >= 0
    P_bat_min_avail = params.P_bat_min_kW * chg_scale; % <= 0

    % 3. Enforce single-step energy limit so SOC never violates [SOC_min, SOC_max]
    max_dis_step_kW = max(0.0, (SOC_k - params.SOC_min) * 3600.0 * params.E_bat_kWh * params.eta_bat_dis / dt);
    max_chg_step_kW = max(0.0, (params.SOC_max - SOC_k) * 3600.0 * params.E_bat_kWh / (params.eta_bat_chg * dt));

    P_upper = min(P_bat_max_avail, max_dis_step_kW);
    P_lower = max(P_bat_min_avail, -max_chg_step_kW);

    % 4. Clamp battery power
    P_bat_actual_kW = min(max(P_bat_req_kW, P_lower), P_upper);
    limit_hit = abs(P_bat_actual_kW - P_bat_req_kW) > 1e-6;

    % 5. Update discrete SOC
    if P_bat_actual_kW >= 0
        dSOC = -(P_bat_actual_kW * dt) / (params.eta_bat_dis * 3600.0 * params.E_bat_kWh);
        P_inv_actual_kW = P_bat_actual_kW * params.eta_inv;
    else
        dSOC = -(params.eta_bat_chg * P_bat_actual_kW * dt) / (3600.0 * params.E_bat_kWh);
        P_inv_actual_kW = P_bat_actual_kW / params.eta_inv;
    end

    SOC_next = min(max(SOC_k + dSOC, params.SOC_min), params.SOC_max);
end
