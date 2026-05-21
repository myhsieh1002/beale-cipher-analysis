% TIER2_C3_HILL  Hill 2×2 brute-force on cipher 3 × top 5 keys.
%
% Phase 5c brute-forced Hill 2×2 on c1 × Declaration only. For c3 we
% sweep across the 5 most-tested keys, each receiving the full 157,248
% invertible mod-26 matrices. Null per key: 10 shuffle-best-of-brute
% (random letter permutations subjected to the same 157k matrix sweep).
%
% Threshold: any combo with bigram ≥ −3.0 AND observed > null 99th
% percentile is a hit. Otherwise c3 not a book + Hill 2×2 cipher under
% any of these 5 keys.
%
% Runtime: ~ 5-7 minutes total.

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');
RESULTS = fullfile(ROOT, 'results');

% Bigram reference
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
cnt = zeros(26, 26);
idx = ref - 'A' + 1;
for k = 1:numel(idx)-1, cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1; end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));

function fl = loadKey(p)
    raw = fileread(p);
    raw = regexprep(raw, '\s+', ' '); raw = regexprep(raw, '-', ' ');
    raw = regexprep(raw, '\s+', ' ');
    tokens = regexp(strtrim(raw), '\s+', 'split');
    fl = repmat(' ', 1, numel(tokens));
    for k = 1:numel(tokens)
        m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
        if ~isempty(m), fl(k) = upper(m); end
    end
end

% Enumerate invertible matrices once
fprintf('Enumerating GL(2, Z/26Z)...\n');
matrices = zeros(4, 200000, 'int8');
nMat = 0;
for a = 0:25, for b = 0:25, for c = 0:25, for d = 0:25
    if gcd(mod(a*d - b*c, 26), 26) == 1
        nMat = nMat + 1;
        matrices(:, nMat) = [a; b; c; d];
    end
end, end, end, end
matrices = matrices(:, 1:nMat);
fprintf('  %d invertible matrices.\n\n', nMat);

% Setup
nums = jsondecode(fileread(fullfile(ROOT, 'data', 'cipher3.json'))); nums = nums(:).';
keyFiles = {
    'declaration_body.txt'
    'body_pg_wirt_henry.txt'
    'body_pg_articles_confed.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
};
keyShort = {'Decl','Wirt','Artic','KJV','Shake'};

rng(20260521);
NNULL = 10;

summaryRows = {};
for ki = 1:numel(keyFiles)
    fl = loadKey(fullfile(KEYS, keyFiles{ki}));
    pt = repmat('?', 1, numel(nums));
    v = nums >= 1 & nums <= numel(fl);
    pt(v) = fl(nums(v));
    letters = pt(pt >= 'A' & pt <= 'Z');
    if mod(numel(letters), 2) == 1, letters = letters(1:end-1); end
    N = numel(letters);
    C = double(letters) - 'A';
    C2 = reshape(C, 2, []);

    fprintf('=== c3 × %s (%d letters → %d pairs) ===\n', keyShort{ki}, N, N/2);
    tic;
    bestBg = -Inf; bestM = [];
    for i = 1:nMat
        a = double(matrices(1,i)); b = double(matrices(2,i));
        c = double(matrices(3,i)); d = double(matrices(4,i));
        P = mod([a b; c d] * C2, 26);
        plain = char(P(:)' + 'A');
        ii = double(plain) - 'A' + 1;
        bg = mean(logP(sub2ind(size(logP), ii(1:end-1), ii(2:end))));
        if bg > bestBg, bestBg = bg; bestM = [a b; c d]; end
    end
    fprintf('  observed best Hill bg = %.3f  M = [%d %d;%d %d]  in %.1f s\n', ...
            bestBg, bestM(1,1), bestM(1,2), bestM(2,1), bestM(2,2), toc);

    % Null: 10 random shuffles of letters, brute over all matrices
    nullBest = zeros(NNULL, 1);
    tic;
    for trial = 1:NNULL
        sh = letters(randperm(N));
        CS = double(sh) - 'A';
        CS2 = reshape(CS, 2, []);
        nb = -Inf;
        for i = 1:nMat
            a = double(matrices(1,i)); b = double(matrices(2,i));
            c = double(matrices(3,i)); d = double(matrices(4,i));
            P = mod([a b; c d] * CS2, 26);
            plain = char(P(:)' + 'A');
            ii = double(plain) - 'A' + 1;
            bg = mean(logP(sub2ind(size(logP), ii(1:end-1), ii(2:end))));
            if bg > nb, nb = bg; end
        end
        nullBest(trial) = nb;
    end
    fprintf('  null best-Hill (n=%d): mean=%.3f  max=%.3f  in %.1f s\n', ...
            NNULL, mean(nullBest), max(nullBest), toc);

    z = (bestBg - mean(nullBest)) / std(nullBest);
    verdict = '';
    if bestBg > max(nullBest) && bestBg >= -3.0
        verdict = ' ** POSSIBLE HIT **';
    elseif bestBg > max(nullBest)
        verdict = ' (beats null but bg still < -3.0)';
    end
    fprintf('  z = %+.2f%s\n\n', z, verdict);

    summaryRows(end+1,:) = {keyShort{ki}, N/2, bestBg, mean(nullBest), max(nullBest), z, ...
                            sprintf('[%d %d;%d %d]', bestM(1,1),bestM(1,2),bestM(2,1),bestM(2,2))}; %#ok<SAGROW>
end

% Persist
fid = fopen(fullfile(RESULTS, 'tier2_c3_hill.csv'), 'w');
fprintf(fid, 'key,n_pairs,obs_bg,null_mean,null_max,z,best_matrix\n');
for r = 1:size(summaryRows, 1)
    fprintf(fid, '%s,%d,%.4f,%.4f,%.4f,%.3f,"%s"\n', summaryRows{r,:});
end
fclose(fid);

% Final verdict
fprintf('\n========== Summary across 5 keys ==========\n');
fprintf('%-6s  %5s  %8s  %8s  %8s  %6s  %s\n', ...
        'key','pairs','obs_bg','null_mu','null_max','z','best_M');
for r = 1:size(summaryRows, 1)
    fprintf('%-6s  %5d  %8.3f  %8.3f  %8.3f  %+6.2f  %s\n', summaryRows{r,:});
end

anyHit = false;
for r = 1:size(summaryRows, 1)
    if summaryRows{r,3} >= -3.0 && summaryRows{r,3} > summaryRows{r,5}
        anyHit = true;
        fprintf('\n** HIT ** c3 × %s gives Hill bg = %.3f, exceeds null max %.3f and ≥ -3.0\n', ...
                summaryRows{r,1}, summaryRows{r,3}, summaryRows{r,5});
    end
end
if ~anyHit
    fprintf('\nNO Hill 2×2 signal for c3 across 5 keys. c3 not a book + Hill 2×2 cipher.\n');
end
