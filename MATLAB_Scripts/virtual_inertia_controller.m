function [state_next, delta_omega_pu, delta_V_pu] = virtual_inertia_controller(state, P_meas_in_pu, Q_meas_in_pu, P_deficit_pu, params, dt)
% VIRTUAL_INERTIA_CONTROLLER Case B: Droop control augmented with virtual
% inertia (VSM swing equation) and damping.
%
% Frequency dynamics:
%   M_virt * d(delta_omega_pu)/dt = (P_ref_pu - P_inv_pu - P_deficit_pu)
%                                   - D_eff_pu * delta_omega_pu
%
% Voltage dynamics:
%   Retains Q-V droop with measurement filtering (same as Case A).

    P_ref_pu = params.P_ref_kW / params.P_base;
    Q_ref_pu = params.Q_ref_kvar / params.Q_base;

    % 1. Virtual inertia swing equation for frequency deviation
    %    Note: P_meas_in_pu is the actual inverter power supplied; when
    %    battery saturates, P_deficit_pu > 0 adds extra downward torque.
    power_imbalance_pu = (P_ref_pu - P_meas_in_pu) - P_deficit_pu;
    d_omega_dt = (power_imbalance_pu - params.D_eff_pu * state.delta_omega_pu) / params.M_virt;
    delta_omega_next = state.delta_omega_pu + d_omega_dt * dt;

    % 2. Q-V droop with low-pass reactive power filter (consistent with Case A)
    dQ_filt_dt  = (Q_meas_in_pu - state.Q_filt_pu) / params.tau_q;
    Q_filt_next = state.Q_filt_pu + dQ_filt_dt * dt;

    delta_omega_pu = delta_omega_next;
    delta_V_pu     = -params.nq_pu * (Q_filt_next - Q_ref_pu);

    if P_deficit_pu > 0.05
        delta_V_pu = delta_V_pu - 0.15 * min(1.0, P_deficit_pu / 0.5);
    end

    state_next.delta_omega_pu = delta_omega_next;
    state_next.Q_filt_pu      = Q_filt_next;
end
