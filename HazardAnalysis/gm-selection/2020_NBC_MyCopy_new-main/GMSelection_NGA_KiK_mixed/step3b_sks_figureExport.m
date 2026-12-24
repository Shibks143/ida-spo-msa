function step3b_sks_figureExport(exportName)

% ===============================================
% Generating on 22-Feb-2026 by Shivakumar K S at IIT Madras
% Saves: .fig, .eps, .pdf, .png (600 dpi), .tiff (600 dpi), .emf
% ===============================================

fig = gcf;   % Current figure handle

disp('----- step3b_sks_figureExport -----')
% disp(fig)
    if isempty(fig)
        error('gcf returned empty');
    end
    if ~isgraphics(fig,'figure')
        error('gcf is not a valid figure handle');
    end


% ---- Ensure folder exists (safe version) ----
[folderPath,~,~] = fileparts(exportName);
if ~isempty(folderPath) && ~exist(folderPath,'dir')
    mkdir(folderPath);
end

% ---- Force vector-safe rendering ----
set(fig,'Color','w');
set(fig,'Renderer','painters');      % Vector-safe rendering
set(fig,'PaperPositionMode','auto');


% ---- Save MATLAB editable ----
savefig(fig, [exportName '.fig']);

% ---- EPS (Journal-quality vector) ----
exportgraphics(fig, [exportName '.eps'], 'ContentType', 'vector');
% print(fig, [exportName '.eps'], '-depsc2', '-painters');

% ---- PDF (Journal-quality vector) ----
% print(fig, [exportName '.pdf'], '-dpdf', '-painters');
% exportgraphics(gcf,[exportName '.pdf'],'ContentType','vector');


% ---- Resolution for PNG and TIFF (up to 600 dpi) ----
% MATLAB draws large images in blocks of 4000 pixels and can cut an axis label at a block edge (1.5 became "1.").
% So use the highest resolution, up to 600 dpi, that keeps the full figure within 4000 pixels.
figurePixels   = getpixelposition(fig);                       % [left bottom width height] of the figure in pixels
screenDPI      = get(groot, 'ScreenPixelsPerInch');
imageResolution = min(600, floor(4000 * screenDPI / max(figurePixels(3:4))));

% ---- High-resolution PNG (up to 600 dpi) ----
exportgraphics(fig, [exportName '.png'], 'Resolution', imageResolution);
% print(fig, [exportName '.png'], '-dpng', '-r600');

% ---- High-resolution TIFF (up to 600 dpi) ----
exportgraphics(fig, [exportName '.tiff'], 'Resolution', imageResolution);
% print(fig, [exportName '.tiff'], '-dtiff', '-r600');

% ---- EMF (Word/PowerPoint vector) ----
if ispc, print(fig, [exportName '.emf'], '-dmeta'); end   % EMF is Windows-only

% ---- Close figure to free memory ----
% close(fig);

end


