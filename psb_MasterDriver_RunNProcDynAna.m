%% -------------------
% This runs the dynamic earthquake analyses, processes the analyses, then makes/saves all of the results.
%
% Assumptions and Notices: 
%   - Most of the post-processing assumes that the analyses were run with Sa,geoMean!
%
% Author: Curt Haselton 
% Modified extensively by Prakash S Badal, IIT Bombay
%
% Units: Whatever OpenSees is using - kN, mm, radians
%
%% -------------------

tic 
tStart= tic;
baseFolder = pwd;

% Automatically detect current root directory (works on both Windows and Linux HPC)
% rootDir = fileparts(mfilename('fullpath'));
 
% Robust root directory detection: works for HPC batch runs AND local script runs
rootDir = fileparts(mfilename('fullpath'));
if isempty(rootDir)
    rootDir = baseFolder;   % fallback: assumes you've cd'd into the project root
end
% Add code folders to MATLAB search path
addpath(genpath(fullfile(rootDir, 'psb_MatlabProcessors')));
addpath(genpath(fullfile(rootDir, 'psb_IntensityMeasures')));
addpath(genpath(fullfile(rootDir, 'OpenSeesProcessingFiles')));
addpath(genpath(fullfile(rootDir, 'Models')));

% This one for running script at HPC (Paramshakti); added on 02-sep-2026
if isunix
    setenv('PATH', ['/home/apps/MLDL/DL-CondaPy3/envs/opensees/bin:' getenv('PATH')]);
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% 
% Define building information - change modelNameLIST, bldgID and periodUsedForScalingGroundMotions together
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ---- Uncomment ONE building: model name, ID, periods and records switch together ----
modelNameLIST = {'ID35053_R5_5Story_v.03'};    bldgID = 35053;  T1 = 1.56;  Ta = 0.71;  
% modelNameLIST = {'ID35083_R5_8Story_v.03'};  bldgID = 35083;  T1 = 2.37;  Ta = 1.00;  
% modelNameLIST = {'ID35123_R5_12Story_v.03'}; bldgID = 35123;  T1 = 3.33;  Ta = 1.36;  
% modelNameLIST = {'ID46053_R5_5Story_v.04'};  bldgID = 46053;  T1 = 1.36;  Ta = 0.65;  
% modelNameLIST = {'ID46083_R5_8Story_v.04'};  bldgID = 46083;  T1 = 1.98;  Ta = 0.90;  
% modelNameLIST = {'ID46123_R5_12Story_v.04'}; bldgID = 46123;  T1 = 2.74;  Ta = 1.19;  


% Period used to scale the records, and its symbol on the figure axes (change both together)
periodUsedForScalingGroundMotions = T1;   periodSymbolForPlots = 'T_{1}';   % other symbols: 'T_{a}' for Ta, 'T' for any other period
                                                                            
analysisTypeLIST = {['(' modelNameLIST{1} ')_(AllVar)_(0.00)_(clough)']};
analysisType     = analysisTypeLIST{1};                                     % Just renaming variable and changing variable format for some of the processors
sensModelLIST    = modelNameLIST;


 % WARNING - When sensitivity analyses are run, this defines the PHR capacities of the original archetype 
                        % and not of the modified sensitivity model (this will not affect collapse capacities in any way, but will 
                        % affect the colors on the collapse mode plots, but more importantly affect the PADI or DDI values computed
                        % for loss analyses in the stripe files).

%%%%%%%%%%%% UPDATE TIMEPERIODS IN DEFINEVARIABLE FILE AS WELL %%%%%%%%%%%%%%%

                        % Note 1) input the proper period for scaling the ground motions for the building you would like to run (haselton used T1) 
                        % Note 2) This is sent to Opensees and used for the analysis.  A random detail is that the plots to do not use this as input; 
                        % they open the files that Opensees creates (value will be same as this)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%% ANALYSIS OPTIONS %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
IDA_or_MSA_or_CLOUD = 'MSA';    % 'IDA', 'MSA' or 'CLOUD'

         eqListID = 'SetCS_30'; maxScalingTH = 5; 
         % eqListID = 'setC';  
         % eqListID = 'setD' ;
         % eqListID = 'setDNotC'; 
         % eqListID = 'setG';
         % eqListID = 'setTest';




