function [loadedNodeLIST, forceOnNodeLIST] = sks_splitForceOnFloorsToNodes(pushoverLateralForceOnFloors)
% ===============================================
% (26-Nov-2026) Shivakumar K S, IIT Madras  (27-Nov-2026: moved out of psb_MasterDriver_ProcPushoverAnalyses.m)
% Nodal loads exactly as psb_RunPushoverIfSpecified.tcl builds them from PUSHOVER_LATERALFORCE_ON_FLOORS
% (roof first; equal bays: end column lines 1/(2 x numBays), interior 1/numBays; load at node 2FFc3) - for printing only.
%
% Input:
%   pushoverLateralForceOnFloors - [numFloors x 1] floor forces, ROOF FIRST
% Outputs:
%   loadedNodeLIST  - [numFloors*numColumnLines x 1] node numbers, roof first, column line 1 to 4
%   forceOnNodeLIST - [numFloors*numColumnLines x 1] lateral load (FX) on each node
% ===============================================
numColumnLines = 4;                                     % 3 bays in all current models (same as in the Tcl file)
numBays        = numColumnLines - 1;
columnLineShareLIST = [1/(2*numBays), repmat(1/numBays, 1, numColumnLines - 2), 1/(2*numBays)];   % [1/6 2/6 2/6 1/6]
numFloors       = numel(pushoverLateralForceOnFloors);
loadedNodeLIST  = zeros(numFloors * numColumnLines, 1);
forceOnNodeLIST = zeros(numFloors * numColumnLines, 1);
for floorIndex = 1:numFloors
    floorNum = numFloors + 2 - floorIndex;              % roof first
    for columnLine = 1:numColumnLines
        nodeIndex = (floorIndex - 1) * numColumnLines + columnLine;
        loadedNodeLIST(nodeIndex)  = 200000 + floorNum*1000 + columnLine*10 + 3;     % 2FFc3
        forceOnNodeLIST(nodeIndex) = pushoverLateralForceOnFloors(floorIndex) * columnLineShareLIST(columnLine);
    end
end
end
