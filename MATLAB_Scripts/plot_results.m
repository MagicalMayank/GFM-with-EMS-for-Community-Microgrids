function plot_results(all_results, metrics_table, params, figures_dir)
% PLOT_RESULTS Generates publication-quality figures comparing Conventional
% Droop (Case A) and Droop with Virtual Inertia (Case B) across scenarios.

    if ~exist(figures_dir, 'dir')
        mkdir(figures_dir);
    end

    cA = [0.00, 0.45, 0.74]; % Blue: Case A (Conventional Droop)
    cB = [0.85, 0.33, 0.10]; % Orange-Red: Case B (Virtual Inertia)
    cRef = [0.20, 0.20, 0.20];

    s1_A = all_results.s1.droop;
    s1_B = all_results.s1.vi;
    s2_A = all_results.s2.droop;
    s2_B = all_results.s2.vi;
    s4_A = all_results.s4.droop;
    s4_B = all_results.s4.vi;

    % =====================================================================
    % Graph 1: Frequency versus Time (Scenarios 1, 2, and 4)
    % =====================================================================
    fig1 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 950, 780]);
    pairs = {s1_A, s1_B; s2_A, s2_B; s4_A, s4_B};
    titles1 = {
        'Scenario 1: Sudden Load Increase (+25 kW at t = 5 s)', ...
        'Scenario 2: Sudden Solar PV Reduction (-30 kW at t = 5 s)', ...
        'Scenario 4: Islanding Disturbance (+30 kW Net Step at t = 5 s)'
    };
    for i = 1 : 3
        subplot(3, 1, i);
        rA = pairs{i, 1}; rB = pairs{i, 2};
        plot(rA.t, rA.freq_Hz, '-',  'Color', cA, 'LineWidth', 1.8, 'DisplayName', 'Case A: Conventional Droop'); hold on;
        plot(rB.t, rB.freq_Hz, '--', 'Color', cB, 'LineWidth', 2.0, 'DisplayName', 'Case B: Droop + Virtual Inertia');
        yline(params.f_nom, ':', 'Color', cRef, 'LineWidth', 1.2, 'DisplayName', 'Nominal (50 Hz)');
        xline(rA.t_dist, 'k-.', 'LineWidth', 1.1, 'DisplayName', 'Disturbance (t = 5 s)');
        grid on; xlim([3.5, 10.0]);
        ylabel('Frequency (Hz)');
        title(titles1{i}, 'FontWeight', 'bold');
        if i == 1, legend('Location', 'northeast', 'FontSize', 9); end
        if i == 3, xlabel('Time (s)'); end
    end
    sgtitle('Microgrid Frequency Response: Conventional Droop vs. Virtual Inertia', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig1, fullfile(figures_dir, 'frequency_response.png'), 'Resolution', 250);
    close(fig1);

    % =====================================================================
    % Graph 2: Voltage versus Time (Scenarios 1, 2, and 4)
    % =====================================================================
    fig2 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 950, 780]);
    for i = 1 : 3
        subplot(3, 1, i);
        rA = pairs{i, 1}; rB = pairs{i, 2};
        plot(rA.t, rA.V_V, '-',  'Color', cA, 'LineWidth', 1.8, 'DisplayName', 'Case A: Conventional Droop'); hold on;
        plot(rB.t, rB.V_V, '--', 'Color', cB, 'LineWidth', 2.0, 'DisplayName', 'Case B: Droop + Virtual Inertia');
        yline(params.V_nom, ':', 'Color', cRef, 'LineWidth', 1.2, 'DisplayName', 'Nominal (400 V)');
        xline(rA.t_dist, 'k-.', 'LineWidth', 1.1, 'DisplayName', 'Disturbance (t = 5 s)');
        grid on; xlim([3.5, 10.0]);
        ylabel('Voltage (V_{LL,rms})');
        title(titles1{i}, 'FontWeight', 'bold');
        if i == 1, legend('Location', 'northeast', 'FontSize', 9); end
        if i == 3, xlabel('Time (s)'); end
    end
    sgtitle('Microgrid Bus Voltage Response: Conventional Droop vs. Virtual Inertia', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig2, fullfile(figures_dir, 'voltage_response.png'), 'Resolution', 250);
    close(fig2);

    % =====================================================================
    % Graph 3: Active Power versus Time (Scenario 1 & Scenario 2)
    % =====================================================================
    fig3 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 950, 620]);
    for i = 1 : 2
        subplot(2, 1, i);
        rA = pairs{i, 1}; rB = pairs{i, 2};
        plot(rA.t, rA.P_ref_kW, 'k:',  'LineWidth', 1.4, 'DisplayName', 'Inverter P_{ref}'); hold on;
        plot(rA.t, rA.P_inv_kW, '-',   'Color', cA, 'LineWidth', 1.8, 'DisplayName', 'Inverter P_{inv} (Case A)');
        plot(rB.t, rB.P_inv_kW, '--',  'Color', cB, 'LineWidth', 1.8, 'DisplayName', 'Inverter P_{inv} (Case B)');
        plot(rA.t, rA.P_bat_kW, '-.',  'Color', [0.15, 0.60, 0.25], 'LineWidth', 1.5, 'DisplayName', 'Battery P_{bat} (Case A)');
        plot(rB.t, rB.P_bat_kW, ':',   'Color', [0.55, 0.20, 0.70], 'LineWidth', 1.8, 'DisplayName', 'Battery P_{bat} (Case B)');
        xline(rA.t_dist, 'r-.', 'LineWidth', 1.1, 'DisplayName', 'Disturbance (t = 5 s)');
        grid on; xlim([0, 15.0]);
        ylabel('Active Power (kW)');
        title(titles1{i}, 'FontWeight', 'bold');
        if i == 1, legend('Location', 'northwest', 'NumColumns', 2, 'FontSize', 8.5); end
        if i == 2, xlabel('Time (s)'); end
    end
    sgtitle('Inverter and Battery Active Power Response (P_{bat} > 0 Discharging)', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig3, fullfile(figures_dir, 'active_power_response.png'), 'Resolution', 250);
    close(fig3);

    % =====================================================================
    % Graph 4: Battery SOC versus Time (with Limits + Zoomed Comparison)
    % =====================================================================
    fig4 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 950, 620]);
    subplot(2, 1, 1);
    plot(s1_A.t, 100*s1_A.SOC, '-',  'Color', cA, 'LineWidth', 1.8, 'DisplayName', 'Scenario 1 - Case A (70% init)'); hold on;
    plot(s1_B.t, 100*s1_B.SOC, '--', 'Color', cB, 'LineWidth', 1.8, 'DisplayName', 'Scenario 1 - Case B (70% init)');
    s3_low_A = all_results.s3{3}.droop;
    s3_low_B = all_results.s3{3}.vi;
    plot(s3_low_A.t, 100*s3_low_A.SOC, '-',  'Color', [0.20, 0.65, 0.55], 'LineWidth', 1.8, 'DisplayName', 'Scenario 3 Low SOC - Case A (21.5% init)');
    plot(s3_low_B.t, 100*s3_low_B.SOC, '--', 'Color', [0.65, 0.15, 0.45], 'LineWidth', 1.8, 'DisplayName', 'Scenario 3 Low SOC - Case B (21.5% init)');
    yline(100*params.SOC_max, 'r--', 'LineWidth', 1.3, 'DisplayName', 'Upper SOC Limit (90%)');
    yline(100*params.SOC_min, 'm--', 'LineWidth', 1.3, 'DisplayName', 'Lower SOC Limit (20%)');
    grid on; ylim([15, 95]); xlim([0, 60]);
    ylabel('Battery SOC (%)');
    title('Full SOC Operating Envelope with Upper (90%) and Lower (20%) Limits', 'FontWeight', 'bold');
    legend('Location', 'east', 'FontSize', 8.5);

    subplot(2, 1, 2);
    plot(s1_A.t, 100*s1_A.SOC, '-',  'Color', cA, 'LineWidth', 1.8, 'DisplayName', 'Case A: Conventional Droop'); hold on;
    plot(s1_B.t, 100*s1_B.SOC, '--', 'Color', cB, 'LineWidth', 2.0, 'DisplayName', 'Case B: Droop + Virtual Inertia');
    xline(s1_A.t_dist, 'k-.', 'LineWidth', 1.1, 'DisplayName', 'Disturbance (t = 5 s)');
    grid on; xlim([0, 30]);
    xlabel('Time (s)');
    ylabel('Battery SOC (%)');
    title('Scenario 1 Zoomed SOC Trajectory (Transient Energy Utilization Comparison)', 'FontWeight', 'bold');
    legend('Location', 'southwest', 'FontSize', 9);
    sgtitle('Battery State of Charge (SOC) Evolution', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig4, fullfile(figures_dir, 'battery_soc.png'), 'Resolution', 250);
    close(fig4);

    % =====================================================================
    % Graph 5: RoCoF versus Time (Scenarios 1, 2, and 4)
    % =====================================================================
    fig5 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 950, 780]);
    for i = 1 : 3
        subplot(3, 1, i);
        rA = pairs{i, 1}; rB = pairs{i, 2};
        plot(rA.t, rA.rocof_Hz_s, '-',  'Color', cA, 'LineWidth', 1.7, 'DisplayName', 'Case A: Conventional Droop'); hold on;
        plot(rB.t, rB.rocof_Hz_s, '--', 'Color', cB, 'LineWidth', 2.0, 'DisplayName', 'Case B: Droop + Virtual Inertia');
        [pkA, idxA] = max(abs(rA.rocof_Hz_s));
        [pkB, idxB] = max(abs(rB.rocof_Hz_s));
        plot(rA.t(idxA), rA.rocof_Hz_s(idxA), 'o', 'Color', cA, 'MarkerFaceColor', cA, 'MarkerSize', 6, ...
            'DisplayName', sprintf('Case A Max |RoCoF| = %.2f Hz/s', pkA));
        plot(rB.t(idxB), rB.rocof_Hz_s(idxB), 's', 'Color', cB, 'MarkerFaceColor', cB, 'MarkerSize', 6, ...
            'DisplayName', sprintf('Case B Max |RoCoF| = %.2f Hz/s', pkB));
        xline(rA.t_dist, 'k-.', 'LineWidth', 1.0, 'HandleVisibility', 'off');
        grid on; xlim([4.5, 7.5]);
        ylabel('RoCoF (Hz/s)');
        title(titles1{i}, 'FontWeight', 'bold');
        legend('Location', 'southeast', 'FontSize', 8.5);
        if i == 3, xlabel('Time (s)'); end
    end
    sgtitle('Rate of Change of Frequency (df/dt) Comparison', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig5, fullfile(figures_dir, 'rocof_comparison.png'), 'Resolution', 250);
    close(fig5);

    % =====================================================================
    % Graph 6: Performance Comparison Bar Chart (Scenarios 1, 2, 4)
    % =====================================================================
    fig6 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 1050, 680]);
    scen_ids    = {'scenario_1', 'scenario_2', 'scenario_4'};
    scen_labels = {'Scen. 1 (Load)', 'Scen. 2 (PV Drop)', 'Scen. 4 (Island)'};
    metric_fields = {'delta_f_max_Hz', 'max_abs_rocof_Hz_s', 'settling_time_ss_s', 'delta_V_max_V', 'SOC_min_pct', 'E_bat_discharged_kWh'};
    metric_titles = {
        'Max Freq. Deviation \Deltaf_{max} (Hz)', ...
        'Max |RoCoF| (Hz/s)', ...
        'Steady-State Settling Time t_s (s)', ...
        'Max Voltage Deviation \DeltaV_{max} (V)', ...
        'Minimum Battery SOC (%)', ...
        'Battery Energy Discharged (kWh)'
    };

    for m = 1 : length(metric_fields)
        subplot(2, 3, m);
        vals = zeros(3, 2);
        for s = 1 : 3
            rowA = metrics_table(strcmp(metrics_table.Scenario, scen_ids{s}) & strcmp(metrics_table.Controller, 'droop'), :);
            rowB = metrics_table(strcmp(metrics_table.Scenario, scen_ids{s}) & strcmp(metrics_table.Controller, 'virtual_inertia'), :);
            vals(s, 1) = rowA.(metric_fields{m});
            vals(s, 2) = rowB.(metric_fields{m});
        end
        b = bar(vals);
        b(1).FaceColor = cA;
        b(2).FaceColor = cB;
        set(gca, 'XTickLabel', scen_labels, 'FontSize', 8.5);
        grid on;
        title(metric_titles{m}, 'FontWeight', 'bold', 'FontSize', 9.5);
        if m == 1, legend({'Case A: Droop', 'Case B: Virtual Inertia'}, 'Location', 'northwest', 'FontSize', 8); end
        if m == 5, ylim([68, 70.5]); end
    end
    sgtitle('Quantitative Performance Comparison: Conventional Droop vs. Virtual Inertia', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig6, fullfile(figures_dir, 'performance_comparison.png'), 'Resolution', 250);
    close(fig6);

    % =====================================================================
    % Graph 7: Low Battery SOC Comparison (Scenario 3)
    % =====================================================================
    fig7 = figure('Visible', 'off', 'Theme', 'light', 'Color', 'w', 'Position', [100, 100, 980, 650]);
    soc_colors = {[0.00, 0.55, 0.30], [0.00, 0.45, 0.74], [0.85, 0.20, 0.20]};
    soc_names  = {'High SOC (80%)', 'Medium SOC (50%)', 'Low SOC (21.5%)'};

    subplot(2, 1, 1);
    for idx = 1 : 3
        rA = all_results.s3{idx}.droop;
        rB = all_results.s3{idx}.vi;
        plot(rA.t, rA.freq_Hz, '-',  'Color', soc_colors{idx}, 'LineWidth', 1.6, ...
            'DisplayName', [soc_names{idx} ' - Case A']); hold on;
        plot(rB.t, rB.freq_Hz, '--', 'Color', soc_colors{idx}, 'LineWidth', 1.9, ...
            'DisplayName', [soc_names{idx} ' - Case B']);
    end
    yline(params.f_nom, 'k:', 'Nominal (50 Hz)', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    xline(5.0, 'k-.', 'Disturbance', 'LineWidth', 1.0, 'HandleVisibility', 'off');
    grid on; xlim([0, 60]);
    ylabel('Frequency (Hz)');
    title('Scenario 3: Impact of Initial Battery SOC on Frequency Support', 'FontWeight', 'bold');
    legend('Location', 'southwest', 'NumColumns', 2, 'FontSize', 8.5);

    subplot(2, 1, 2);
    for idx = 1 : 3
        rA = all_results.s3{idx}.droop;
        rB = all_results.s3{idx}.vi;
        plot(rA.t, 100*rA.SOC, '-',  'Color', soc_colors{idx}, 'LineWidth', 1.6, ...
            'DisplayName', [soc_names{idx} ' - Case A']); hold on;
        plot(rB.t, 100*rB.SOC, '--', 'Color', soc_colors{idx}, 'LineWidth', 1.9, ...
            'DisplayName', [soc_names{idx} ' - Case B']);
    end
    yline(100*params.SOC_min, 'r--', 'Lower SOC Limit (20%)', 'LineWidth', 1.3, 'DisplayName', 'SOC_{min} (20%)');
    grid on; xlim([0, 60]); ylim([15, 85]);
    xlabel('Time (s)');
    ylabel('Battery SOC (%)');
    title('Battery SOC Trajectories and Low-SOC Depletion Limit', 'FontWeight', 'bold');
    legend('Location', 'east', 'NumColumns', 2, 'FontSize', 8);
    sgtitle('Scenario 3: Battery State-of-Charge Constraints Under Sustained Load Step', 'FontSize', 13, 'FontWeight', 'bold');
    exportgraphics(fig7, fullfile(figures_dir, 'low_soc_comparison.png'), 'Resolution', 250);
    close(fig7);
end
