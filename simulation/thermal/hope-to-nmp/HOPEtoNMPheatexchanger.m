% FX15 Heat Transfer Analysis 

% Inputs from Omni + FX15

V_blood_L = 4;                 % total circuit blood volume
rho_blood = 1.05;              % blood density 
m_blood = V_blood_L * rho_blood; % [kg]
Cp_blood = 3617;               % [J/kg.K]

T0 = 4;                        % initial blood temp 
T_target = 37;                 % target temp 
ramp_rate = 0.5;               % required safe ram

Tci = 4;                       % cold inlet 
Tco = 8.25;                    % cold outlet
Thi = 37;                      % hot inlet
Tho = 19.67;                   % hot outlet from Omni

q = 1275.27;                   
epsi = 0.56;                   % effectiveness
NTU = 0.893;
Cmax = 300.2;                  
Cmin = 62.73;                  
Cr = 0.21;

A_fx15 = 0.14;                 % FX15 heat exchanger area
flow_range = [0.5 5.0];        % FX15 blood flow range


t_total_min = (T_target - T0)/ramp_rate;      % 66 min
t = linspace(0,t_total_min,300);              % min
T_linear = T0 + ramp_rate*t;                  % controlled clinical ramp

Q_required = m_blood * Cp_blood * (ramp_rate/60);  % W needed for 0.5 C/min

% Uncertainty assumptions for sensitivity band
Tco_unc = 0.5;                 % +/- 0.5 C assumed outlet uncertainty
q_unc_frac = 0.10;             % +/- 10% assumed q uncertainty

Q_low = Q_required*(1-q_unc_frac);
Q_high = Q_required*(1+q_unc_frac);

% Time-to-target sensitivity from power uncertainty
t_total_low = m_blood*Cp_blood*(T_target-T0)/Q_high/60;   % min
t_total_high = m_blood*Cp_blood*(T_target-T0)/Q_low/60;   % min


f = figure('Color','w','Position',[80 80 1450 900]);
tiledlayout(2,3,'TileSpacing','compact','Padding','compact');

set(groot,'defaultAxesFontName','Times New Roman');
set(groot,'defaultTextFontName','Times New Roman');
set(groot,'defaultAxesFontSize',12);
set(groot,'defaultLineLineWidth',2);


% 1) Controlled circuit warming

nexttile;
hold on;
fill([t fliplr(t)], ...
     [T0 + (T_target-T0)*(t/t_total_high), fliplr(T0 + (T_target-T0)*(t/t_total_low))], ...
     [0.88 0.93 1.00], 'EdgeColor','none', 'FaceAlpha',0.7);
plot(t,T_linear,'b-','LineWidth',2.5);
yline(36.5,'--','36.5 ^oC','Color',[0.1 0.5 0.1],'LineWidth',1.5);
yline(36.8,':','36.8 ^oC','Color',[0.6 0 0.6],'LineWidth',1.5);
yline(37,'--','37 ^oC','Color',[0.8 0 0],'LineWidth',1.5);
xlabel('Time (min)');
ylabel('Bulk Perfusate temperature (^oC)');
title('Controlled 4 L circuit warming');
legend('Sensitivity band (\pm10% Q)','Protocol: 0.5 ^oC/min','Location','southeast');
grid on; box on;
xlim([0 t_total_min]);



% 4) Time-to-target sensitivity

nexttile;
q_scale = linspace(0.6,1.4,100);
Q_test = Q_required*q_scale;
t_target_curve = m_blood*Cp_blood*(T_target-T0)./Q_test/60;
plot(Q_test/1000,t_target_curve,'k-');
hold on;
plot(Q_required/1000,t_total_min,'bo','MarkerFaceColor','b');
plot(q/1000,m_blood*Cp_blood*(T_target-T0)/q/60,'ro','MarkerFaceColor','r');
xlabel('Applied heating power (kW)');
ylabel('Time to 37 ^oC (min)');
title('Sensitivity of warm-up time to power');
legend('Model sensitivity','Protocol point','Omni q point','Location','northeast');
grid on; box on;



% Graph --> FX15 Performance Factor Validation vs Literature
nexttile;
% Analysis point
flow_your = 4.0;       
perf_your = 0.56;      % calculated effectiveness/performance factor

% Approximate literature points digitized from Terumo graph
flow_lit = [0.5 1.0 1.5 2.0 2.5 3.0 3.5 4.0 4.5 5.0];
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
    'DisplayName', 'Your result');

xline(4.0, '--k', '4.0 L/min', 'LineWidth', 1.5);
yline(0.60, '--r', 'Terumo at 4.0 L/min', 'LineWidth', 1.5);

xlabel('Perfusate flow rate (L/min)', 'FontSize', 13, 'FontWeight', 'bold');
ylabel('Heat exchanger performance factor, \epsilon', 'FontSize', 13, 'FontWeight', 'bold');
title('Comparison of calculated effectiveness with Terumo FX15 data', ...
    'FontSize', 14, 'FontWeight', 'bold');
legend('Terumo FX15 literature', ...
       ' HOPE \rightarrow NMP (\epsilon = 0.56)', ...
       'FX15 target band', ...
       'Location', 'northeast')
grid on; box on;
xlim([0.4 5.2]);
ylim([0.5 0.85]);

text(3.2, 0.535, sprintf('Difference at 4.0 L/min = %.2f', abs(0.60 - perf_your)), ...
    'FontSize', 11, 'BackgroundColor', 'w');

exportgraphics(gcf, 'FX15_performance_factor_comparison.png', 'Resolution', 400);
