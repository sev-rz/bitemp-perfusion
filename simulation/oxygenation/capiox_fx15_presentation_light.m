function capiox_fx15_presentation_light

clear; clc; close all;
fprintf('=== CAPIOX FX15 Presentation-Light Simulation ===\n\n');

DO_TRANSITION_ANIM = true;
N_TRANSITION_FRAMES = 11;
PAUSE_S = 0.20;

fprintf('--- Running HOPE and NMP endpoint cases ---\n');

H = run_case('HOPE');
N = run_case('NMP');

fprintf('\n=== ENDPOINT SUMMARY ===\n');

fprintf('%s\n', H.P.mode);
fprintf('  Blood flow   : %.3f L/min\n', H.P.Q_blood * 60 * 1000);
fprintf('  Gas flow     : %.3f L/min\n', H.P.Q_gas   * 60 * 1000);
fprintf('  Temperature  : %.1f C\n',    H.P.T - 273.15);
fprintf('  Outlet PO2   : %.1f mmHg\n', H.PO2_bl(end)/133.322);
fprintf('  Outlet PCO2  : %.1f mmHg\n', H.PCO2_bl(end)/133.322);
fprintf('  VO2 transfer : %.1f mL/min\n', H.VO2_mLmin);
fprintf('  VCO2 transfer: %.1f mL/min\n', H.VCO2_mLmin);
fprintf('  Acellular mode: saturation not used\n\n');

fprintf('%s\n', N.P.mode);
fprintf('  Blood flow   : %.3f L/min\n', N.P.Q_blood * 60 * 1000);
fprintf('  Gas flow     : %.3f L/min\n', N.P.Q_gas   * 60 * 1000);
fprintf('  Temperature  : %.1f C\n',    N.P.T - 273.15);
fprintf('  Outlet PO2   : %.1f mmHg\n', N.PO2_bl(end)/133.322);
fprintf('  Outlet PCO2  : %.1f mmHg\n', N.PCO2_bl(end)/133.322);
fprintf('  VO2 transfer : %.1f mL/min\n', N.VO2_mLmin);
fprintf('  VCO2 transfer: %.1f mL/min\n', N.VCO2_mLmin);
fprintf('  Outlet SO2   : %.1f %%\n\n', N.SO2_bl(end)*100);


% Figure 1: HOPE vs NMP axial profiles

figure('Name','Figure 1 - HOPE vs NMP Axial Profiles','Position',[60 420 1120 680]);

subplot(2,3,1);
plot(H.z_L1*100, H.PO2_gas/133.322, 'r-', 'LineWidth', 2); hold on;
plot(H.z_L1*100, H.PO2_bl/133.322,  'b--', 'LineWidth', 2);
xlabel('Axial Position (cm)');
ylabel('P_{O_2} (mmHg)');
title('HOPE: Oxygen');
legend('Gas lumen','Perfusate','Location','best');
grid on; ylim([0 800]);

subplot(2,3,2);
plot(H.z_L1*100, H.PCO2_gas/133.322, 'r-', 'LineWidth', 2); hold on;
plot(H.z_L1*100, H.PCO2_bl/133.322,  'b--', 'LineWidth', 2);
xlabel('Axial Position (cm)');
ylabel('P_{CO_2} (mmHg)');
title('HOPE: Carbon Dioxide');
legend('Gas lumen','Perfusate','Location','best');
grid on;

subplot(2,3,3);
axis off;
text(0.05,0.72,'HOPE uses an acellular perfusate','FontSize',13);
text(0.05,0.54,'so Hb saturation is not plotted','FontSize',13);
text(0.05,0.30,sprintf('Outlet P_{O_2} = %.1f mmHg',H.PO2_bl(end)/133.322),'FontSize',13);
text(0.05,0.12,sprintf('Outlet P_{CO_2} = %.1f mmHg',H.PCO2_bl(end)/133.322),'FontSize',13);
title('HOPE: Saturation omitted');

subplot(2,3,4);
plot(N.z_L1*100, N.PO2_gas/133.322, 'r-', 'LineWidth', 2); hold on;
plot(N.z_L1*100, N.PO2_bl/133.322,  'b--', 'LineWidth', 2);
xlabel('Axial Position (cm)');
ylabel('P_{O_2} (mmHg)');
title('NMP: Oxygen');
legend('Gas lumen','Blood/perfusate','Location','best');
grid on; ylim([0 800]);

