% RUN_ALL  Top-level driver. Runs the full Beale-cipher analysis from a
% clean state and regenerates everything in results/.
%
% Why mirror?  MATLAB's name resolver chokes on path components containing
% the `**` glob meta-character. This repo lives inside an iCloud Drive
% folder whose name contains `**` (the user's own organisational
% convention). To avoid that, we rsync the repo to /tmp/beale_repo and
% run from there, then sync results back. If you cloned this repo to a
% normal path you can skip the mirror by setting SKIP_MIRROR = true
% before calling run_all.
%
% Expected total runtime: ≈ 5 minutes on an Intel Xeon W-2150B.

if ~exist('SKIP_MIRROR','var'), SKIP_MIRROR = false; end

REPO = pwd;
if SKIP_MIRROR
    BEALE_REPO = REPO;
    fprintf('SKIP_MIRROR=true; running from %s\n', BEALE_REPO);
else
    MIRROR = '/tmp/beale_repo';
    fprintf('Mirroring %s → %s\n', REPO, MIRROR);
    [s, out] = system(sprintf('mkdir -p "%s" && rsync -a --delete "%s/" "%s/"', ...
                              MIRROR, REPO, MIRROR));
    if s ~= 0
        error('rsync failed: %s', out);
    end
    cd(MIRROR);
    BEALE_REPO = MIRROR;
end

addpath(fullfile(BEALE_REPO, 'scripts'));

phases = {
    'phase1_decode_cipher2'    % positive control
    'phase3_scan'              % 7 keys × 3 ciphers
    'phase3_gillogly'          % alphabet-run anomaly
    'phase4_scan'              % Caesar + Vigenère composite
    'phase5b_newkeys'          % Watts + Wirt + Beale-pamphlet
    'phase5b_kasiski_ioc'      % Vigenère-period falsification
    'phase5c_transposition'    % columnar transposition sweep
    'phase5c_hill'             % Hill 2×2 brute force (~ 8s)
};

for p = 1:numel(phases)
    fprintf('\n==================== %s (%d/%d) ====================\n', ...
            phases{p}, p, numel(phases));
    try
        run(fullfile(BEALE_REPO, 'scripts', [phases{p} '.m']));
    catch err
        fprintf('!! %s failed: %s\n', phases{p}, err.message);
        rethrow(err);
    end
end

% Sync results back to source repo (only if mirrored)
if ~SKIP_MIRROR
    fprintf('\nSyncing results back: %s/results/ → %s/results/\n', BEALE_REPO, REPO);
    system(sprintf('rsync -a "%s/results/" "%s/results/"', BEALE_REPO, REPO));
end

fprintf('\n=== run_all.m complete ===\n');
fprintf('Outputs in %s/results/\n', REPO);
fprintf('Recommended next: run tests with `runtests(''tests'')` in this repo root.\n');
