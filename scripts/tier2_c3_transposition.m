% TIER2_C3_TRANSPOSITION  Columnar transposition sweep on cipher 3.
%
% Phase 5c ran this on cipher 1 × Declaration only (since c1 was the
% Gillogly target). For c3 the natural test is across the top-5 most
% scored book keys, since c3's "best" key is ambiguous. Mirrors the c1
% test design: periods 2..20 identity column order + 2..6 with all
% k! column permutations. Score: KJV bigram log-prob vs 1000-shuffle
% null preserving unigram per (key, k).
%
% Threshold: bigram ≥ −3.0 AND z ≥ +5 against shuffle null.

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

function bg = bigramScore(letters, logP)
    s = letters(letters >= 'A' & letters <= 'Z');
    if numel(s) < 2, bg = NaN; return; end
    i = double(s) - 'A' + 1;
    bg = mean(logP(sub2ind(size(logP), i(1:end-1), i(2:end))));
end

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

% c3 + 5 top keys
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
NSHUF = 1000;
fprintf('=== Cipher 3 × transposition (identity column order, k = 2..20) ===\n');
fprintf('%-6s  k    obs_bg    null_mu  null_99      z\n','key');

allRows = {};
for ki = 1:numel(keyFiles)
    fl = loadKey(fullfile(KEYS, keyFiles{ki}));
    pt = repmat('?', 1, numel(nums));
    v = nums >= 1 & nums <= numel(fl);
    pt(v) = fl(nums(v));
    letters = pt(pt >= 'A' & pt <= 'Z');
    N = numel(letters);
    baseBg = bigramScore(letters, logP);
    fprintf('%-6s  baseline (no transposition) bg = %.3f\n', keyShort{ki}, baseBg);

    for k = 2:20
        rows = ceil(N / k);
        pad = repmat('?', 1, rows * k); pad(1:N) = letters;
        M = reshape(pad, k, rows).'; out = M(:).';
        out = out(out >= 'A' & out <= 'Z');
        obs = bigramScore(out, logP);
        % shuffle null
        nullVals = zeros(NSHUF, 1);
        for s = 1:NSHUF
            sh = letters(randperm(N));
            padS = repmat('?', 1, rows * k); padS(1:N) = sh;
            MS = reshape(padS, k, rows).'; sout = MS(:).';
            sout = sout(sout >= 'A' & sout <= 'Z');
            nullVals(s) = bigramScore(sout, logP);
        end
        z = (obs - mean(nullVals)) / std(nullVals);
        verdict = ''; if obs >= -3.0 && z >= 5, verdict = '  ** HIT **'; end
        fprintf('%-6s %2d   %7.3f   %7.3f  %7.3f  %+6.2f%s\n', ...
                keyShort{ki}, k, obs, mean(nullVals), quantile(nullVals,0.99), z, verdict);
        allRows(end+1,:) = {keyShort{ki}, 'identity', k, obs, z}; %#ok<SAGROW>
    end
end

% Permutation sweep for small k (2..6) per key
fprintf('\n=== Cipher 3 × transposition (all column perms, k = 2..6) ===\n');
fprintf('%-6s  k  nP   best_bg   best_z   best_perm   sample (first 60)\n', 'key');
for ki = 1:numel(keyFiles)
    fl = loadKey(fullfile(KEYS, keyFiles{ki}));
    pt = repmat('?', 1, numel(nums));
    v = nums >= 1 & nums <= numel(fl);
    pt(v) = fl(nums(v));
    letters = pt(pt >= 'A' & pt <= 'Z');
    N = numel(letters);

    for k = 2:6
        permsK = perms(1:k); nP = size(permsK, 1);
        rows = ceil(N / k);
        pad = repmat('?', 1, rows * k); pad(1:N) = letters;
        M = reshape(pad, k, rows).';

        % null: for each shuffle, take max over perms
        nullBest = zeros(NSHUF, 1);
        for s = 1:NSHUF
            sh = letters(randperm(N));
            padS = repmat('?', 1, rows * k); padS(1:N) = sh;
            MS = reshape(padS, k, rows).';
            bestSh = -Inf;
            for p = 1:nP
                sout = MS(:, permsK(p,:)); so = sout(:).';
                so = so(so >= 'A' & so <= 'Z');
                b = bigramScore(so, logP);
                if b > bestSh, bestSh = b; end
            end
            nullBest(s) = bestSh;
        end

        bestObs = -Inf; bestPerm = []; bestOut = '';
        for p = 1:nP
            out = M(:, permsK(p,:)); out = out(:).';
            out = out(out >= 'A' & out <= 'Z');
            b = bigramScore(out, logP);
            if b > bestObs, bestObs = b; bestPerm = permsK(p,:); bestOut = out; end
        end
        z = (bestObs - mean(nullBest)) / std(nullBest);
        verdict = ''; if bestObs >= -3.0 && z >= 5, verdict = '  ** HIT **'; end
        fprintf('%-6s %2d %4d   %7.3f   %+6.2f   %-12s  %s%s\n', ...
                keyShort{ki}, k, nP, bestObs, z, mat2str(bestPerm), ...
                bestOut(1:min(60,end)), verdict);
        allRows(end+1,:) = {keyShort{ki}, 'perm', k, bestObs, z}; %#ok<SAGROW>
    end
end

% Persist
fid = fopen(fullfile(RESULTS, 'tier2_c3_transposition.csv'), 'w');
fprintf(fid, 'key,scheme,k,bigram,z\n');
for r = 1:size(allRows,1)
    fprintf(fid, '%s,%s,%d,%.4f,%.3f\n', allRows{r,:});
end
fclose(fid);

bestBg = -Inf; bestRow = [];
for r = 1:size(allRows,1)
    if allRows{r,4} > bestBg, bestBg = allRows{r,4}; bestRow = allRows(r,:); end
end
fprintf('\n=== Verdict ===\n');
fprintf('Best transposition for c3: %s, %s, k=%d, bg=%.3f, z=%.2f\n', ...
        bestRow{1}, bestRow{2}, bestRow{3}, bestRow{4}, bestRow{5});
if bestRow{4} >= -3.0 && bestRow{5} >= 5
    fprintf('** HIT ** — investigate this cipher 3 transposition further\n');
else
    fprintf('NO transposition signal across 5 keys × 25 schemes. c3 not a book + columnar transposition cipher.\n');
end
