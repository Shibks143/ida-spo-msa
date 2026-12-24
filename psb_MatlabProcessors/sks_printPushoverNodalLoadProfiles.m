function nodalLoadCell = sks_printPushoverNodalLoadProfiles(fileName, patternNameLIST, loadedNodeLIST, forceOnNodeLIST)
% ===============================================
% (27-Nov-2026) Shivakumar K S, IIT Madras
% Prints the nodal pushover loads of all patterns of one building side by side, in the
% psb_DefinePushoverLoading.tcl format (load node FX FY MZ), to the command window.
%
% Inputs:
%   fileName        - building name (for the heading only)
%   patternNameLIST - {1 x numPatterns} pattern names, e.g. {'Parabolic Stiffness', 'Parabolic', 'Linear', 'Mode Shape'}
%   loadedNodeLIST  - [numNodes x 1] node numbers (same for all patterns), roof first
%   forceOnNodeLIST - [numNodes x numPatterns] lateral load (FX) on each node, one column per pattern
%
% Output:
%   nodalLoadCell - cell array of the printed block (header row, one row per node, total row): for each pattern
%                   the columns load | node | FX | FY | MZ, followed by one empty column
% ===============================================

numPatterns = numel(patternNameLIST);
numNodes    = numel(loadedNodeLIST);
numColumnsPerPattern = 6;                               % load | node | FX | FY | MZ | (empty)

% ---- Cell array (also used for the Excel sheet) ----
nodalLoadCell = cell(numNodes + 3, numPatterns * numColumnsPerPattern);
for patternIndex = 1:numPatterns
    firstColumn = (patternIndex - 1) * numColumnsPerPattern + 1;
    nodalLoadCell{1, firstColumn} = patternNameLIST{patternIndex};
    nodalLoadCell(2, firstColumn:firstColumn+4) = {'#', 'node', 'FX', 'FY', 'MZ'};
    for nodeIndex = 1:numNodes
        nodalLoadCell(nodeIndex + 2, firstColumn:firstColumn+4) = {'load', loadedNodeLIST(nodeIndex), forceOnNodeLIST(nodeIndex, patternIndex), 0.0, 0.0};
    end
    nodalLoadCell(numNodes + 3, firstColumn+1:firstColumn+2) = {'total', sum(forceOnNodeLIST(:, patternIndex))};
end

% ---- Print ----
fprintf('\nPushover nodal loads, building: %s (roof first)\n', fileName);
fprintf('%-35s', patternNameLIST{:});
fprintf('\n');
fprintf('%s\n', repmat(sprintf('%-35s', '#      node FX           FY   MZ'), 1, numPatterns));
for nodeIndex = 1:numNodes
    for patternIndex = 1:numPatterns
        fprintf('load %6d %12.10f 0.0  0.0  ', loadedNodeLIST(nodeIndex), forceOnNodeLIST(nodeIndex, patternIndex));
    end
    fprintf('\n');
end
for patternIndex = 1:numPatterns
    fprintf('# total     %12.10f           ', sum(forceOnNodeLIST(:, patternIndex)));
end
fprintf('\n');
end
