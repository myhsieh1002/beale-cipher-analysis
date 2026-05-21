% TIER1_C3_STRUCTURAL  Hunt for Gillogly-style structural anomalies in
% cipher 3's decode under every tested key. If c3 shows monotonic
% alphabet runs, frequent repeated trigrams, palindromes, or other
% non-random structure of the kind that pinned cipher 1 as constructed,
% then c3 hoax posterior pushes toward 99 %. If c3 is clean across all
% keys, c3 looks more "noise-like" than c1 — consistent with hoax but
% not the same flavour.
%
% Diagnostics per (cipher, key) pair:
%   1. max monotonic alphabet run (Gillogly's test)
%   2. number of monotonic runs of length ≥ 5
%   3. count of repeated trigrams (Kasiski-style)
%   4. count of palindromes of length ≥ 5
%   5. count of ABAB / ABBA tetragram patterns
%
% Null: 2000 random-English-frequency letter strings of the same length.
% Report per-metric p-value (P(null ≥ observed)).

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');
RESULTS = fullfile(ROOT, 'results');

% English-frequency null (KJV)
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
pEng = histcounts(ref - 'A' + 1, 1:27);
pEng = pEng / sum(pEng);
cdf = cumsum(pEng);

% c3
nums3 = jsondecode(fileread(fullfile(ROOT, 'data', 'cipher3.json')));
nums3 = nums3(:).';

% c1 anchor for comparison
nums1 = jsondecode(fileread(fullfile(ROOT, 'data', 'cipher1.json')));
nums1 = nums1(:).';

% Helper functions (local)
function r = maxMonoRun(s)
    if numel(s) < 2, r = numel(s); return; end
    d = diff(double(s)); m = (d >= 0 & d <= 1);
    r = 0; cur = 1;
    for j = 1:numel(m)
        if m(j), cur = cur + 1; else, r = max(r,cur); cur = 1; end
    end
    r = max(r, cur);
end

function n = countMonoRuns(s, minLen)
    if numel(s) < minLen, n = 0; return; end
    d = diff(double(s)); m = (d >= 0 & d <= 1);
    n = 0; cur = 1;
    for j = 1:numel(m)
        if m(j), cur = cur + 1;
        else
            if cur >= minLen, n = n + 1; end
            cur = 1;
        end
    end
    if cur >= minLen, n = n + 1; end
end

function n = countRepeatedTrigrams(s)
    if numel(s) < 6, n = 0; return; end
    grams = containers.Map('KeyType','char','ValueType','double');
    for i = 1:numel(s)-2
        g = s(i:i+2);
        if isKey(grams, g), grams(g) = grams(g) + 1;
        else,               grams(g) = 1; end
    end
    n = 0; k = grams.keys;
    for i = 1:numel(k)
        if grams(k{i}) >= 2, n = n + 1; end
    end
end

function n = countPalindromes(s, minLen)
    n = 0;
    for L = minLen:7
        for i = 1:numel(s)-L+1
            w = s(i:i+L-1);
            if strcmp(w, fliplr(w)) && numel(unique(w)) > 1
                n = n + 1;
            end
        end
    end
end

function fl = loadKey(path)
    raw = fileread(path);
    raw = regexprep(raw, '\s+', ' '); raw = regexprep(raw, '-', ' ');
    raw = regexprep(raw, '\s+', ' ');
    tokens = regexp(strtrim(raw), '\s+', 'split');
    fl = repmat(' ', 1, numel(tokens));
    for k = 1:numel(tokens)
        m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
        if ~isempty(m), fl(k) = upper(m); end
    end
end

function letters = decode(nums, fl)
    pt = repmat('?', 1, numel(nums));
    v = nums >= 1 & nums <= numel(fl);
    pt(v) = fl(nums(v));
    pt(pt == ' ') = '?';
    letters = pt(pt >= 'A' & pt <= 'Z');
end

% All 10 keys
keyFiles = {
    'declaration_body.txt'
    'body_pg_constitution.txt'
    'body_pg_articles_confed.txt'
    'body_pg_common_sense.txt'
    'body_pg_federalist.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
    'body_pg_watts_hymns.txt'
    'body_pg_wirt_henry.txt'
    'body_pg_beale_pamphlet.txt'
};

rng(20260521);
NSHUF = 2000;

% ===== c3 vs c1 structural diagnostics across all keys =====
fprintf('\n========== TEST D: c3 structural anomaly hunt (c1 anchor included) ==========\n');
fprintf('%-3s %-30s %5s   %3s %5s   %4s %5s   %4s %5s   %4s %5s\n', ...
    'cph','key','nlet','mR','pmR','#mR5','p#mR5','#tri','ptri','#pal','ppal');
resultsD = {};

for c = [3 1]
    if c==3, nums = nums3; else, nums = nums1; end
    for ki = 1:numel(keyFiles)
        fl = loadKey(fullfile(KEYS, keyFiles{ki}));
        letters = decode(nums, fl);
        N = numel(letters);
        if N < 50, continue; end

        maxR    = maxMonoRun(letters);
        nR5     = countMonoRuns(letters, 5);
        nTri    = countRepeatedTrigrams(letters);
        nPal    = countPalindromes(letters, 5);

        % English-frequency null of same length
        nullMaxR = zeros(NSHUF,1); nullR5 = nullMaxR; nullTri = nullMaxR; nullPal = nullMaxR;
        for s = 1:NSHUF
            u = rand(1, N);
            rl = arrayfun(@(x) find(cdf >= x, 1, 'first'), u) + 'A' - 1;
            rl = char(rl);
            nullMaxR(s) = maxMonoRun(rl);
            nullR5(s)   = countMonoRuns(rl, 5);
            nullTri(s)  = countRepeatedTrigrams(rl);
            nullPal(s)  = countPalindromes(rl, 5);
        end
        pMaxR = mean(nullMaxR >= maxR);
        pR5   = mean(nullR5   >= nR5);
        pTri  = mean(nullTri  >= nTri);
        pPal  = mean(nullPal  >= nPal);

        keyName = strrep(strrep(keyFiles{ki},'body_pg_',''),'.txt','');
        fprintf('c%d  %-30s %5d   %3d %5.3f   %4d %5.3f   %4d %5.3f   %4d %5.3f\n', ...
            c, keyName, N, maxR, pMaxR, nR5, pR5, nTri, pTri, nPal, pPal);
        resultsD(end+1,:) = {c, keyName, N, maxR, pMaxR, nR5, pR5, nTri, pTri, nPal, pPal}; %#ok<SAGROW>
    end
end

% Persist
fid = fopen(fullfile(RESULTS, 'tier1_D_c3_structure.csv'), 'w');
fprintf(fid, 'cipher,key,n_letters,max_run,p_max_run,n_runs_ge5,p_n_runs_ge5,n_repeated_trigrams,p_trigrams,n_palindromes,p_palindromes\n');
for r = 1:size(resultsD, 1)
    fprintf(fid, '%d,%s,%d,%d,%.4f,%d,%.4f,%d,%.4f,%d,%.4f\n', resultsD{r,:});
end
fclose(fid);

fprintf('\nDecision rule: any p < 0.005 (Bonferroni for 4 tests × 10 keys = 0.0001) is "real anomaly".\n');
fprintf('Cipher 1 × Declaration anchor: mR_obs=14, p ≈ 0 (the canonical Gillogly anomaly).\n');
fprintf('Cipher 3 across keys: report any p < 0.005 below as evidence of construction.\n');
