function [forceOnFloors, loadedNodeLIST, forceOnNodeLIST] = sks_readDesignSheetForceOnFloors(modelFolder)
% ===============================================
% (26-Nov-2026) Shivakumar K S, IIT Madras  (27-Nov-2026: moved out of psb_MasterDriver_ProcPushoverAnalyses.m)
% Reads the 'load' lines of the design-sheet <modelFolder>\psb_DefinePushoverLoading.tcl ('Parabolic Stiffness' pattern).
%
% Outputs:
%   forceOnFloors   - [numFloors x 1] sum of the nodal loads on each floor, ROOF FIRST (node 2FFc3 -> floor FF)
%   loadedNodeLIST  - [numNodes x 1] node numbers, in the order of the file
%   forceOnNodeLIST - [numNodes x 1] lateral load (FX) on each node
% ===============================================
loadTokens = regexp(fileread(fullfile(modelFolder, 'psb_DefinePushoverLoading.tcl')), '(?m)^\s*load\s+(\d+)\s+([0-9.eE+-]+)', 'tokens');
loadedNodeLIST  = cellfun(@(token) str2double(token{1}), loadTokens);
forceOnNodeLIST = cellfun(@(token) str2double(token{2}), loadTokens);
loadedNodeLIST  = loadedNodeLIST(:);
forceOnNodeLIST = forceOnNodeLIST(:);
floorNumOfNode  = floor(loadedNodeLIST / 1000) - 200;                         % 206013 -> floor 6
forceOnFloors   = accumarray(floorNumOfNode - 1, forceOnNodeLIST);            % floor 2 -> row 1
forceOnFloors   = flipud(forceOnFloors);                                      % roof first
end