subplot(2,3,5);
plot(N.z_L1*100, N.PCO2_gas/133.322, 'r-', 'LineWidth', 2); hold on;
plot(N.z_L1*100, N.PCO2_bl/133.322,  'b--', 'LineWidth', 2);
xlabel('Axial Position (cm)');
ylabel('P_{CO_2} (mmHg)');
title('NMP: Carbon Dioxide');
legend('Gas lumen','Blood/perfusate','Location','best');
grid on;

subplot(2,3,6);
plot(N.z_L1*100, N.SO2_bl*100, 'b-', 'LineWidth', 2.5); hold on;
yline(99, '--k', 'Target saturation');
xlabel('Axial Position (cm)');
ylabel('S_{HbO_2} (%)');
title('NMP: O_2 Saturation');
grid on; ylim([0 102]);


% Figure 2: lightweight local O2 field comparison

figure('Name','Figure 2 - HOPE vs NMP Local O2 Field','Position',[60 60 1120 420]);

subplot(1,2,1);
imagesc(H.z_map*100, H.r_map*1e6, H.PO2_map_mmHg');
axis xy;
colorbar;
xlabel('Axial Position (cm)');
ylabel('Radial Position (um)');
title('HOPE: Local O_2 Field');
hold on;
plot([0 H.P.L*100], [H.P.d_o/2*1e6 H.P.d_o/2*1e6], 'w--', 'LineWidth', 1.2);

subplot(1,2,2);
imagesc(N.z_map*100, N.r_map*1e6, N.PO2_map_mmHg');
axis xy;
colorbar;
xlabel('Axial Position (cm)');
ylabel('Radial Position (um)');
title('NMP: Local O_2 Field');
hold on;
plot([0 N.P.L*100], [N.P.d_o/2*1e6 N.P.d_o/2*1e6], 'w--', 'LineWidth', 1.2);

colormap(jet);

% Figure 3: transition summary
alphas = linspace(0,1,N_TRANSITION_FRAMES);
T_C = zeros(size(alphas));
Qb_Lmin = zeros(size(alphas));
Qg_Lmin = zeros(size(alphas));
FiO2_vec = zeros(size(alphas));
Hb_vec = zeros(size(alphas));
PO2_out = zeros(size(alphas));
PCO2_out = zeros(size(alphas));

for i = 1:length(alphas)
    Pt = build_transition_params(alphas(i));
    St = run_case_from_params(Pt);

    T_C(i) = Pt.T - 273.15;
    Qb_Lmin(i) = Pt.Q_blood * 60 * 1000;
    Qg_Lmin(i) = Pt.Q_gas * 60 * 1000;
    FiO2_vec(i) = Pt.FiO2;
    Hb_vec(i) = Pt.Hb_g_dL;
    PO2_out(i) = St.PO2_bl(end)/133.322;
    PCO2_out(i) = St.PCO2_bl(end)/133.322;
end

figure('Name','Figure 3 - HOPE to NMP Transition Summary','Position',[1220 60 700 680]);

subplot(3,1,1);
plot(alphas, T_C, 'k-o', 'LineWidth', 2); hold on;
plot(alphas, Qb_Lmin, 'b-s', 'LineWidth', 2);
plot(alphas, Qg_Lmin, 'r-d', 'LineWidth', 2);
xlabel('Transition parameter \alpha');
ylabel('Value');
title('Operating conditions across HOPE to NMP transition');
legend('Temperature (C)','Blood flow (L/min)','Gas flow (L/min)','Location','best');
grid on;

subplot(3,1,2);
plot(alphas, FiO2_vec, 'm-o', 'LineWidth', 2); hold on;
plot(alphas, Hb_vec, 'g-s', 'LineWidth', 2);
xlabel('Transition parameter \alpha');
ylabel('Value');
title('Gas and oxygen-carrier transition');
legend('FiO_2','Hb equivalent (g/dL)','Location','best');
grid on;

subplot(3,1,3);
plot(alphas, PO2_out, 'b-o', 'LineWidth', 2); hold on;
plot(alphas, PCO2_out, 'r-s', 'LineWidth', 2);
xlabel('Transition parameter \alpha');
ylabel('Outlet gas values (mmHg)');
title('Predicted outlet response during transition');
legend('Outlet P_{O_2}','Outlet P_{CO_2}','Location','best');
grid on;

% Figure 4: transition animation

if DO_TRANSITION_ANIM
    animate_transition(N_TRANSITION_FRAMES, PAUSE_S);
end

fprintf('Done.\n');

end


function S = run_case(mode)
    P = build_params(mode);
    S = run_case_from_params(P);
end

function S = run_case_from_params(P)

    if P.c_Hb > 0
        SO2_init = hill_SO2(P.PO2_blood_in, P);
    else
        SO2_init = 0;
    end

    y0 = [P.P_gas_in;
          P.FiO2 * P.P_gas_in;
          0;
          P.PO2_blood_in;
          P.PCO2_blood_in;
          SO2_init];

    opts = odeset('RelTol',1e-7,'AbsTol',1e-11, ...
                  'NonNegative',1:6,'MaxStep',P.L/100);

    [z_L1, Y_L1] = ode15s(@(z,y) rhs_L1(z,y,P), linspace(0,P.L,300), y0, opts);

    PO2_gas  = Y_L1(:,2);
    PCO2_gas = Y_L1(:,3);
    PO2_bl   = Y_L1(:,4);
    PCO2_bl  = Y_L1(:,5);
    SO2_bl   = Y_L1(:,6);

    J_O2  = P.Kov_O2  * (PO2_gas - PO2_bl);
    J_CO2 = P.Kov_CO2 * (PCO2_bl - PCO2_gas);

    VO2_total  = trapz(z_L1, J_O2)  * P.N_fibers * pi * P.d_o;
    VCO2_total = trapz(z_L1, J_CO2) * P.N_fibers * pi * P.d_o;

    VO2_mLmin  = VO2_total  * 22414 * 1000 * 60;
    VCO2_mLmin = VCO2_total * 22414 * 1000 * 60;

    dP_dz       = 128 * P.mu_gas * P.Q_gas_fiber / (pi * P.d_i^4);
    P_lumen     = Y_L1(:,1) - dP_dz * z_L1;
    delta_P_gas = dP_dz * P.L;

    [r_map, z_map, PO2_map_mmHg] = build_local_field(P, z_L1, PO2_bl, PO2_gas);

    S.mode        = P.mode;
    S.P           = P;
    S.z_L1        = z_L1;
    S.Y_L1        = Y_L1;
    S.PO2_gas     = PO2_gas;
    S.PCO2_gas    = PCO2_gas;
    S.PO2_bl      = PO2_bl;
    S.PCO2_bl     = PCO2_bl;
    S.SO2_bl      = SO2_bl;
    S.VO2_total   = VO2_total;
    S.VCO2_total  = VCO2_total;
    S.VO2_mLmin   = VO2_mLmin;
    S.VCO2_mLmin  = VCO2_mLmin;
    S.dP_dz       = dP_dz;
    S.P_lumen     = P_lumen;
    S.delta_P_gas = delta_P_gas;
    S.r_map       = r_map;
    S.z_map       = z_map;
    S.PO2_map_mmHg = PO2_map_mmHg;
end

function [r_grid, z_grid, PO2_map_mmHg] = build_local_field(P, z_L1, PO2_bl, PO2_gas)
    r_fib = P.d_o/2;
    r_K   = r_fib / sqrt(1 - P.epsilon_shell);

    r_grid = linspace(r_fib, r_K, 60);
    z_grid = linspace(0, P.L, 80);

    PO2_bl_i  = interp1(z_L1, PO2_bl,  z_grid, 'linear', 'extrap');
    PO2_gas_i = interp1(z_L1, PO2_gas, z_grid, 'linear', 'extrap');

    eta = (r_grid - r_fib) / (r_K - r_fib);
    PO2_map_mmHg = zeros(length(z_grid), length(r_grid));

    for k = 1:length(z_grid)
        wallPO2 = min(PO2_gas_i(k), P.FiO2 * P.P_gas_in);
        bulkPO2 = max(PO2_bl_i(k), 0);

        profile = bulkPO2 + (wallPO2 - bulkPO2) * (1 - eta.^0.7);
        profile = max(profile, 0);

        PO2_map_mmHg(k,:) = profile / 133.322;
    end
end

function P = build_params(mode)
    if nargin == 0 || isempty(mode)
        mode = 'FX15_BENCH';
    end
    mode = upper(char(mode));

    P.d_i      = 200e-6;
    P.d_o      = 300e-6;
    P.delta_m  = 50e-6;
    P.L        = 0.15;
    P.Am       = 1.5;
    P.N_fibers = round(P.Am / (pi * P.d_o * P.L));
    P.d_pore   = 100e-9;
    P.eps_m    = 0.45;
    P.tau_m    = 3.0;
    P.epsilon_shell = 0.50;

    P.M_O2  = 0.032;
    P.M_CO2 = 0.044;
    P.R     = 8.314;
    P.mu_gas = 2.0e-5;
    P.D_O2_N2  = 2.2e-5;
    P.D_CO2_N2 = 1.7e-5;
    P.rho_blood = 1060;
    P.mu_blood  = 3.5e-3;
    P.nu_blood  = P.mu_blood / P.rho_blood;
    P.D_O2_pl   = 2.0e-9;
    P.D_CO2_pl  = 1.6e-9;
    P.alpha_O2  = 1.4e-6;
    P.alpha_CO2 = 3.3e-5;
    P.P50       = 26 * 133.322;
    P.n_H       = 2.7;
    P.P_gas_in  = 101325;

    switch mode
        case 'HOPE'
            P.mode = 'HOPE (portal-only)';
            P.T = 283.15;
            P.Q_blood = 0.20 / 60 / 1000;
            P.Q_gas   = 1.0  / 60 / 1000;
            P.FiO2    = 1.0;
            P.Hb_g_dL = 0;
            P.c_Hb    = 0;
            P.PO2_blood_in  = 20 * 133.322;
            P.PCO2_blood_in = 20 * 133.322;
            P.P_blood_in    = 101325 + 3 * 133.322;
            P.PV_pressure_target = 3 * 133.322;
            P.HA_pressure_target = NaN;

        case 'NMP'
            P.mode = 'NMP';
            P.T = 310.15;
            P.Q_blood = 0.80 / 60 / 1000;
            P.Q_gas   = 2.0  / 60 / 1000;
            P.FiO2    = 0.40;
            P.Hb_g_dL = 15;
            P.c_Hb    = 150 / 64500 * 1000;
            P.PO2_blood_in  = 40 * 133.322;
            P.PCO2_blood_in = 45 * 133.322;
            P.P_blood_in    = 101325 + 8 * 133.322;
            P.PV_pressure_target = 8 * 133.322;
            P.HA_pressure_target = 60 * 133.322;

        case 'FX15_BENCH'
            P.mode = 'FX15 benchmark';
            P.T = 310.15;
            P.Q_blood = 4.0 / 60 / 1000;
            P.Q_gas   = 4.0 / 60 / 1000;
            P.FiO2    = 1.0;
            P.Hb_g_dL = 15;
            P.c_Hb    = 150 / 64500 * 1000;
            P.PO2_blood_in  = 40 * 133.322;
            P.PCO2_blood_in = 45 * 133.322;
            P.P_blood_in    = 101325 + 100 * 133.322;
            P.PV_pressure_target = NaN;
            P.HA_pressure_target = NaN;

        otherwise
            error('Unknown mode');
    end

    if P.c_Hb > 0
        SO2_in = hill_SO2(P.PO2_blood_in, P);
    else
        SO2_in = 0;
    end

    P.C_O2_venous = P.alpha_O2 * P.PO2_blood_in + 1.34e-2 * P.c_Hb * SO2_in;
    P.Q_gas_fiber = P.Q_gas / P.N_fibers;

    DK_O2  = (P.d_pore/3) * sqrt(8*P.R*P.T/(pi*P.M_O2));
    DK_CO2 = (P.d_pore/3) * sqrt(8*P.R*P.T/(pi*P.M_CO2));

    P.D_eff_O2  = (P.eps_m/P.tau_m) / (1/P.D_O2_N2  + 1/DK_O2);
    P.D_eff_CO2 = (P.eps_m/P.tau_m) / (1/P.D_CO2_N2 + 1/DK_CO2);

    P.k_b_O2  = compute_Sh(P,'O2')  * P.D_O2_pl  / P.d_o;
    P.k_b_CO2 = compute_Sh(P,'CO2') * P.D_CO2_pl / P.d_o;

    P.Kov_O2  = compute_Kov(P,'O2');
    P.Kov_CO2 = compute_Kov(P,'CO2');
end

function animate_transition(nFrames, pause_s)
    figure('Name','Figure 4 - HOPE to NMP Transition','Position',[1220 60 700 680]);

    for i = 1:nFrames
        alpha = (i-1)/(nFrames-1);
        Pt = build_transition_params(alpha);
        S = run_case_from_params(Pt);

        if alpha < 0.05
            modeLabel = 'HOPE';
        elseif alpha > 0.95
            modeLabel = 'NMP';
        else
            modeLabel = 'HOPE to NMP transition';
        end

        subplot(2,2,1);
        cla;
        plot(S.z_L1*100, S.PO2_gas/133.322, 'r-', 'LineWidth', 2); hold on;
        plot(S.z_L1*100, S.PO2_bl/133.322,  'b--', 'LineWidth', 2);
        xlabel('Axial Position (cm)');
        ylabel('P_{O_2} (mmHg)');
        title('Axial Oxygen Profile');
        legend('Gas lumen','Perfusate/blood','Location','best');
        grid on; ylim([0 800]);

        subplot(2,2,2);
        cla;
        plot(S.z_L1*100, S.PCO2_gas/133.322, 'r-', 'LineWidth', 2); hold on;
        plot(S.z_L1*100, S.PCO2_bl/133.322,  'b--', 'LineWidth', 2);
        xlabel('Axial Position (cm)');
        ylabel('P_{CO_2} (mmHg)');
        title('Axial Carbon Dioxide Profile');
        legend('Gas lumen','Perfusate/blood','Location','best');
        grid on;

        subplot(2,2,3);
        cla;
        if S.P.c_Hb > 1e-8
            plot(S.z_L1*100, S.SO2_bl*100, 'b-', 'LineWidth', 2.5); hold on;
            yline(99,'--k','Target saturation');
            xlabel('Axial Position (cm)');
            ylabel('S_{HbO_2} (%)');
            title('Blood O_2 Saturation');
            grid on; ylim([0 102]);
        else
            axis off;
            text(0.05,0.72,'Acellular perfusate region','FontSize',14);
            text(0.05,0.52,sprintf('Carrier level = %.2f g/dL Hb equiv.', S.P.Hb_g_dL),'FontSize',13);
            text(0.05,0.32,sprintf('Current mode: %s', modeLabel),'FontSize',13);
        end

        subplot(2,2,4);
        cla;
        axis off;
        text(0.05,0.82,modeLabel,'FontSize',16,'FontWeight','bold');
        text(0.05,0.62,sprintf('alpha = %.2f', alpha),'FontSize',14);
        text(0.05,0.47,sprintf('Temperature = %.1f C', S.P.T - 273.15),'FontSize',13);
        text(0.05,0.34,sprintf('Blood flow = %.3f L/min', S.P.Q_blood*60*1000),'FontSize',13);
        text(0.05,0.21,sprintf('Gas flow = %.3f L/min', S.P.Q_gas*60*1000),'FontSize',13);
        text(0.05,0.08,sprintf('FiO2 = %.2f', S.P.FiO2),'FontSize',13);

        drawnow;
        pause(pause_s);
    end
end

function P = build_transition_params(alpha)
    PH = build_params('HOPE');
    PN = build_params('NMP');

    P = PN;
    P.mode = sprintf('Transition alpha = %.2f', alpha);

    P.T             = lerp(PH.T,             PN.T,             alpha);
    P.Q_blood       = lerp(PH.Q_blood,       PN.Q_blood,       alpha);
    P.Q_gas         = lerp(PH.Q_gas,         PN.Q_gas,         alpha);
    P.FiO2          = lerp(PH.FiO2,          PN.FiO2,          alpha);
    P.PO2_blood_in  = lerp(PH.PO2_blood_in,  PN.PO2_blood_in,  alpha);
    P.PCO2_blood_in = lerp(PH.PCO2_blood_in, PN.PCO2_blood_in, alpha);
    P.P_blood_in    = lerp(PH.P_blood_in,    PN.P_blood_in,    alpha);
    P.Hb_g_dL       = lerp(PH.Hb_g_dL,       PN.Hb_g_dL,       alpha);
    P.c_Hb          = lerp(PH.c_Hb,          PN.c_Hb,          alpha);

    if isnan(PH.PV_pressure_target)
        P.PV_pressure_target = PN.PV_pressure_target;
    else
        P.PV_pressure_target = lerp(PH.PV_pressure_target, PN.PV_pressure_target, alpha);
    end

    if isnan(PH.HA_pressure_target)
        P.HA_pressure_target = alpha * PN.HA_pressure_target;
    else
        P.HA_pressure_target = lerp(PH.HA_pressure_target, PN.HA_pressure_target, alpha);
    end

    if P.c_Hb > 0
        SO2_in = hill_SO2(P.PO2_blood_in, P);
    else
        SO2_in = 0;
    end

    P.C_O2_venous = P.alpha_O2 * P.PO2_blood_in + 1.34e-2 * P.c_Hb * SO2_in;
    P.Q_gas_fiber = P.Q_gas / P.N_fibers;

    DK_O2  = (P.d_pore/3) * sqrt(8*P.R*P.T/(pi*P.M_O2));
    DK_CO2 = (P.d_pore/3) * sqrt(8*P.R*P.T/(pi*P.M_CO2));

    P.D_eff_O2  = (P.eps_m/P.tau_m) / (1/P.D_O2_N2  + 1/DK_O2);
    P.D_eff_CO2 = (P.eps_m/P.tau_m) / (1/P.D_CO2_N2 + 1/DK_CO2);

    P.k_b_O2  = compute_Sh(P,'O2')  * P.D_O2_pl  / P.d_o;
    P.k_b_CO2 = compute_Sh(P,'CO2') * P.D_CO2_pl / P.d_o;

    P.Kov_O2  = compute_Kov(P,'O2');
    P.Kov_CO2 = compute_Kov(P,'CO2');
end

function x = lerp(x0, x1, a)
    x = (1-a)*x0 + a*x1;
end

function Sh = compute_Sh(P, gas)
    u_s = P.Q_blood / (pi*(P.d_o/2)^2 * P.N_fibers);
    Re  = u_s * P.d_o / P.nu_blood;

    if strcmp(gas,'O2')
        Sc = P.mu_blood / (P.rho_blood * P.D_O2_pl);
    else
        Sc = P.mu_blood / (P.rho_blood * P.D_CO2_pl);
    end

    Sh = 0.09 * Re^0.59 * Sc^0.38;
    Sh = max(Sh, 0.1);
end

function Kov = compute_Kov(P, gas)
    if strcmp(gas,'O2')
        k_b   = P.k_b_O2;
        D_eff = P.D_eff_O2;
        alpha = P.alpha_O2;
    else
        k_b   = P.k_b_CO2;
        D_eff = P.D_eff_CO2;
        alpha = P.alpha_CO2;
    end

    R_blood = 1 / (k_b * alpha);
    R_mem   = P.delta_m / (D_eff * alpha);
    Kov     = 1 / (R_blood + R_mem);
end

function dy = rhs_L1(~, y, P)
    PO2g  = max(y(2), 0);
    PCO2g = max(y(3), 0);
    PO2b  = max(y(4), 0);
    PCO2b = max(y(5), 0);

    J_O2  = P.Kov_O2  * (PO2g - PO2b);
    J_CO2 = P.Kov_CO2 * (PCO2b - PCO2g);

    flux_O2_z  = J_O2  * P.N_fibers * pi * P.d_o;
    flux_CO2_z = J_CO2 * P.N_fibers * pi * P.d_o;

    dPO2g  = -flux_O2_z  * P.R * P.T / P.Q_gas;
    dPCO2g =  flux_CO2_z * P.R * P.T / P.Q_gas;
    dP_gas = -(128 * P.mu_gas * P.Q_gas_fiber / (pi * P.d_i^4));

    if P.c_Hb > 0
        dS_dP  = dHill_dPO2(PO2b, P);
        cap_O2 = P.alpha_O2 + 1.34e-2 * P.c_Hb * dS_dP;
        dSO2   = dS_dP * (flux_O2_z / (P.Q_blood * cap_O2));
    else
        cap_O2 = P.alpha_O2;
        dSO2   = 0;
    end

    cap_CO2 = P.alpha_CO2;
    dPO2b  =  flux_O2_z  / (P.Q_blood * cap_O2);
    dPCO2b = -flux_CO2_z / (P.Q_blood * cap_CO2);

    dy = [dP_gas; dPO2g; dPCO2g; dPO2b; dPCO2b; dSO2];
end

function S = hill_SO2(PO2, P)
    if nargin < 2
        P50 = 26 * 133.322;
        nH  = 2.7;
    else
        P50 = P.P50;
        nH  = P.n_H;
    end

    PO2 = max(PO2, 0);
    x   = (PO2 / P50).^nH;
    S   = x ./ (1 + x);
end

function dS = dHill_dPO2(PO2, P)
    PO2 = max(PO2, 1e-3);
    x   = (PO2 / P.P50).^P.n_H;
    dS  = P.n_H .* x ./ (PO2 .* (1 + x).^2);
    dS  = max(dS, 0);
end