%                           analyze  process   IDA/MSA/CLOUD    CDF   defoAtCol    defoJustBefCol     IDR/RDR/PFA   
    analyzeProcessPlotIndex = [0        0            1           1       0              0                  0];


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
                        
	extraSecondsToRunAnalysis = 5.00;                                       % (11-3-15, PSB) extra (5 or any) seconds added to the time history duration for extracting residual drift in the structure.
                                                                            % can as well be kept zero if conventional collapse analysis is being performed. 
                                                
    dampingRatioUsedForSaDef = 0.05;                                        % This is always 5%.  This is sent to Opensees and used for the analysis.

   
    minStoryDriftRatioForCollapseMATLAB = 0.12;                             % OpenSees (IDA and MSA): Value above which record is considered collapsed (isCollapsed = 1) and stopped above this drift. 
                                                                            % increased from 0.12 on 7-26-06 for the purpose of making the collapse mode plots better.
    switch IDA_or_MSA_or_CLOUD
        case 'IDA'
            collapseDriftThreshold = minStoryDriftRatioForCollapseMATLAB;   % IDA: collapse Sa = midpoint of Sa levels around this drift; % Just another naming used by a different processor
        case 'MSA'
            collapseDriftThreshold = minStoryDriftRatioForCollapseMATLAB;   % MSA: plot only - separation line / red-blue split at true collapse (12%), same as the CDF
        case 'CLOUD'
            collapseDriftThreshold = minStoryDriftRatioForCollapseMATLAB;   % CLOUD: runs above 12% (or non-converged) are treated as collapse
    end                                                                     % saved collapses and MLE collapse fragility use the OpenSees flag (12%)


    minStoryResidualDriftRatioMATLAB = 0.01;                                % Use either 0.5 or 1% for residual drift ratio
            
            
    midrLevels      = [0.01 0.02 0.04 minStoryDriftRatioForCollapseMATLAB]; % IO, LS, CP, Collapse at 12% (Max Interstory Drift Ratio)
    midrLevelLabels = {'IO','LS','CP','Coll'};      
    rdrLevels       = [0.002 0.005 0.01 0.02];                              % 0.2%, 0.5%, 1%, 2% (Max Interstory Residual Drift Ratio):Ref FEMA P-58, appendix C
    rdrLevelLabels  = {'DS1','DS2','DS3','DS4'};        
    pfaLevels       = [0.2 0.5 1.0 2.0];                                    % g is the unit
    pfaLevelLabels  = {'DS1','DS2','DS3','DS4'};        
        
    dataSavingOption = 2;                                                   % Decide what data files to save (1 - save all data; 2 - save 
                                                                            % reduced amount of data; 3 - save both of the above files)
    
    lineColor = [0 0 1.0];          % gray [0.5 0.5 0.5]
    markerTypeLine = 'b';           % 'b'  earlier one
    markerTypeDot = 'bo';           % 'bo' earlier one
    isPlotIndividualPoints = 1;
    formatMode = 'powerpoint';
    % Change the variable called eqTimeHistoryPreFormatted in psb_DefineVariablesAtMeanValues.tcl (now included here in MATLAB itself)
    eqTimeHistoryPreFormatted = 1; 
                                    % 1- GM TH are manually curtailed and we do not want opensees to format the ground motion.
                                    % 0- GM TH to be formatted by opensees in RunEQLoadingForCollapse procedure of psb_DefineFunctionsAndProcedures.tcl  
                                    %
                                    % NOTE- 1) When eqTimeHistoryPreFormatted is 1, it implies that the user has already 
                                    % sorted and curtailed the GM and these curtailed Ground Motion values are saved in  C:\OpenSeesProcessingFiles\EQs.
                                    % 
                                    % NOTE- 2) If new GM time history is to be included, 
                                    %   a) run the analysis with a value of 0 first, i.e. let opensees create the DtFile, SortedEQFile and NumPointsFile,
                                    %   b) use curtailGroundMotionBasedOnPGA module of prak_util_MULTIPLE_OPTIONS.m to curtail GM.
                                    %      This saves the revised SortedEQFile and NumPointsFile in C:\OpenSeesProcessingFiles\EQs,
                                    %   c) finally, run the analysis with a value of 1 i.e. with curtailed GM.
                                   
    dtForCollapseMATLAB = 2;        % NOTE- 1) A value more than or equal to 1 implies that 
                                    % ActualDtForCollapseMATLAB = dtForTimeHistory / (theNumberGivenHere i.e. dtForCollapseMATLAB)
                                    % for ex- if dt for TH no 1, 2 and 3 are 0.01, 0.02 and 0.005 seconds then
                                    % dtForCollapseMATLAB will be 0.005 0.01 0.0025 respectively
                                    % NOTE- 2) A value less than 1 for dtForCollapseMATLAB implies it to be equal for all the EQ records
                                    % and dt used is whatever is given here. 
                             
        
    elementUsedForColSensModelMATLAB = 'clough';                            % I do not think this is set up to vary
    sensVariableNameLIST    = {'AllVar'};                                   % Do mean analysis
    sensVariableValueLIST   = 0.00;                                         % Do mean analysis
    sigmaLnModeling  = 0.15;                                                % βMDL ∈ (0.10–0.50)This is used when making the collapse CDF plots
    sigmaLnDesignReq = 0.15;                                                % βDR  ∈ (0.10–0.50)
    sigmaLnTestData  = 0.20;                                                % βTD  ∈ (0.10–0.50)
                                         
% Define information used for collapse analyses
    saStartLevel = 0.11;        % BE SURE that this has two significant figs!!! b/c datafile for sa is set up for the same
    startStepSize = 0.30;
    tolerance = 0.05;           % This is the step size for the second loop after the first collapse point is found
    maxNumRuns = 30;
    perturbationForNonConvSingular = 0.03;   
    
