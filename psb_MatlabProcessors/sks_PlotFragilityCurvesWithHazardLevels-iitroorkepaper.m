clear;
clc;
close all;

%% Fragility curves of all limit states for two buildings, with the 475-yr and 2475-yr hazard levels
% Fragility functions based on Porter et al. (2007): MIDR = 1% [IO], 2% [LS], 4% [CP];
% Collapse fragility parameters derived from MSA results.
% Line style separates the buildings, colour separates the limit states (same colour order as the IDA/MSA plots).

% Paths
currentFolder = pwd;
projectFolder = fileparts(currentFolder);

% Output folder
outputFolder = fullfile(projectFolder, 'Output', 'AllDamageStatesFragility');
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end


%% Input
im = linspace(0.01, 10, 1000);

buildingIdList    = [35053, 46053];
buildingLabelList = {'5S-C2016', '5S-CProp'};
buildingLineStyle = {'--', '-'};                    % dashed = C2016, solid = CProp

thetaList = [0.32, 0.67, 1.25, 1.52;                % 35053 (5S-C2016), as per excel data 30 july 2026
             0.35, 0.72, 1.54, 2.05];               % 46053 (5S-CProp)
betaList  = [0.52, 0.53, 0.51, 0.48;
             0.55, 0.58, 0.56, 0.46];

limitStateLabelList = {'$\mathrm{IO}$', '$\mathrm{LS}$', '$\mathrm{CP}$', '$\mathrm{Collapse}$'};

% Hazard levels at T1 = 0.71 s
returnPeriodList = [475, 2475];                     % years
saHazardList     = [0.70, 1.06];                    % Sa(T1) in g
hazardLabelY     = [0.68, 0.53];                    % label centre beside each line, in the gap between curves on its left
hazardLineColor  = [0.00 0.60 0.00];               % green, 6th colour of lineColorLIST in sks_plotCombinedPushover.m

% Custom colors (keep same everywhere)
limitStateColorOrder = [ ...
    0.00 0.00 1.00;   % Blue (IO)
    1.00 0.00 1.00;   % Magenta (LS)
    0.00 0.00 0.00;   % Black (CP)
    1.00 0.00 0.00];  % Red (Collapse)


%% Plot
figure('Position', [100 100 1000 750]);
hold on;

% Hazard levels as grey vertical lines (drawn first, so the curves sit on top)
for hazardIndex = 1:numel(saHazardList)
    xline(saHazardList(hazardIndex), '-', 'Color', hazardLineColor, 'LineWidth', 1.5, 'HandleVisibility', 'off');
    text(saHazardList(hazardIndex), hazardLabelY(hazardIndex), ...
        sprintf('$Sa_{%d}(0.71\\,\\mathrm{s})$', returnPeriodList(hazardIndex)), ...
        'Color', hazardLineColor, 'Rotation', 90, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'Interpreter', 'latex');                                % 'bottom' with Rotation 90 puts the text just left of the line
end

% Fragility curves
for buildingIndex = 1:numel(buildingIdList)
    for limitStateIndex = 1:size(thetaList, 2)
        theta = thetaList(buildingIndex, limitStateIndex);
        beta  = betaList(buildingIndex, limitStateIndex);
        probabilityOfExceedance = normcdf(log(im ./ theta) ./ beta);
        plot(im, probabilityOfExceedance, buildingLineStyle{buildingIndex}, ...
            'LineWidth', 3.0, 'Color', limitStateColorOrder(limitStateIndex, :), 'HandleVisibility', 'off');
    end
end

% Legend: colour = limit state, line style = building (dummy NaN lines carry the legend entries)
legendHandles = gobjects(0);
legendText    = {};
for limitStateIndex = 1:size(thetaList, 2)
    legendHandles(end+1) = plot(NaN, NaN, '-', 'LineWidth', 3.0, 'Color', limitStateColorOrder(limitStateIndex, :)); %#ok<SAGROW>
    legendText{end+1}    = limitStateLabelList{limitStateIndex};                                                    %#ok<SAGROW>
end
for buildingIndex = 1:numel(buildingIdList)
    legendHandles(end+1) = plot(NaN, NaN, buildingLineStyle{buildingIndex}, 'LineWidth', 2.0, 'Color', [0.3 0.3 0.3]); %#ok<SAGROW>
    legendText{end+1}    = buildingLabelList{buildingIndex};                                     %#ok<SAGROW>
end

xlabel('${im} \equiv Sa_{\mathrm{geoM}}(0.71\,\mathrm{s})\,(\mathrm{g})$', 'Interpreter', 'latex');
ylabel('$\Pr(LS \ge ls_i \mid IM = im)$', 'Interpreter', 'latex');

% Axis limits and ticks
xlim([0 3]);
ylim([0 1]);
xticks(0:0.5:3);
yticks(0:0.2:1);

grid on;
legend(legendHandles, legendText, 'Interpreter', 'latex');
sks_figureFormat('powerpoint')

% sks_figureFormat puts every legend at northeast; move it here after formatting
legendHandle = findobj(gcf, 'Type', 'Legend');
legendHandle.Location      = 'southeast';
legendHandle.ItemTokenSize = [40, 18];   % longer line sample so dashed/solid can be told apart


%% Export Figure
figName = sprintf('FragilityCurves_AllLimitStates_HazardLevels_BldgID_%d_%d', buildingIdList(1), buildingIdList(2));

oldFolder = pwd;
cd(outputFolder)

sks_figureExport(figName)

cd(oldFolder)
