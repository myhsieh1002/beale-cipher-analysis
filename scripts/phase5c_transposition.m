% TRANSPOSITION_SWEEP  Test columnar-transposition second layer on
% cipher 1 × Declaration book-decode (510 in-range letters).
%
% For each period k = 2..20:
%   - read letters into ceil(N/k)×k grid row-wise (pad with '?')
%   - emit by reading columns in identity order 1..k
%   - score bigram log-prob vs KJV model
% For small k = 2..6, additionally try all k! column read-orders.
%
% Threshold: bigram ≥ −3.0 AND z ≥ +5 vs shuffle null (2000 perms of
% original letters; preserves unigram).

% repo-relative; assume BEALE_REPO is pwd
if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO; KEYS=fullfile(ROOT,'keys');

% Reference bigram model
ref = upper(fileread(fullfile(KEYS,'body_pg_kjv_bible.txt')));
ref = regexprep(ref,'[^A-Z]','');
cnt = zeros(26,26); idx = ref - 'A' + 1;
for k = 1:numel(idx)-1, cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1; end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));

function bg = bigramScore(letters, logP)
    s = letters(letters>='A' & letters<='Z');
    if numel(s) < 2, bg = NaN; return; end
    i = double(s) - 'A' + 1;
    bg = mean(logP(sub2ind(size(logP), i(1:end-1), i(2:end))));
end

% Cipher 1 × Declaration in-range letters
nums = jsondecode(fileread('cipher1.json')); nums=nums(:).';
raw = fileread(fullfile(KEYS,'declaration_body.txt'));
raw = regexprep(raw,'\s+',' '); raw = regexprep(raw,'-',' '); raw = regexprep(raw,'\s+',' ');
tokens = regexp(strtrim(raw),'\s+','split');
fl = repmat(' ',1,numel(tokens));
for k=1:numel(tokens), m=regexp(tokens{k},'[A-Za-z]','match','once'); if ~isempty(m), fl(k)=upper(m); end; end
pt = repmat('?',1,numel(nums));
v = nums>=1 & nums<=numel(fl); pt(v) = fl(nums(v));
letters = pt(pt>='A'&pt<='Z');
N = numel(letters);
fprintf('Cipher 1 × Declaration: %d letters\n', N);
fprintf('Baseline (no transposition) bigram = %.3f\n\n', bigramScore(letters, logP));

% Shuffle null for each k (identity order)
rng(20260521);
NSHUF = 1000;
fprintf('=== Identity column-order transposition (k = 2..20) ===\n');
fprintf('  k    obs_bg    null_mu  null_99      z\n');
rowsId = {};
for k = 2:20
    % transpose: read by columns
    rows = ceil(N/k);
    pad = repmat('?',1,rows*k);
    pad(1:N) = letters;
    M = reshape(pad, k, rows).';   % rows × k
    out = M(:).';                  % column-major read = column-wise
    out = out(out>='A'&out<='Z');
    obs = bigramScore(out, logP);

    nullVals = zeros(NSHUF,1);
    for s = 1:NSHUF
        sh = letters(randperm(N));
        padS = repmat('?',1,rows*k); padS(1:N) = sh;
        MS = reshape(padS, k, rows).';
        sout = MS(:).'; sout = sout(sout>='A'&sout<='Z');
        nullVals(s) = bigramScore(sout, logP);
    end
    z = (obs - mean(nullVals)) / std(nullVals);
    fprintf('  %2d   %7.3f   %7.3f  %7.3f  %+6.2f\n', ...
            k, obs, mean(nullVals), quantile(nullVals,0.99), z);
    rowsId(end+1,:) = {k, obs, z}; %#ok<SAGROW>
end

% All column permutations for small k = 2..6
fprintf('\n=== Column-permutation transposition (k = 2..6, all k!) ===\n');
fprintf('  k    n_perms   best_bg    best_z   best_perm   sample_out (first 60)\n');
permResults = {};
for k = 2:6
    perms_k = perms(1:k);
    nP = size(perms_k,1);
    rows = ceil(N/k);
    pad = repmat('?',1,rows*k); pad(1:N) = letters;
    M = reshape(pad, k, rows).';   % rows × k

    % Precompute null for this k under same shuffle scheme & best perm idea
    % Use identity-perm null and assume best of k! perms exceeds null tail
    nullBest = zeros(NSHUF,1);
    for s = 1:NSHUF
        sh = letters(randperm(N));
        padS = repmat('?',1,rows*k); padS(1:N) = sh;
        MS = reshape(padS, k, rows).';
        % Try all perms for this shuffled string, take max
        bestSh = -Inf;
        for p = 1:nP
            sout = MS(:, perms_k(p,:));
            so = sout(:).'; so = so(so>='A'&so<='Z');
            b = bigramScore(so, logP);
            if b > bestSh, bestSh = b; end
        end
        nullBest(s) = bestSh;
    end

    bestObs = -Inf; bestPerm = []; bestOut = '';
    for p = 1:nP
        out = M(:, perms_k(p,:));
        out = out(:).'; out = out(out>='A'&out<='Z');
        b = bigramScore(out, logP);
        if b > bestObs, bestObs = b; bestPerm = perms_k(p,:); bestOut = out; end
    end
    z = (bestObs - mean(nullBest)) / std(nullBest);
    fprintf('  %d    %6d    %7.3f   %+6.2f   %-12s  %s\n', ...
            k, nP, bestObs, z, mat2str(bestPerm), bestOut(1:min(60,end)));
    permResults(end+1,:) = {k, nP, bestObs, z, bestPerm}; %#ok<SAGROW>
end

% Verdict
fprintf('\n=== Verdict ===\n');
bestK = []; bestBg = -Inf; bestZ = -Inf;
for r = 1:size(rowsId,1)
    if rowsId{r,2} > bestBg, bestBg = rowsId{r,2}; bestK = rowsId{r,1}; bestZ = rowsId{r,3}; end
end
for r = 1:size(permResults,1)
    if permResults{r,3} > bestBg, bestBg = permResults{r,3}; bestK = permResults{r,1}; bestZ = permResults{r,4}; end
end
fprintf('Best transposition: k=%d, bigram=%.3f, z=%.2f\n', bestK, bestBg, bestZ);
if bestBg >= -3.0 && bestZ >= 5
    fprintf('** HIT ** transposition cracks cipher 1 (bigram ≥ −3.0 AND z ≥ +5)\n');
elseif bestBg >= -3.2
    fprintf('Possible weak signal (bigram > −3.2). Inspect manually.\n');
else
    fprintf('NO transposition signal. Cipher 1 not a book + columnar transposition cipher.\n');
end
