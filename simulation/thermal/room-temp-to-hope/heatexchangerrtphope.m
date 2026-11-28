%  Room Temp to HOPE Cooling Phase - NTU-Effectiveness Method | Parameters updated from Omni calculator



V_blood_L  = 4;                         
rho_blood  = 1.05;                      
m_blood    = V_blood_L * rho_blood;    
Cp_blood   = 3617;                      

% Mass flow rates
mdot_blood = (4.0 / 60) * rho_blood;   
mdot_water = (15.0 / 60) * 1.0;        
Cp_water   = 4182;                      

% Heat capacity rates (from Omni)
Ch   = mdot_blood * Cp_blood;          
Cc   = mdot_water * Cp_water;           % water  = 1045.3
Cmax = Cc;                              % 1045.3
Cmin = Ch;                              % 253.2  W/K
Cr   = Cmin / Cmax;                     

% Temperatures — COOLING direction
T0        = 22;                         % room temp
T_target  = 4;                          % HOPE target 
ramp_rate = -0.5;                       % cooling rate 

Thi = 22;                               % hot (p) inlet 
Tho = 12.35;                            % hot outlet from Omni
Tci = 4;                                % cold (water) inlet 
Tco = 6.34;                             % cold (water) outlet — from Omni

% NTU-Effectiveness values from Omni
q    = 2442.07;                         % actual heat transfer rate [W]
epsi = 0.54;                            % effectiveness
NTU  = 0.829;                           % NTU
U    = NTU * Cmin / 0.14;              % back-calculated U = ~1499 W/m2K

A_fx15     = 0.14;                      
flow_range = [0.5 5.0];                % FX15 blood flow operating range


t_total_min = abs(T_target - T0) / abs(ramp_rate);   % = 36 min
t = linspace(0, t_total_min, 300);                    
T_linear = T0 + ramp_rate * t;                        


Q_required = m_blood * Cp_blood * (abs(ramp_rate) / 60);  

% Uncertainty
Tco_unc    = 0.5;
q_unc_frac = 0.10;

Q_low  = Q_required * (1 - q_unc_frac);
Q_high = Q_required * (1 + q_unc_frac);

t_total_low  = m_blood * Cp_blood * abs(T_target - T0) / Q_high / 60;
t_total_high = m_blood * Cp_blood * abs(T_target - T0) / Q_low  / 60;


set(groot,'defaultAxesFontName','Times New Roman');
set(groot,'defaultTextFontName','Times New Roman');

set(groot,'defaultAxesFontSize',14);
set(groot,'defaultTextFontSize',14);

set(groot,'defaultLineLineWidth',2.5);

f = figure( ...
    'Color','w', ...
    'Position',[50 50 1700 950]);

tl = tiledlayout(2,3, ...
    'TileSpacing','loose', ...
    'Padding','loose');

title(tl,'FX15 Cooling Performance Analysis', ...
    'FontSize',18,'FontWeight','bold');


% 1) Controlled circuit COOLING ramp

nexttile;
hold on;

% Sensitivity band — cooling downward
T_band_fast = T0 + (T_target - T0) * (t / t_total_low);
T_band_slow = T0 + (T_target - T0) * (t / t_total_high);
fill([t fliplr(t)], [T_band_fast fliplr(T_band_slow)], ...
     [0.88 0.93 1.00], 'EdgeColor','none', 'FaceAlpha',0.7);

plot(t, T_linear, 'b-', 'LineWidth', 2.5);

% HOPE clinical thresholds
yline(4,  '--', '4 ^oC HOPE target',  'Color', [0.8 0 0],    'LineWidth', 1.5);
yline(6,  ':',  '6 ^oC upper limit',   'Color', [0.6 0 0.6],  'LineWidth', 1.5);
yline(10, '--', '10 ^oC warning',       'Color', [0.1 0.5 0.1],'LineWidth', 1.5);

xlabel('Time (min)');
ylabel('Bulk Perfusate temperature (^oC)');
title('Controlled 4 L circuit cooling — Room Temp to HOPE');
legend('Sensitivity band (\pm10% Q)', 'Protocol: -0.5 ^oC/min', 'Location', 'northeast');
grid on; box on;
xlim([0 t_total_min]);
ylim([T_target - 2, T0 + 2]);


% 4) Time-to-target sensitivity

nexttile;
q_scale        = linspace(0.6, 1.4, 100);
Q_test         = Q_required * q_scale;
t_target_curve = m_blood * Cp_blood * abs(T_target - T0) ./ Q_test / 60;

plot(Q_test/1000, t_target_curve, 'k-'); hold on;
plot(Q_required/1000, t_total_min, 'bo', 'MarkerFaceColor', 'b');
plot(q/1000, m_blood * Cp_blood * abs(T_target - T0) / q / 60, ...
     'ro', 'MarkerFaceColor', 'r');

xlabel('Applied cooling power (kW)');
ylabel('Time to 4 ^oC (min)');
title('Sensitivity of cool-down time to power');
legend('Model sensitivity','Protocol point','Omni q point','Location','northeast');
grid on; box on;



% Figure 2: Performance Factor Validation vs Terumo Literature


nexttile;
flow_your = 4.0;
perf_your = epsi;   % 0.54 from Omni — Room Temp to HOPE

% Literature curve digitised from Terumo FX15 data
flow_lit = [0.5  1.0  1.5  2.0  2.5  3.0  3.5  4.0  4.5  5.0];
perf_lit = [0.82 0.78 0.74 0.70 0.67 0.64 0.62 0.60 0.58 0.56];

plot(flow_lit, perf_lit, 'r-o', ...
    'LineWidth', 2.5, ...
    'MarkerSize', 7, ...
    'MarkerFaceColor', 'r', ...
    'DisplayName', 'Terumo FX15 literature');
hold on;

errorbar(flow_your, perf_your, 0.03, ...
    'bo', ...
    'LineWidth', 2.2, ...
    'MarkerSize', 10, ...
    'MarkerFaceColor', 'b', ...
    'CapSize', 10, ...
    'DisplayName', 'Room Temp \rightarrow HOPE (\epsilon = 0.54)');

xline(4.0, '--k', '4.0 L/min', 'LineWidth', 1.5);
yline(0.60, '--r', 'Terumo at 4.0 L/min', 'LineWidth', 1.5);

xlabel('Perfusate flow rate (L/min)', 'FontSize', 13, 'FontWeight', 'bold');
ylabel('Heat exchanger performance factor, \epsilon', 'FontSize', 13, 'FontWeight', 'bold');
title('Effectiveness vs Terumo FX15 data — Room Temp to HOPE cooling', ...
    'FontSize', 14, 'FontWeight', 'bold');
legend('Terumo FX15 literature', ...
       'Room Temp \rightarrow HOPE (\epsilon = 0.54)', ...
       'FX15 target band', ...
       'Location', 'northeast');
grid on; box on;
xlim([0.4 5.2]);
ylim([0.45 0.85]);

text(2.8, 0.475, ...
    sprintf('Difference at 4.0 L/min = %.2f', abs(0.60 - perf_your)), ...
    'FontSize', 11, 'BackgroundColor', 'w');

exportgraphics(gcf, 'FX15_RoomTemp_HOPE_performance.png', 'Resolution', 400);