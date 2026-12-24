function sks_writePushoverLoadProfilesToExcel(excelFile, floorProfileTable, nodalLoadCell)
% ===============================================
% (27-Nov-2026) Shivakumar K S, IIT Madras
% Writes the pushover load profiles of one building to an Excel file (the file is replaced each time):
%   sheet 'FloorProfiles' : floor table from sks_printPushoverLoadProfiles, with a Sum row
%   sheet 'NodalLoads'    : nodal loads of all patterns side by side from sks_printPushoverNodalLoadProfiles
%
% Inputs:
%   excelFile         - full path of the .xlsx file, e.g. Output\<analysisType>\PushoverLoadProfiles.xlsx
%   floorProfileTable - table returned by sks_printPushoverLoadProfiles (roof first)
%   nodalLoadCell     - cell array returned by sks_printPushoverNodalLoadProfiles
% ===============================================

% ---- Sheet 'FloorProfiles': header, one row per floor, Sum row ----
floorHeaderLIST = {'Floor', 'Wi (kN)', 'hi (m)', 'hi^2', 'Wi*hi', 'Wi*hi^2', ...
                   'ParabolicStiffness', 'Parabolic', 'Linear', 'ModeShape(Norm)', 'ModeShape'};
sumRow = {'Sum', sum(floorProfileTable.Wi_kN), [], [], sum(floorProfileTable.Wi_hi), sum(floorProfileTable.Wi_hi2), ...
          sum(floorProfileTable.ParabolicStiffness), sum(floorProfileTable.Parabolic), sum(floorProfileTable.Linear), ...
          sum(floorProfileTable.ModeShapeNorm), []};
floorProfileCell = [floorHeaderLIST; table2cell(floorProfileTable); sumRow];

try
    writecell(floorProfileCell, excelFile, 'Sheet', 'FloorProfiles', 'WriteMode', 'replacefile');
    writecell(nodalLoadCell,    excelFile, 'Sheet', 'NodalLoads');
    fprintf('Pushover load profiles written to: %s\n', excelFile);
catch writeError
    warning('Could not write %s (is it open in Excel?): %s', excelFile, writeError.message);
end
end
