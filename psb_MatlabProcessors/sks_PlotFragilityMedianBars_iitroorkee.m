clear;
clc;
close all;

%% Fragility median (bars) with 16-84% range (whiskers) for two buildings, gain in median labelled
% Fragility functions based on Porter et al. (2007): MIDR = 1% [IO], 2% [LS], 4% [CP];
% Collapse fragility parameters derived from MSA results.
%   bar      = median theta                      -> P(LS >= ls_i | Sa) = 0.50
%   whiskers = theta*exp(-beta), theta*exp(+beta) -> P = Phi(-1) = 0.16 and Phi(+1) = 0.84
%   label    = (theta_CProp / theta_C2016 - 1)*100, gain in median of the proposed design

% Paths
currentFolder = pwd;
projectFolder = fileparts(currentFolder);

% Output folder
outputFolder = fullfile(projectFolder, 'Output', 'AllDamageStatesFragility');
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end


%% Input
buildingIdList    = [35053, 46053];
buildingLabelList = {'5S-C2016', '5S-CProp'};

thetaList = [0.32, 0.67, 1.25, 1.52;                % 35053 (5S-C2016), as per excel data 30 july 2026
             0.35, 0.72, 1.54, 2.05];               % 46053 (5S-CProp)
betaList  = [0.52, 0.53, 0.51, 0.48;
             0.55, 0.58, 0.56, 0.46];

limitStateLabelList = {'IO', 'LS', 'CP', 'Collapse'};

% Same limit-state colours as the fragility-curve plot (sks_PlotFragilityCurvesWithHazardLevels)
limitStateColorOrder = [ ...
    0.00 0.00 1.00;   % Blue (IO)
    1.00 0.00 1.00;   % Magenta (LS)
    0.00 0.00 0.00;   % Black (CP)
    1.00 0.00 0.00];  % Red (Collapse)
% Building shown as in the curves plot: dashed = 5S-C2016 (light tint of the colour, dashed outline), solid = 5S-CProp (full colour)
barOffsetFromTick = 0.18;                           % bar centre = limit-state tick -/+ this
barHalfWidth      = 0.15;
barOutlineWidth   = 2.0;
tintFractionC2016 = 0.45;                          % 2016 fill = 45% colour + 55% white
whiskerColorList  = [0.00 0.00 0.00;                % black on the light 2016 bars
                     0.50 0.50 0.50];               % grey on the full-colour CProp bars (CP bar is black)


%% Calculations
numberOfBuildings   = numel(buildingIdList);
numberOfLimitStates = size(thetaList, 2);

lowerWhiskerSa = thetaList .* exp(-betaList);       % 16% value, g
upperWhiskerSa = thetaList .* exp( betaList);       % 84% value, g
gainInMedianPercent = (thetaList(2, :) ./ thetaList(1, :) - 1) * 100;

% Print the numbers that go on the plot
fprintf('\n%-10s %-9s %8s %6s %8s %10s %10s\n', 'Building', 'LS', 'theta(g)', 'beta', 'exp(b)', '16% (g)', '84% (g)');
for buildingIndex = 1:numberOfBuildings
    for limitStateIndex = 1:numberOfLimitStates
        fprintf('%-10s %-9s %8.2f %6.2f %8.3f %10.3f %10.3f\n', buildingLabelList{buildingIndex}, limitStateLabelList{limitStateIndex}, ...
            thetaList(buildingIndex, limitStateIndex), betaList(buildingIndex, limitStateIndex), exp(betaList(buildingIndex, limitStateIndex)), ...
            lowerWhiskerSa(buildingIndex, limitStateIndex), upperWhiskerSa(buildingIndex, limitStateIndex));
    end
end
fprintf('\n%-9s %12s\n', 'LS', 'Gain (%)');
for limitStateIndex = 1:numberOfLimitStates
    fprintf('%-9s %+12.1f\n', limitStateLabelList{limitStateIndex}, gainInMedianPercent(limitStateIndex));
end


%% Plot
figure('Position', [100 100 1000 750]);
hold on;