% Sa list for multiple stripe analysis (MSA) and processing 
     
    % saLevelsForStripes = [0.13 0.17 0.24 0.35 0.40 0.53 0.70 0.89 1.06 1.20 1.50 1.80 2.10]; % as per old PSHA, used for IIT Roorkee conf paper
    

    % Hazard-consistent stripes: Sa(T1) of each building at the same 9 return periods (Guwahati, new PSHA, with 1.85 alluvium factor)
    % Return period (years):       75   175  275  475  975  1275 2475 4975 9975
    switch bldgID
        case 35053   % T1 = 1.56 s
            saLevelsForStripes = [0.08 0.14 0.20 0.27 0.42 0.48 0.68 0.90 1.18];
        case 35083   % T1 = 2.37 s
            saLevelsForStripes = [0.05 0.09 0.12 0.16 0.25 0.29 0.41 0.54 0.71];
        case 35123   % T1 = 3.33 s
            saLevelsForStripes = [0.03 0.06 0.08 0.11 0.16 0.19 0.27 0.37 0.47];
        case 46053   % T1 = 1.36 s
            saLevelsForStripes = [0.10 0.17 0.23 0.32 0.49 0.57 0.80 1.07 1.41];
        case 46083   % T1 = 1.98 s
            saLevelsForStripes = [0.06 0.11 0.14 0.20 0.31 0.35 0.50 0.66 0.88];
        case 46123   % T1 = 2.74 s
            saLevelsForStripes = [0.04 0.07 0.10 0.14 0.21 0.24 0.34 0.46 0.59];
        otherwise
            saLevelsForStripes = [];
            if strcmp(IDA_or_MSA_or_CLOUD, 'MSA')
                error('No stripe levels defined for building ID %d', bldgID);
            end
    end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Define the GM sets - - Brian/Jason - you do not need to change this
    % ATC-63 Ground Motion Set C (Far-Field)SetTest
        eqNumberLIST_forProcessing_SetC = [120111, 120112, 120121, 120122,	120411, 120412,	120521, 120522,	120611, 120612,	120621, 120622,	120711, 120712,	120721, 120722,	120811, 120812,	120821, 120822,	120911, 120912,	120921, 120922,	121011, 121012,	121021, 121022,	121111, 121112,	121211, 121212,	121221, 121222,	121321, 121322,	121411, 121412,	121421, 121422,	121511, 121512,	121711, 121712];
        eqListForCollapseMSAs_Name_SetC = 'GMSetC';
        eqListForCollapseIDAs_Name_SetC = 'GMSetC';
        eqNumberLIST_forCollapseIDAs_SetC = [12011	12012	12041	12052	12061	12062	12071	12072	12081	12082	12091	12092	12101	12102	12111	12121	12122	12132	12141	12142	12151	12171];
        eqFormatForCollapseList_SetC = 'PEER-NGA_geoMean';  % This is the type of these records, and this is saying to scale them by Sa,geoMean
        flagForEQFileFormat_SetC = 2;                           % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean
    % ATC-63 Ground Motion Set D (expanded Far-Field)
        eqNumberLIST_forProcessing_SetD = [120111	120112	120121	120122	120131	120132	120141	120142	120151	120152	120161	120162	120411	120412	120521	120522	120611	120612	120621	120622	120631	120632	120641	120642	120711	120712	120721	120722	120731	120732	120741	120742	120811	120812	120821	120822	120911	120912	120921	120922	120931	120932	121011	121012	121021	121022	121031	121032	121041	121042	121051	121052	121061	121062	121111	121112	121211	121212	121221	121222	121231	121232	121321	121322	121411	121412	121421	121422	121431	121432	121441	121442	121451	121452	121461	121462	121511	121512	121711	121712];
        eqListForCollapseMSAs_Name_SetD = 'GMSetD';
        eqListForCollapseIDAs_Name_SetD = 'GMSetD';
        eqNumberLIST_forCollapseIDAs_SetD = [12011	12012	12013	12014	12015	12016	12041	12052	12061	12062	12063	12064	12071	12072	12073	12074	12081	12082	12091	12092	12093	12101	12102	12103	12104	12105	12106	12111	12121	12122	12123	12132	12141	12142	12143	12144	12145	12146	12151	12171];
        eqFormatForCollapseList_SetD = 'PEER-NGA_geoMean';  % This is the type of these records, and this is saying to scale them by Sa,geoMean
        flagForEQFileFormat_SetD = 2;                       % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean
    % ATC-63 Records that Are in Set D AND NOT IN C
        eqNumberLIST_forProcessing_SetInDNotC = [120131	120132	120141	120142	120151	120152	120161	120162	120631	120632	120641	120642	120731	120732	120741	120742	120931	120932	121031	121032	121041	121042	121051	121052	121061	121062	121231	121232	121431	121432	121441	121442	121451	121452	121461	121462];
        eqListForCollapseIDAs_Name_SetInDNotC = 'GMSetInDNotC';
        eqNumberLIST_forCollapseIDAs_SetInDNotC = [12013	12014	12015	12016	12063	12064	12073	12074	12093	12103	12104	12105	12106	12123	12143	12144	12145	12146];
        eqFormatForCollapseList_SetInDNotC = 'PEER-NGA_geoMean';  % This is the type of these records, and this is saying to scale them by Sa,geoMean
        flagForEQFileFormat_SetInDNotC = 2;                       % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean
    % ATC-63 Ground Motion Set G (Near-Field)
        eqNumberLIST_forProcessing_SetG = [8201811	8201812	8201821	8201822	8202921	8202922	8207231	8207232	8208021	8208022	8208211	8208212	8208281	8208282	8208791	8208792	8210631	8210632	8210861	8210862	8211651	8211652	8215031	8215032	8215291	8215292	8216051	8216052	8201261	8201262	8201601	8201602	8201651	8201652	8204951	8204952	8204961	8204962	8207411	8207412	8207531	8207532	8208251	8208252	8210041	8210042	8210481	8210482	8211761	8211762	8215041	8215042	8215171	8215172	8221141	8221142];
        eqListForCollapseMSAs_Name_SetG = 'GMSetG';
        eqListForCollapseIDAs_Name_SetG = 'GMSetG';
        eqNumberLIST_forCollapseIDAs_SetG = [820181	820182	820292	820723	820802	820821	820828	820879	821063	821086	821165	821503	821529	821605	820126	820160	820165	820495	820496	820741	820753	820825	821004	821048	821176	821504	821517	822114];
        eqFormatForCollapseList_SetG = 'PEER-NGA_Rotated_geoMean';  % This is the type of these records, and this is saying to scale them by Sa,geoMean
        flagForEQFileFormat_SetG = 2;                           % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean
    % Combined Set D and G, just for processing the collapse mode plots
        eqNumberLIST_forProcessing_SetDandG = [120111	120112	120121	120122	120131	120132	120141	120142	120151	120152	120161	120162	120411	120412	120521	120522	120611	120612	120621	120622	120631	120632	120641	120642	120711	120712	120721	120722	120731	120732	120741	120742	120811	120812	120821	120822	120911	120912	120921	120922	120931	120932	121011	121012	121021	121022	121031	121032	121041	121042	121051	121052	121061	121062	121111	121112	121211	121212	121221	121222	121231	121232	121321	121322	121411	121412	121421	121422	121431	121432	121441	121442	121451	121452	121461	121462	121511	121512	121711	121712 8201811	8201812	8201821	8201822	8202921	8202922	8207231	8207232	8208021	8208022	8208211	8208212	8208281	8208282	8208791	8208792	8210631	8210632	8210861	8210862	8211651	8211652	8215031	8215032	8215291	8215292	8216051	8216052	8201261	8201262	8201601	8201602	8201651	8201652	8204951	8204952	8204961	8204962	8207411	8207412	8207531	8207532	8208251	8208252	8210041	8210042	8210481	8210482	8211761	8211762	8215041	8215042	8215171	8215172	8221141	8221142];
        eqListForCollapseIDAs_Name_SetDandG = 'GMSetDandG';
        eqNumberLIST_forCollapseIDAs_SetDandG = [12011	12012	12013	12014	12015	12016	12041	12052	12061	12062	12063	12064	12071	12072	12073	12074	12081	12082	12091	12092	12093	12101	12102	12103	12104	12105	12106	12111	12121	12122	12123	12132	12141	12142	12143	12144	12145	12146	12151	12171 820181	820182	820292	820723	820802	820821	820828	820879	821063	821086	821165	821503	821529	821605	820126	820160	820165	820495	820496	820741	820753	820825	821004	821048	821176	821504	821517	822114];
        eqFormatForCollapseList_SetDandG = 'n/a';   % Multiple types
        flagForEQFileFormat_SetDandG = 2;               % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean
    % Test GM set
        eqNumberLIST_forProcessing_SetTest =  [120121, 120122,	121221, 121222]; % replaced last 2 GMs by EQs of shorter duration
        % eqNumberLIST_forProcessing_SetTest = [121322]; % TEMPORARY for RUNNING ONLY ONE EQCOMPONENT
        eqListForCollapseMSAs_Name_SetTest = 'GMSetTest'; % included on 11-jan-2026
        eqListForCollapseIDAs_Name_SetTest = 'GMSetTest';
        eqNumberLIST_forCollapseIDAs_SetTest = [12012, 12122];
        eqNumberLIST_forCollapseMSAs_SetTest = [12012, 12122]; % included on 2-feb-2026
        % eqNumberLIST_forCollapseIDAs_SetTest = [12132];
        eqFormatForCollapseList_SetTest = 'PEER-NGA_geoMean';  % This is the type of these records, and this is saying to scale them by Sa,geoMean
        flagForEQFileFormat_SetTest = 2;                       % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean
   
   
    % Guwahati site-specific sets: 30 pairs of conditional spectra (CS) targeted ground motions per building, max scale factor = 5
    % ID35053
    eqNumLIST_forProcessing_SetGuw30_35053_Sca5 = [61011 61012 61021 61022 61031 61032 61041 61042 61051 61052 61061 61062 61071 61072 61081 61082 61091 61092 61101 61102 61111 61112 61121 61122 61131 61132 61141 61142 61151 61152 61161 61162 61171 61172 61181 61182 61191 61192 61201 61202 61211 61212 61221 61222 61231 61232 61241 61242 61251 61252 61261 61262 61271 61272 61281 61282 61291 61292 61301 61302];
    eqNumberLIST_forCollapseIDAs_Guw30_35053_Sca5 = [6101 6102 6103 6104 6105 6106 6107 6108 6109 6110 6111 6112 6113 6114 6115 6116 6117 6118 6119 6120 6121 6122 6123 6124 6125 6126 6127 6128 6129 6130];

    % ID35083
    eqNumLIST_forProcessing_SetGuw30_35083_Sca5 = [62011 62012 62021 62022 62031 62032 62041 62042 62051 62052 62061 62062 62071 62072 62081 62082 62091 62092 62101 62102 62111 62112 62121 62122 62131 62132 62141 62142 62151 62152 62161 62162 62171 62172 62181 62182 62191 62192 62201 62202 62211 62212 62221 62222 62231 62232 62241 62242 62251 62252 62261 62262 62271 62272 62281 62282 62291 62292 62301 62302];
    eqNumberLIST_forCollapseIDAs_Guw30_35083_Sca5 = [6201 6202 6203 6204 6205 6206 6207 6208 6209 6210 6211 6212 6213 6214 6215 6216 6217 6218 6219 6220 6221 6222 6223 6224 6225 6226 6227 6228 6229 6230];

    % ID35123
    eqNumLIST_forProcessing_SetGuw30_35123_Sca5 = [63011 63012 63021 63022 63031 63032 63041 63042 63051 63052 63061 63062 63071 63072 63081 63082 63091 63092 63101 63102 63111 63112 63121 63122 63131 63132 63141 63142 63151 63152 63161 63162 63171 63172 63181 63182 63191 63192 63201 63202 63211 63212 63221 63222 63231 63232 63241 63242 63251 63252 63261 63262 63271 63272 63281 63282 63291 63292 63301 63302];
    eqNumberLIST_forCollapseIDAs_Guw30_35123_Sca5 = [6301 6302 6303 6304 6305 6306 6307 6308 6309 6310 6311 6312 6313 6314 6315 6316 6317 6318 6319 6320 6321 6322 6323 6324 6325 6326 6327 6328 6329 6330];

    % ID46053
    eqNumLIST_forProcessing_SetGuw30_46053_Sca5 = [64011 64012 64021 64022 64031 64032 64041 64042 64051 64052 64061 64062 64071 64072 64081 64082 64091 64092 64101 64102 64111 64112 64121 64122 64131 64132 64141 64142 64151 64152 64161 64162 64171 64172 64181 64182 64191 64192 64201 64202 64211 64212 64221 64222 64231 64232 64241 64242 64251 64252 64261 64262 64271 64272 64281 64282 64291 64292 64301 64302];
    eqNumberLIST_forCollapseIDAs_Guw30_46053_Sca5 = [6401 6402 6403 6404 6405 6406 6407 6408 6409 6410 6411 6412 6413 6414 6415 6416 6417 6418 6419 6420 6421 6422 6423 6424 6425 6426 6427 6428 6429 6430];

    % ID46083
    eqNumLIST_forProcessing_SetGuw30_46083_Sca5 = [65011 65012 65021 65022 65031 65032 65041 65042 65051 65052 65061 65062 65071 65072 65081 65082 65091 65092 65101 65102 65111 65112 65121 65122 65131 65132 65141 65142 65151 65152 65161 65162 65171 65172 65181 65182 65191 65192 65201 65202 65211 65212 65221 65222 65231 65232 65241 65242 65251 65252 65261 65262 65271 65272 65281 65282 65291 65292 65301 65302];
    eqNumberLIST_forCollapseIDAs_Guw30_46083_Sca5 = [6501 6502 6503 6504 6505 6506 6507 6508 6509 6510 6511 6512 6513 6514 6515 6516 6517 6518 6519 6520 6521 6522 6523 6524 6525 6526 6527 6528 6529 6530];

    % ID46123
    eqNumLIST_forProcessing_SetGuw30_46123_Sca5 = [66011 66012 66021 66022 66031 66032 66041 66042 66051 66052 66061 66062 66071 66072 66081 66082 66091 66092 66101 66102 66111 66112 66121 66122 66131 66132 66141 66142 66151 66152 66161 66162 66171 66172 66181 66182 66191 66192 66201 66202 66211 66212 66221 66222 66231 66232 66241 66242 66251 66252 66261 66262 66271 66272 66281 66282 66291 66292 66301 66302];
    eqNumberLIST_forCollapseIDAs_Guw30_46123_Sca5 = [6601 6602 6603 6604 6605 6606 6607 6608 6609 6610 6611 6612 6613 6614 6615 6616 6617 6618 6619 6620 6621 6622 6623 6624 6625 6626 6627 6628 6629 6630];


    eqFormatForCollapseList_SetCS = 'PEER-NGA_geoMean';     % scale the records by Sa,geoMean
    flagForEQFileFormat_SetCS = 2;                          % 1 for scaling to Sa,component and 2 for scaling to Sa,geoMean


    isProcessMultipleCollapseRuns = true;   % or false
    isPlotCollapseIDAs =            true;   % or false
    isPlotCollapseIDAsPDF =         true;   % or false
    isPlotCollapseIDAs_RDR =        true;   % or false
    isPlotCollapseIDAs_PFA =        true;   % or false
    isPlotCollapseMSAs =            true;   % or false
    isPlotCollapseMSAs_Sigma =      true;   % or false
    isPlotCollapseMSAs_PDF =        true;   % or false
    isPlotCollapseMSAs_RDR =        true;   % or false
    isPlotCollapseMSAs_PFA =        true;   % or false
    isConvertToSaKircher =          false;  % or true (depending on need)
    isCollapsedForEachRun =         false;  % or true (depending on logic)


  
