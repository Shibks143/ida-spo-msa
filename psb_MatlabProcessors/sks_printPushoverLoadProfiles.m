function floorProfileTable = sks_printPushoverLoadProfiles(fileName, pushoverPatternLIST, floorMassLIST, floorHeightLIST, modeShapeLIST, parabolicStiffnessForceOnFloors)
% ===============================================
% (27-Nov-2026) Shivakumar K S, IIT Madras
% Prints the pushover lateral load profiles of one building (floor table) to the command window.
%
% Inputs (all rows ROOF FIRST, as returned by sks_computePushoverPatterns):
%   fileName                        - building name, e.g. 'ID35053_R5_5Story_v.03' (for the heading only)
%   pushoverPatternLIST             - [numFloors x 3] Parabolic, Linear, Mode Shape floor forces (each adds up to 1.0)
%   floorMassLIST                   - [numFloors x 1] floor mass (kN-s^2/mm)
%   floorHeightLIST                 - [numFloors x 1] floor height above ground (mm)
%   modeShapeLIST                   - [numFloors x 1] first lateral mode shape, roof = 1
%   parabolicStiffnessForceOnFloors - [numFloors x 1] floor sums of the design-sheet psb_DefinePushoverLoading.tcl
%
% Output:
%   floorProfileTable - MATLAB table of the printed floor profiles (without the Sum row)
% ===============================================

gravityAcceleration = 9810;                                     % mm/s^2 -> Wi (kN) = mass (kN-s^2/mm) x g
numFloors = numel(floorMassLIST);
floorNumLIST = ((numFloors + 1):-1:2)';                         % roof first; floor 2 = first floor above ground

floorWeightLIST  = floorMassLIST(:) * gravityAcceleration;      % Wi (kN)
floorHeightInM   = floorHeightLIST(:) / 1000;                   % hi (m)
floorHeightSqLIST = floorHeightInM.^2;                          % hi^2 (m^2)

floorProfileTable = table(floorNumLIST, floorWeightLIST, floorHeightInM, floorHeightSqLIST, ...
    floorWeightLIST .* floorHeightInM, floorWeightLIST .* floorHeightSqLIST, ...
    parabolicStiffnessForceOnFloors(:), pushoverPatternLIST(:, 1), pushoverPatternLIST(:, 2), pushoverPatternLIST(:, 3), modeShapeLIST(:), ...
    'VariableNames', {'Floor', 'Wi_kN', 'hi_m', 'hi2_m2', 'Wi_hi', 'Wi_hi2', ...
                      'ParabolicStiffness', 'Parabolic', 'Linear', 'ModeShapeNorm', 'ModeShape'});

% ---- Print ----
fprintf('\nPushover load profiles, building: %s (roof first; pattern columns add up to 1.0)\n', fileName);
fprintf('%5s %11s %8s %9s %11s %13s %19s %11s %11s %16s %10s\n', ...
    'Floor', 'Wi (kN)', 'hi (m)', 'hi^2', 'Wi*hi', 'Wi*hi^2', 'ParabolicStiffness', 'Parabolic', 'Linear', 'ModeShape(Norm)', 'ModeShape');
fprintf('%5d %11.2f %8.3f %9.3f %11.2f %13.2f %19.7f %11.7f %11.7f %16.7f %10.6f\n', table2array(floorProfileTable)');
fprintf('%5s %11.2f %8s %9s %11.2f %13.2f %19.7f %11.7f %11.7f %16.7f %10s\n', 'Sum', ...
    sum(floorProfileTable.Wi_kN), '', '', sum(floorProfileTable.Wi_hi), sum(floorProfileTable.Wi_hi2), ...
    sum(floorProfileTable.ParabolicStiffness), sum(floorProfileTable.Parabolic), sum(floorProfileTable.Linear), ...
    sum(floorProfileTable.ModeShapeNorm), '');

end
