% PHASE5_AUDIT  Robustness checks on Phase 3/4 conclusions.
%
% Audit A: Bigram model dependence.
%   A1: Re-train on Early-19c American (Irving Sketch-Book PG#2048 +
%       Cooper Pioneers PG#2275; note user-supplied PG#2105 was Carlyle).
%   A2: Re-train on Federalist + Common Sense (period-American).
%   Re-score: c2 x Declaration, c1 x KJV Caesar-1, c1 and c3 x 7 keys.
%
% Audit B: Null-distribution audit.
%   B1: Uniform-int null vs empirical-resample null for c2 x Declaration.
%   B2: For Gillogly max-run: alternative null = random integers into the
%       Declaration (matching first-letter distribution of key), compared
%       to English-frequency null.
%
% Audit C: Reproducibility - decode c2 x Declaration end-to-end and dump
%   first 120 chars.

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');

rng(20260521);

%% ========================================================================
%% Load ciphers and keys
%% ========================================================================
cipherNums = cell(1,3);
for c = 1:3
    cipherNums{c} = jsondecode(fileread(fullfile(ROOT, 'data', sprintf('cipher%d.json', c))));
    cipherNums{c} = cipherNums{c}(:).';
end

keyFiles = {
    'declaration_body.txt'
    'body_pg_constitution.txt'
    'body_pg_articles_confed.txt'
    'body_pg_common_sense.txt'
    'body_pg_federalist.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
};
keyData = cell(size(keyFiles));
for i = 1:numel(keyFiles)
    keyData{i} = tokenizeKey(fullfile(KEYS, keyFiles{i}));
end
declFL = keyData{strcmp(keyFiles,'declaration_body.txt')};
kjvFL  = keyData{strcmp(keyFiles,'body_pg_kjv_bible.txt')};

%% ========================================================================
%% Build three bigram models
%%   M_KJV : original phase 3/4 reference
%%   M_AM  : Irving Sketch + Cooper Pioneers (early-19c American)
%%   M_FED : Federalist Papers + Common Sense (period-American political)
%% ========================================================================
fprintf('=== Building bigram models ===\n');

% M_KJV
refKJV = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
refKJV = regexprep(refKJV, '[^A-Z]', '');
M_KJV = buildBigram(refKJV);
fprintf('M_KJV : %d letters\n', numel(refKJV));

% M_AM: strip Gutenberg front/back matter
irving = stripGutenberg(fileread(fullfile(KEYS, 'pg2048_irving_sketchbook.txt')));
cooper = stripGutenberg(fileread(fullfile(KEYS, 'pg2275_cooper_pioneers.txt')));
refAM = upper([irving ' ' cooper]);
refAM = regexprep(refAM, '[^A-Z]', '');
M_AM = buildBigram(refAM);
fprintf('M_AM  : %d letters (Irving+Cooper Pioneers PG#2275)\n', numel(refAM));

% M_FED
fed = fileread(fullfile(KEYS, 'body_pg_federalist.txt'));
cs  = fileread(fullfile(KEYS, 'body_pg_common_sense.txt'));
refFED = upper([fed ' ' cs]);
refFED = regexprep(refFED, '[^A-Z]', '');
M_FED = buildBigram(refFED);
fprintf('M_FED : %d letters (Federalist + Common Sense)\n', numel(refFED));

models = struct('KJV', M_KJV, 'AM', M_AM, 'FED', M_FED);
modelNames = {'KJV','AM','FED'};

%% ========================================================================
%% Reproducibility: c2 x Declaration
%% ========================================================================
fprintf('\n=== AUDIT C: reproducibility of c2 x Declaration ===\n');
pt2 = decodeWith(cipherNums{2}, declFL);
fprintf('Declaration first-letters available: %d, max c2 num = %d\n', ...
        numel(declFL), max(cipherNums{2}));
fprintf('Full decoded length: %d\n', numel(pt2));
fprintf('First 120 chars:\n%s\n', pt2(1:min(120,end)));

% Compare against canonical (allow Beale errors)
canon120 = 'IHAVEDEPOSITEDINTHECOUNTYOFBEDFORDABOUTFOURMILESFROMBUFORDSINANEXCAVATIONORVAULTSIXFEETBELOWTHESURFACEOFTHEGROUNDTHEFOLLO';
n = min(numel(canon120), numel(pt2));
match = sum(canon120(1:n) == pt2(1:n));
fprintf('Match vs canonical first %d chars: %d/%d (%.1f%%)\n', n, match, n, 100*match/n);

%% ========================================================================
%% Audit A: bigram model dependence
%% ========================================================================
fprintf('\n=== AUDIT A: bigram model dependence ===\n');

% Helper: score a (cipher, key, optional Caesar shift) under one model
% returns observed bg score and z vs uniform-int-into-key null (NPERM=200)
NPERM = 200;

% Build a list of test cases: {label, cipher_idx, key_idx, caesar_shift}
cases = {};
cases(end+1,:) = {'c2 x Declaration (Caesar 0)', 2, find(strcmp(keyFiles,'declaration_body.txt')), 0};
cases(end+1,:) = {'c1 x KJV Caesar 1',           1, find(strcmp(keyFiles,'body_pg_kjv_bible.txt')), 1};
for k = 1:numel(keyFiles)
    cases(end+1,:) = {sprintf('c1 x %s', keyFiles{k}), 1, k, 0}; %#ok<SAGROW>
end
for k = 1:numel(keyFiles)
    cases(end+1,:) = {sprintf('c3 x %s', keyFiles{k}), 3, k, 0}; %#ok<SAGROW>
end

nCases = size(cases,1);
auditA = struct('label',{},'KJV_bg',{},'KJV_z',{},'AM_bg',{},'AM_z',{},'FED_bg',{},'FED_z',{});

for r = 1:nCases
    lab = cases{r,1}; cIdx = cases{r,2}; kIdx = cases{r,3}; sh = cases{r,4};
    nums = cipherNums{cIdx};
    fl   = keyData{kIdx};
    if max(nums) > numel(fl)
        auditA(r).label = lab;
        for m = 1:3
            auditA(r).([modelNames{m} '_bg']) = NaN;
            auditA(r).([modelNames{m} '_z'])  = NaN;
        end
        continue;
    end

    pt = decodeWith(nums, fl);
    letters0 = pt(pt >= 'A' & pt <= 'Z');
    obsLet = applyCaesar(letters0, sh);

    % Build null draws once: 200 random-int decodes -> letter strings
    L = numel(nums); maxN = max(nums);
    nullLet = cell(NPERM,1);
    for p = 1:NPERM
        rNums = randi(maxN, 1, L);
        rPt = decodeWith(rNums, fl);
        rL  = rPt(rPt >= 'A' & rPt <= 'Z');
        nullLet{p} = applyCaesar(rL, sh);
    end

    auditA(r).label = lab;
    for m = 1:3
        M = models.(modelNames{m});
        obsBg = bigramScore(obsLet, M);
        nullBg = zeros(NPERM,1);
        for p = 1:NPERM, nullBg(p) = bigramScore(nullLet{p}, M); end
        z = (obsBg - mean(nullBg)) / std(nullBg);
        auditA(r).([modelNames{m} '_bg']) = obsBg;
        auditA(r).([modelNames{m} '_z'])  = z;
    end
    fprintf('  %-45s  KJV=%6.2f(z=%+5.1f)  AM=%6.2f(z=%+5.1f)  FED=%6.2f(z=%+5.1f)\n', ...
        auditA(r).label, auditA(r).KJV_bg, auditA(r).KJV_z, ...
        auditA(r).AM_bg, auditA(r).AM_z, ...
        auditA(r).FED_bg, auditA(r).FED_z);
end

%% ========================================================================
%% Audit B1: empirical-resample null
%% ========================================================================
fprintf('\n=== AUDIT B1: empirical-resample null on c2 x Declaration ===\n');

nums2 = cipherNums{2};
fl    = declFL;
pt    = decodeWith(nums2, fl);
let0  = pt(pt >= 'A' & pt <= 'Z');
obsBg_KJV = bigramScore(let0, M_KJV);

L = numel(nums2); maxN = max(nums2);
NPERM_B = 500;

% Null 1 - uniform int
nullU = zeros(NPERM_B,1);
for p = 1:NPERM_B
    rNums = randi(maxN, 1, L);
    rL = decodeLetters(rNums, fl);
    nullU(p) = bigramScore(rL, M_KJV);
end

% Null 2 - empirical resample from observed cipher numbers (with replacement)
nullE = zeros(NPERM_B,1);
for p = 1:NPERM_B
    rNums = nums2(randi(L, 1, L));
    rL = decodeLetters(rNums, fl);
    nullE(p) = bigramScore(rL, M_KJV);
end

zU = (obsBg_KJV - mean(nullU)) / std(nullU);
zE = (obsBg_KJV - mean(nullE)) / std(nullE);
fprintf('c2 x Declaration obs bg (KJV model) = %.3f\n', obsBg_KJV);
fprintf('  Uniform-int null:  mean=%.3f  std=%.3f  z=%+.2f\n', mean(nullU), std(nullU), zU);
fprintf('  Empirical-resample null: mean=%.3f  std=%.3f  z=%+.2f\n', mean(nullE), std(nullE), zE);

auditB1.obs   = obsBg_KJV;
auditB1.muU   = mean(nullU); auditB1.sdU = std(nullU); auditB1.zU = zU;
auditB1.muE   = mean(nullE); auditB1.sdE = std(nullE); auditB1.zE = zE;

%% Also recompute c1 x KJV Caesar-1 under empirical null for completeness
nums1 = cipherNums{1};
fl1   = kjvFL;
pt1   = decodeWith(nums1, fl1);
let1  = pt1(pt1 >= 'A' & pt1 <= 'Z');
obs1  = bigramScore(applyCaesar(let1,1), M_KJV);

L1 = numel(nums1); maxN1 = max(nums1);
nullU1 = zeros(NPERM_B,1); nullE1 = zeros(NPERM_B,1);
for p = 1:NPERM_B
    rNums = randi(maxN1, 1, L1);
    rL = decodeLetters(rNums, fl1);
    nullU1(p) = bigramScore(applyCaesar(rL,1), M_KJV);
    rNums2 = nums1(randi(L1, 1, L1));
    rL2 = decodeLetters(rNums2, fl1);
    nullE1(p) = bigramScore(applyCaesar(rL2,1), M_KJV);
end
zU1 = (obs1 - mean(nullU1)) / std(nullU1);
zE1 = (obs1 - mean(nullE1)) / std(nullE1);
fprintf('c1 x KJV Caesar-1 obs bg = %.3f\n', obs1);
fprintf('  Uniform-int null z=%+.2f\n', zU1);
fprintf('  Empirical-resample null z=%+.2f\n', zE1);
auditB1.c1_obs = obs1;
auditB1.c1_zU = zU1; auditB1.c1_zE = zE1;

%% ========================================================================
%% Audit B2: alternative null for Gillogly max-run
%% ========================================================================
fprintf('\n=== AUDIT B2: Gillogly max-run with alternative null ===\n');

% Reproduce the observed run statistic in cipher 1 x Declaration
inRange = nums1 >= 1 & nums1 <= numel(declFL);
ptG = repmat('?', 1, numel(nums1));
ptG(inRange) = declFL(nums1(inRange));
lettersG = ptG(ptG >= 'A' & ptG <= 'Z');
LG = numel(lettersG);
fprintf('In-range letters: %d\n', LG);

[obsCountG, obsMaxG] = countMonoRuns(lettersG);
fprintf('Observed runs of len>=5: %d   max run len: %d\n', obsCountG, obsMaxG);

% Null A: English-frequency (KJV-derived unigram)
ucnt = histcounts(double(refKJV) - 'A' + 1, 1:27);
pEng = ucnt / sum(ucnt);
cdf  = cumsum(pEng);

NTRIAL = 2000;
nullA_count = zeros(NTRIAL,1); nullA_max = zeros(NTRIAL,1);
nullB_count = zeros(NTRIAL,1); nullB_max = zeros(NTRIAL,1);

declMaxN = numel(declFL);
for t = 1:NTRIAL
    % Null A: English-frequency letters
    u = rand(1, LG);
    rl = arrayfun(@(x) find(cdf >= x, 1, 'first'), u) + 'A' - 1;
    [nullA_count(t), nullA_max(t)] = countMonoRuns(char(rl));

    % Null B: random integers into Declaration first-letters distribution
    rNums = randi(declMaxN, 1, LG);
    rL = declFL(rNums);
    rL = rL(rL >= 'A' & rL <= 'Z');
    if numel(rL) < 2, nullB_count(t)=0; nullB_max(t)=0; continue; end
    [nullB_count(t), nullB_max(t)] = countMonoRuns(rL);
end

pA_count = mean(nullA_count >= obsCountG);
pA_max   = mean(nullA_max   >= obsMaxG);
pB_count = mean(nullB_count >= obsCountG);
pB_max   = mean(nullB_max   >= obsMaxG);
fprintf('Null A (English-freq, n=%d): p(count>=%d)=%.4f  p(maxlen>=%d)=%.4f\n', ...
        NTRIAL, obsCountG, pA_count, obsMaxG, pA_max);
fprintf('Null B (rand int into Decl, n=%d): p(count>=%d)=%.4f  p(maxlen>=%d)=%.4f\n', ...
        NTRIAL, obsCountG, pB_count, obsMaxG, pB_max);
fprintf('Null A max-len distribution: mean=%.2f  99%%-ile=%.0f\n', mean(nullA_max), quantile(nullA_max,0.99));
fprintf('Null B max-len distribution: mean=%.2f  99%%-ile=%.0f\n', mean(nullB_max), quantile(nullB_max,0.99));

auditB2.obsCount = obsCountG; auditB2.obsMax = obsMaxG;
auditB2.A_pcount = pA_count;  auditB2.A_pmax = pA_max;
auditB2.B_pcount = pB_count;  auditB2.B_pmax = pB_max;
auditB2.A_mean_max = mean(nullA_max); auditB2.A_q99_max = quantile(nullA_max,0.99);
auditB2.B_mean_max = mean(nullB_max); auditB2.B_q99_max = quantile(nullB_max,0.99);

%% ========================================================================
%% Save raw results for the markdown writer
%% ========================================================================
save(fullfile(ROOT, 'results', 'phase5_audit_results.mat'), 'auditA','auditB1','auditB2','cases','modelNames');
fprintf('\nSaved phase5_audit_results.mat\n');

%% ========================================================================
%% Helpers
%% ========================================================================
function fl = tokenizeKey(path)
    raw = fileread(path);
    raw = regexprep(raw, '\s+', ' ');
    raw = regexprep(raw, '-', ' ');
    raw = regexprep(raw, '\s+', ' ');
    toks = regexp(strtrim(raw), '\s+', 'split');
    fl = repmat(' ', 1, numel(toks));
    for k = 1:numel(toks)
        m = regexp(toks{k}, '[A-Za-z]', 'match', 'once');
        if ~isempty(m), fl(k) = upper(m); end
    end
end

function pt = decodeWith(nums, fl)
    pt = repmat('?', 1, numel(nums));
    valid = nums >= 1 & nums <= numel(fl);
    pt(valid) = fl(nums(valid));
    pt(pt == ' ') = '?';
end

function letters = decodeLetters(nums, fl)
    pt = decodeWith(nums, fl);
    letters = pt(pt >= 'A' & pt <= 'Z');
end

function M = buildBigram(ref)
    cnt = zeros(26,26);
    idx = double(ref) - 'A' + 1;
    for k = 1:numel(idx)-1
        cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1;
    end
    cnt = cnt + 1;
    M = log(cnt ./ sum(cnt,2));
end

function sc = bigramScore(letters, logP)
    if numel(letters) < 2, sc = NaN; return; end
    idx = double(letters) - 'A' + 1;
    sc = mean(logP(sub2ind(size(logP), idx(1:end-1), idx(2:end))));
end

function out = applyCaesar(letters, shift)
    if shift == 0, out = letters; return; end
    out = char(mod(double(letters) - 'A' - shift, 26) + 'A');
end

function [cnt, mx] = countMonoRuns(letters)
    if numel(letters) < 2, cnt=0; mx=0; return; end
    d = diff(double(letters));
    m = (d >= 0 & d <= 1);
    cnt = 0; mx = 0; i = 1;
    while i <= numel(m)
        if m(i)
            j = i; while j <= numel(m) && m(j), j = j + 1; end
            len = j - i + 1;
            if len >= 5, cnt = cnt + 1; end
            if len > mx, mx = len; end
            i = j + 1;
        else
            i = i + 1;
        end
    end
end

function body = stripGutenberg(raw)
    % keep text between *** START ... *** and *** END ... ***
    startMatch = regexp(raw, '\*\*\* START OF[^\n]*\*\*\*', 'end', 'once');
    endMatch   = regexp(raw, '\*\*\* END OF[^\n]*\*\*\*',   'start', 'once');
    if isempty(startMatch), startMatch = 1; end
    if isempty(endMatch),   endMatch = numel(raw); end
    body = raw(startMatch+1:endMatch-1);
end