switch eqListID
    case 'setC'
        eqNumberLIST = eqNumberLIST_forProcessing_SetC;                     eqNumberLIST_forStripes = eqNumberLIST_forProcessing_SetC;
        eqFormatForCollapseList = eqFormatForCollapseList_SetC;             flagForEQFileFormat = flagForEQFileFormat_SetC;
        eqNumberLIST_forProcessing = eqNumberLIST_forProcessing_SetC; 
        eqListForCollapseIDAs_Name = eqListForCollapseIDAs_Name_SetC;       eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_SetC;
        eqListForCollapseMSAs_Name = eqListForCollapseMSAs_Name_SetC;
    case 'setD' 
        eqNumberLIST = eqNumberLIST_forProcessing_SetD;                     eqNumberLIST_forStripes = eqNumberLIST_forProcessing_SetD;
        eqFormatForCollapseList = eqFormatForCollapseList_SetD;             flagForEQFileFormat = flagForEQFileFormat_SetD;
        eqNumberLIST_forProcessing = eqNumberLIST_forProcessing_SetD;         
        eqListForCollapseIDAs_Name = eqListForCollapseIDAs_Name_SetD;       eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_SetD;
    case 'setDNotC' 
        eqNumberLIST = eqNumberLIST_forProcessing_SetDNotC;                 eqNumberLIST_forStripes = eqNumberLIST_forProcessing_SetDNotC;
        eqFormatForCollapseList = eqFormatForCollapseList_SetDNotC;         flagForEQFileFormat = flagForEQFileFormat_SetDNotC;
        eqNumberLIST_forProcessing = eqNumberLIST_forProcessing_SetDNotC; 
        eqListForCollapseIDAs_Name = eqListForCollapseIDAs_Name_SetDNotC;   eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_SetDNotC;
    case 'setG' 
        eqNumberLIST = eqNumberLIST_forProcessing_SetG;                     eqNumberLIST_forStripes = eqNumberLIST_forProcessing_SetG;
        eqFormatForCollapseList = eqFormatForCollapseList_SetG;             flagForEQFileFormat = flagForEQFileFormat_SetG;
        eqNumberLIST_forProcessing = eqNumberLIST_forProcessing_SetG;         
        eqListForCollapseIDAs_Name = eqListForCollapseIDAs_Name_SetG;       eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_SetG;
    case 'setTest' 
        eqNumberLIST = eqNumberLIST_forProcessing_SetTest;                  eqNumberLIST_forStripes = eqNumberLIST_forProcessing_SetTest;
        eqFormatForCollapseList = eqFormatForCollapseList_SetTest;          flagForEQFileFormat = flagForEQFileFormat_SetTest;
        eqNumberLIST_forProcessing = eqNumberLIST_forProcessing_SetTest;         
        eqListForCollapseIDAs_Name = eqListForCollapseIDAs_Name_SetTest;    eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_SetTest;
        eqListForCollapseMSAs_Name = eqListForCollapseMSAs_Name_SetTest;

    
    case 'SetCS_30'
        switch bldgID
            case 35053
                eqNumberLIST = eqNumLIST_forProcessing_SetGuw30_35053_Sca5;
                eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_Guw30_35053_Sca5;
                eqListForCollapseIDAs_Name = 'GMSetGuw30_35053_Sca5';
            case 35083
                eqNumberLIST = eqNumLIST_forProcessing_SetGuw30_35083_Sca5;
                eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_Guw30_35083_Sca5;
                eqListForCollapseIDAs_Name = 'GMSetGuw30_35083_Sca5';
            case 35123
                eqNumberLIST = eqNumLIST_forProcessing_SetGuw30_35123_Sca5;
                eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_Guw30_35123_Sca5;
                eqListForCollapseIDAs_Name = 'GMSetGuw30_35123_Sca5';
            case 46053
                eqNumberLIST = eqNumLIST_forProcessing_SetGuw30_46053_Sca5;
                eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_Guw30_46053_Sca5;
                eqListForCollapseIDAs_Name = 'GMSetGuw30_46053_Sca5';
            case 46083
                eqNumberLIST = eqNumLIST_forProcessing_SetGuw30_46083_Sca5;
                eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_Guw30_46083_Sca5;
                eqListForCollapseIDAs_Name = 'GMSetGuw30_46083_Sca5';
            case 46123
                eqNumberLIST = eqNumLIST_forProcessing_SetGuw30_46123_Sca5;
                eqNumberLIST_forCollapseIDAs = eqNumberLIST_forCollapseIDAs_Guw30_46123_Sca5;
                eqListForCollapseIDAs_Name = 'GMSetGuw30_46123_Sca5';
        end
        eqNumberLIST_forProcessing = eqNumberLIST;                 eqNumberLIST_forStripes = eqNumberLIST;
        eqFormatForCollapseList = eqFormatForCollapseList_SetCS;   flagForEQFileFormat = flagForEQFileFormat_SetCS;
        eqListForCollapseMSAs_Name = eqListForCollapseIDAs_Name;