% Bars drawn as patches, so each bar takes its limit-state colour and the 2016 bar can have a dashed outline
barCentreX = zeros(numberOfBuildings, numberOfLimitStates);
for buildingIndex = 1:numberOfBuildings
    for limitStateIndex = 1:numberOfLimitStates
        barCentreX(buildingIndex, limitStateIndex) = limitStateIndex + (2*buildingIndex - 3) * barOffsetFromTick;
        barCornersX = barCentreX(buildingIndex, limitStateIndex) + [-1 1 1 -1] * barHalfWidth;
        barCornersY = [0 0 1 1] * thetaList(buildingIndex, limitStateIndex);
        limitStateColor = limitStateColorOrder(limitStateIndex, :);
        if buildingIndex == 1
            tintColor = tintFractionC2016 * limitStateColor + (1 - tintFractionC2016) * [1 1 1];
            patch(barCornersX, barCornersY, tintColor, 'EdgeColor', limitStateColor, 'LineStyle', '--', 'LineWidth', barOutlineWidth, 'HandleVisibility', 'off');
        else
            patch(barCornersX, barCornersY, limitStateColor, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        end
    end
end

% Whiskers at the bar centres (errorbar takes the distance below and above the median)
for buildingIndex = 1:numberOfBuildings
    errorbar(barCentreX(buildingIndex, :), thetaList(buildingIndex, :), ...
        thetaList(buildingIndex, :) - lowerWhiskerSa(buildingIndex, :), ...
        upperWhiskerSa(buildingIndex, :) - thetaList(buildingIndex, :), ...
        'LineStyle', 'none', 'Color', whiskerColorList(buildingIndex, :), 'LineWidth', 1.5, 'CapSize', 12, 'HandleVisibility', 'off');
end

% Gain label above the taller whisker of each limit state (raised to leave room for the dispersion labels on the caps)
for limitStateIndex = 1:numberOfLimitStates
    labelY = max(upperWhiskerSa(:, limitStateIndex)) + 0.30;
    text(limitStateIndex, labelY, sprintf('$+%.1f\\%%$', gainInMedianPercent(limitStateIndex)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'latex');
end

xticks(1:numberOfLimitStates);
xticklabels(limitStateLabelList);
xlim([0.4, numberOfLimitStates + 0.6]);
ylim([0 4]);
yticks(0:0.5:4);

xlabel('Limit state, $ls_i$', 'Interpreter', 'latex');
ylabel('$Sa_{\mathrm{geoM}}(0.71\,\mathrm{s})$ $(\mathrm{g})$', 'Interpreter', 'latex');

% Legend: building only (colour = limit state is read from the x-axis), dummy NaN patches carry the entries
legendHandles = gobjects(1, numberOfBuildings);
legendHandles(1) = patch(NaN, NaN, tintFractionC2016 * [0.3 0.3 0.3] + (1 - tintFractionC2016) * [1 1 1], 'EdgeColor', [0.3 0.3 0.3], 'LineStyle', '--', 'LineWidth', barOutlineWidth);
legendHandles(2) = patch(NaN, NaN, [0.3 0.3 0.3], 'EdgeColor', 'none');
legend(legendHandles, buildingLabelList, 'Interpreter', 'latex');
sks_figureFormat('powerpoint')

% sks_figureFormat puts every legend at northeast; move it here after formatting
legendHandle = findobj(gcf, 'Type', 'Legend');
legendHandle.Location = 'northwest';
set(gca, 'XGrid', 'off', 'TickLabelInterpreter', 'latex');

% Median value inside each bar, near its base (the whisker runs through the bar top, so the base stays clear).
% Added after sks_figureFormat, which would otherwise reset every text to its own font size.
medianLabelY        = 0.02;                         % g, just above the x-axis, kept below the lowest whisker cap (0.19 g at IO)
medianLabelFontSize = 13;
medianLabelColorList = {'k', 'w'};                 % light 2016 bar: black text; full-colour CProp bar: white
for buildingIndex = 1:numberOfBuildings
    for limitStateIndex = 1:numberOfLimitStates
        if strcmp(medianLabelColorList{buildingIndex}, 'limitState')
            medianLabelColor = limitStateColorOrder(limitStateIndex, :);
        else
            medianLabelColor = medianLabelColorList{buildingIndex};
        end
        text(barCentreX(buildingIndex, limitStateIndex), medianLabelY, sprintf('%.2f', thetaList(buildingIndex, limitStateIndex)), ...
            'Color', medianLabelColor, 'FontSize', medianLabelFontSize, 'FontName', 'Times New Roman', ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'latex');
    end
end

% Dispersion just above each upper whisker cap, in the limit-state colour (whisker length is set by beta, so the label sits on it).
% Number only: "beta = 0.52" is wider than the bar spacing and the IO labels overlap; one note below the legend names them.
dispersionLabelGap = 0.03;                          % g, above the cap
for buildingIndex = 1:numberOfBuildings
    for limitStateIndex = 1:numberOfLimitStates
        text(barCentreX(buildingIndex, limitStateIndex), upperWhiskerSa(buildingIndex, limitStateIndex) + dispersionLabelGap, ...
            sprintf('%.2f', betaList(buildingIndex, limitStateIndex)), ...
            'Color', limitStateColorOrder(limitStateIndex, :), 'FontSize', medianLabelFontSize, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'latex');
    end
end
legendPosition = legendHandle.Position;             % normalised figure units
annotation('textbox', [legendPosition(1), legendPosition(2) - 0.12, 0.3, 0.1], ...
    'String', {'In bar: $\hat{\theta}$ $(\mathrm{g})$', 'Above whisker: $\hat{\beta}_{\ln}$'}, ...
    'Interpreter', 'latex', 'FontSize', medianLabelFontSize, 'EdgeColor', 'none', 'VerticalAlignment', 'top');


%% Export Figure
figName = sprintf('FragilityMedianBars_16_84_BldgID_%d_%d', buildingIdList(1), buildingIdList(2));

oldFolder = pwd;
cd(outputFolder)

sks_figureExport(figName)

cd(oldFolder)