end
    
    
%% Simplifying Input structures
% COMMON inputs
idaInputs.eqDataFolder =                        fullfile(rootDir, 'OpenSeesProcessingFiles', 'EQs');
idaInputs.eqSpectraFolder =                     fullfile(rootDir, 'OpenSeesProcessingFiles', 'EQ_Spectra_Saved');
idaInputs.dtForCollapseMATLAB =                 dtForCollapseMATLAB;
idaInputs.minStoryDriftRatioForCollapseMATLAB = minStoryDriftRatioForCollapseMATLAB; 
idaInputs.elementUsedForColSensModelMATLAB =    elementUsedForColSensModelMATLAB;
idaInputs.eqFormatForCollapseList =             eqFormatForCollapseList;
idaInputs.sensModelLIST =                       sensModelLIST;
idaInputs.sensVariableNameLIST =                sensVariableNameLIST;
idaInputs.sensVariableValueLIST =               sensVariableValueLIST;
idaInputs.eqNumberLIST =                        eqNumberLIST;
idaInputs.perturbationForNonConvSingular =      perturbationForNonConvSingular;
idaInputs.flagForEQFileFormat =                 flagForEQFileFormat;
idaInputs.periodUsedForScalingGroundMotions =   periodUsedForScalingGroundMotions;
idaInputs.periodSymbolForPlots =                periodSymbolForPlots;          % 'T_{1}', 'T_{a}' or 'T', for the axis labels
idaInputs.dampingRatioUsedForSaDef =            dampingRatioUsedForSaDef;
idaInputs.extraSecondsToRunAnalysis =           extraSecondsToRunAnalysis;
idaInputs.eqTimeHistoryPreFormatted =           eqTimeHistoryPreFormatted;
idaInputs.collapseDriftThreshold =              collapseDriftThreshold;
idaInputs.dataSavingOption =                    dataSavingOption;
idaInputs.markerTypeLine =                      markerTypeLine;
idaInputs.markerTypeDot =                       markerTypeDot;
idaInputs.formatMode =                          formatMode;
idaInputs.isPlotIndividualPoints =              isPlotIndividualPoints;
idaInputs.isProcessMultipleCollapseRuns =       isProcessMultipleCollapseRuns;
idaInputs.analysisTypeLIST =                    analysisTypeLIST;
idaInputs.analysisType =                        analysisType;
idaInputs.modelNameLIST =                       modelNameLIST;
idaInputs.eqNumberLIST_forProcessing =          eqNumberLIST_forProcessing;
idaInputs.isConvertToSaKircher =                isConvertToSaKircher;
idaInputs.isCollapsedForEachRun =               isCollapsedForEachRun;
idaInputs.sigmaLnModeling =                     sigmaLnModeling;
idaInputs.sigmaLnDesignReq =                    sigmaLnDesignReq;
idaInputs.sigmaLnTestData =                     sigmaLnTestData;
idaInputs.maxNumRuns =                          maxNumRuns;
% idaInputs.idaPlotType =                         idaPlotType;
idaInputs.lineColor =                           lineColor;

% --- Added for IDA/MSA+PDF plotting ---
idaInputs.midrLevels =                          midrLevels;
idaInputs.midrLevelLabels =                     midrLevelLabels;
idaInputs.rdrLevels =                           rdrLevels;
idaInputs.rdrLevelLabels =                      rdrLevelLabels;
idaInputs.pfaLevels =                           pfaLevels;
idaInputs.pfaLevelLabels =                      pfaLevelLabels;

msaInputs =   idaInputs;
cloudInputs = idaInputs;                                                % CLOUD starts from the same common inputs (same analysisType / Output folder)

% CLOUD-specific inputs
cloudInputs.eqNumberLIST_forCloud = eqNumberLIST;                           % records run once, unscaled (scale factor = 1)
cloudInputs.eqListForCloud_Name   = eqListForCollapseIDAs_Name;             % same set name as IDA/MSA, e.g. 'GMSetC' (same output file names)
cloudInputs.imType                = 'geoMean';                              % IM = Sa_geoMean(T1), same as IDA/MSA
cloudInputs.collapseModel         = 'logistic';                             % P(C|Sa) by logistic regression
cloudInputs.nBootstrap            = 0;                                      % 0 = off (bootstrap bands added later)
cloudInputs.saGridForPlot         = 0.01:0.01:3.0;                          % Sa range for fragility curves
cloudInputs.minPointsAboveLS      = 5;                                      % warn if fewer points above a limit state

% IDA-specific inputs
idaInputs.saStartLevel =                        saStartLevel;
idaInputs.startStepSize =                       startStepSize;
idaInputs.tolerance =                           tolerance; 
idaInputs.isPlotCollapseIDAs =                  isPlotCollapseIDAs;
idaInputs.isPlotCollapseIDAsPDF =               isPlotCollapseIDAsPDF;
idaInputs.isPlotCollapseIDAs_RDR =              isPlotCollapseIDAs_RDR;
idaInputs.isPlotCollapseIDAs_PFA =              isPlotCollapseIDAs_PFA;
idaInputs.eqListForCollapseIDAs_Name =          eqListForCollapseIDAs_Name;
idaInputs.eqNumberLIST_forCollapseIDAs =        eqNumberLIST_forCollapseIDAs;


% MSA-specific inputs
msaInputs.eqNumberLIST_forStripes =             eqNumberLIST_forStripes;
msaInputs.saLevelsForStripes =                  saLevelsForStripes ;
msaInputs.eqListForCollapseMSAs_Name =          eqListForCollapseMSAs_Name;
msaInputs.isPlotCollapseMSAs =                  isPlotCollapseMSAs;
msaInputs.isPlotCollapseMSAs_Sigma =            isPlotCollapseMSAs_Sigma;
msaInputs.isPlotCollapseMSAs_PDF =              isPlotCollapseMSAs_PDF;
msaInputs.isPlotCollapseMSAs_RDR =              isPlotCollapseMSAs_RDR;
msaInputs.isPlotCollapseMSAs_PFA =              isPlotCollapseMSAs_PFA;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% baseFolder = pwd;

if analyzeProcessPlotIndex(1) == 1
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%  Run the analyses 
%  Go to folder
    cd(fullfile('Models', 'psb_Sensitivity_Analysis'))

        % [eqNumberLIST, timeTakenInMinsForEachAnalysisOld] = psb_RecoverInterruptedAnalysis(eqNumberLIST, analysisType); 
        sks_RunIdaOrMsaOrCLOUD(IDA_or_MSA_or_CLOUD, idaInputs, msaInputs, cloudInputs);
end
    cd(baseFolder)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Process and plot for the collapse analyses
    % Go to Matlab Processor folder
      cd psb_MatlabProcessors
% Process analysis
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if analyzeProcessPlotIndex(2) == 1
        
        isProcessMultipleCollapseRuns = 1;
        isPlotCollapseIDAs            = 0;
        isPlotCollapseIDAsPDF         = 0;
        isPlotCollapseIDAs_RDR        = 0;
        isPlotCollapseIDAs_PFA        = 0;
        isPlotCollapseMSAs            = 0;
        isPlotCollapseMSAs_Sigma      = 0;
        isPlotCollapseMSAs_PDF        = 0;
        isPlotCollapseMSAs_RDR        = 0;
        isPlotCollapseMSAs_PFA        = 0;
        isCollapsedForEachRun         = 0;
        isConvertToSaKircher          = 0;   % We can use this to instead plot Sa,Kircher; this only changes the plotting not the processing.

        % --- propagate locally-reassigned flags into the structs before calling sks_* ---
        idaInputs.isProcessMultipleCollapseRuns = isProcessMultipleCollapseRuns;
        idaInputs.isPlotCollapseIDAs            = isPlotCollapseIDAs;
        idaInputs.isPlotCollapseIDAsPDF         = isPlotCollapseIDAsPDF;
        idaInputs.isPlotCollapseIDAs_RDR        = isPlotCollapseIDAs_RDR;
        idaInputs.isPlotCollapseIDAs_PFA        = isPlotCollapseIDAs_PFA;
        idaInputs.isCollapsedForEachRun         = isCollapsedForEachRun;
        idaInputs.isConvertToSaKircher          = isConvertToSaKircher;
        msaInputs.isProcessMultipleCollapseRuns = isProcessMultipleCollapseRuns;
        msaInputs.isPlotCollapseMSAs            = isPlotCollapseMSAs;
        msaInputs.isPlotCollapseMSAs_PDF        = isPlotCollapseMSAs_PDF;  
        msaInputs.isPlotCollapseMSAs_RDR        = isPlotCollapseMSAs_RDR;   
        msaInputs.isPlotCollapseMSAs_PFA        = isPlotCollapseMSAs_PFA;   
        msaInputs.isCollapsedForEachRun         = isCollapsedForEachRun;
        msaInputs.isConvertToSaKircher          = isConvertToSaKircher;
        msaInputs.isPlotCollapseMSAs_Sigma      = isPlotCollapseMSAs_Sigma;
        cloudInputs.isProcessMultipleCollapseRuns = isProcessMultipleCollapseRuns;

        sks_ProcessIdaOrMsaOrCLOUD(IDA_or_MSA_or_CLOUD, idaInputs, msaInputs, cloudInputs);
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Plot and save IDAs/MSAs
if analyzeProcessPlotIndex(3) == 1

        isProcessMultipleCollapseRuns = 0;
        isPlotCollapseIDAs            = 1;
         isPlotCollapseIDAsPDF        = 1;
        isPlotCollapseIDAs_RDR        = 1;
        isPlotCollapseIDAs_PFA        = 1;
        isPlotCollapseMSAs            = 1;
        isPlotCollapseMSAs_Sigma      = 1;
        isPlotCollapseMSAs_PDF        = 1;
        isPlotCollapseMSAs_RDR        = 1;
        isPlotCollapseMSAs_PFA        = 1;
        isCollapsedForEachRun         = 0;
        isConvertToSaKircher          = 0;   % We can use this to instead plot Sa,Kircher; this only changes the plotting not the processing.

        % --- propagate locally-reassigned flags into the structs before calling sks_* ---
        idaInputs.isProcessMultipleCollapseRuns = isProcessMultipleCollapseRuns;
        idaInputs.isPlotCollapseIDAs            = isPlotCollapseIDAs;
        idaInputs.isPlotCollapseIDAsPDF         = isPlotCollapseIDAsPDF;
        idaInputs.isPlotCollapseIDAs_RDR        = isPlotCollapseIDAs_RDR;
        idaInputs.isPlotCollapseIDAs_PFA        = isPlotCollapseIDAs_PFA;
        idaInputs.isCollapsedForEachRun         = isCollapsedForEachRun;
        idaInputs.isConvertToSaKircher          = isConvertToSaKircher;
        msaInputs.isProcessMultipleCollapseRuns = isProcessMultipleCollapseRuns;
        msaInputs.isPlotCollapseMSAs            = isPlotCollapseMSAs;
        msaInputs.isPlotCollapseMSAs_PDF        = isPlotCollapseMSAs_PDF;   
        msaInputs.isPlotCollapseMSAs_RDR        = isPlotCollapseMSAs_RDR;   
        msaInputs.isPlotCollapseMSAs_PFA        = isPlotCollapseMSAs_PFA;   
        msaInputs.isCollapsedForEachRun         = isCollapsedForEachRun;
        msaInputs.isConvertToSaKircher          = isConvertToSaKircher;
        msaInputs.isPlotCollapseMSAs_Sigma      = isPlotCollapseMSAs_Sigma;
        cloudInputs.isProcessMultipleCollapseRuns = isProcessMultipleCollapseRuns;

        sks_ProcessIdaOrMsaOrCLOUD(IDA_or_MSA_or_CLOUD, idaInputs, msaInputs, cloudInputs);
        close;      close; % close figure
end
    
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Collapse CDF plots
if analyzeProcessPlotIndex(4) == 1
        isConvertToSaKircher = 0;   % We can use this to instead plot Sa,Kircher.
        idaInputs.isConvertToSaKircher = isConvertToSaKircher;
        msaInputs.isConvertToSaKircher = isConvertToSaKircher;

        sks_CDFIdaOrMsaOrCLOUD(IDA_or_MSA_or_CLOUD, idaInputs, msaInputs, cloudInputs);
       
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Create diagrams of building failures AT collapse
if analyzeProcessPlotIndex(5) == 1
    cd MovieAndVisualProcessors
    psb_CreateAllSubPlotsOfFrameAtCol_proc(analysisTypeLIST,modelNameLIST, bldgID, eqNumberLIST);
    close;      close;  	close;      close; % close figure
    cd ..;
end
            
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Create diagrams of building failures JUST BEFORE collapse 
if analyzeProcessPlotIndex(6) == 1
    cd MovieAndVisualProcessors
        psb_CreateAllSubPlotsOfFrameJustBeforeCol_proc(analysisTypeLIST,modelNameLIST, bldgID, eqNumberLIST);
        close; % close figure   
        cd ..;
end
        
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% IDR-RDR-PFA plots (added on 13-Mar-2026 by Shivakumar KS from IIT Madras)
if analyzeProcessPlotIndex(7) == 1
    sks_IDR_RDR_PFA_IdaOrMsaOrCLOUD(IDA_or_MSA_or_CLOUD, idaInputs, msaInputs, cloudInputs)

    % sks_plotRDRvsSa_MSA(msaInputs)
    % sks_plotMIDRvsSa_MSA(msaInputs)

    % Generate PACT demand spreadsheet
    % outputFolder = fullfile(baseFolder,'Output');
    % sks_InputToPACT(analysisType, outputFolder)

    close all % close all figures  
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Process stripes and create stripe files. This makes a stripe file for
    % each Sa level and then makes one summary file for all stripes.
        % ProcessStripeStatisticsForCollapseRuns_proc(analysisType, eqNumberLIST_forStripes, eqListForCollapseIDAs_Name, saLevelsForStripes, isConvertToSaKircher, isConvertToSaComponent, dampingRatioUsedForSaDef);
    % Plot stripe IDAs
        % PlotIDAs_proc(analysisType, saLevelsForStripes, eqListForCollapseIDAs_Name, saTypeForIDAPlotting, isConvertToSaKircher);
        % RetrieveDriftRatiosJustBeforeCollapseThenSaveAndPlot(eqNumberLIST, eqListForCollapseIDAs_Name, analysisType, modelNameLIST{1});

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Plot and save IDAs for CORDOVA INDEX. Collapse CDF plots
    % [alpha, periodRat] = psb_PlotCollapseIDAs_CordovaIndex(analysisType, eqNumberLIST_forCordovaIDA, eqListForCollapseIDAs_Cordova_Name, markerTypeLine, markerTypeDot, isPlotIndividualPoints, collapseDriftThreshold, T1, dampRatForCordova, optimizeCordovaParams, processAllComp, alphaDefault, periodRatDefault, doPlotSaveCAlpha);
    % psb_PlotCDF_Cordova(analysisType, eqListForCollapseIDAs_Cordova_Name, processAllComp, T1, dampRatForCordova, alpha, periodRat, doPlotSaveCDF);
 
    
%% If we reached here, save a file on desktop stating the same. Since, I am running two analyses back to back, I wouldn't be able to know if there 
% was any error in running the first analyses

% tElapsed = toc(tStart);
% fileName = sprintf('CheckFile %s.mat', analysisType);
% 
% if ispc
%     homeDir = getenv('USERPROFILE');   % Windows home folder
% else
%     homeDir = getenv('HOME');          % Linux/Mac home folder
% end
% desktopDir = fullfile(homeDir, 'Desktop');
% 
% if ~exist(desktopDir, 'dir')
%     desktopDir = baseFolder;   % fallback if no Desktop folder exists (common on Linux)
% end
% save(fullfile(desktopDir, fileName), 'tElapsed');

% Go back to starting folder
cd(baseFolder)
toc  
