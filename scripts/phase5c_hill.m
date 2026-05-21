% HILL2X2_BRUTE  Brute-force the entire space of invertible 2×2 mod-26
% matrices as the candidate second-layer cipher on top of cipher 1's
% Declaration book-decode. Each matrix M is tried as the decryption
% matrix: P = M · C mod 26, where C is the cipher's letter pairs.
%
% |GL(2, Z/26Z)| = |GL(2, Z/2)| × |GL(2, Z/13)| = 6 × 24336 = 146,016
% (det must be coprime with 26 ⇔ coprime with both 2 and 13).
%
% Threshold: bigram ≥ −3.0 AND beat best-of-shuffled-null brute-force.
%
% Multiple-comparison baseline: with 146k matrices and bigram noise σ≈0.1
% around random-English-freq mean (−3.48), best-of-N expectation ≈ −3.08.
% So a real Hill signal must clear ≈ −3.0 noticeably.

% repo-relative; assume BEALE_REPO is pwd
if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO; KEYS=fullfile(ROOT,'keys');

% Bigram reference
ref = upper(fileread(fullfile(KEYS,'body_pg_kjv_bible.txt')));
ref = regexprep(ref,'[^A-Z]','');
cnt = zeros(26,26); idx = ref - 'A' + 1;
for k = 1:numel(idx)-1, cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1; end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));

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
if mod(N,2) == 1, letters = letters(1:end-1); N = N-1; end
fprintf('Cipher 1 × Declaration: %d letters → %d Hill pairs\n', N, N/2);

% Pre-encode pairs as numeric mod-26 columns
C = double(letters) - 'A';
C2 = reshape(C, 2, []);   % 2 × 255

% Enumerate invertible matrices
fprintf('Enumerating GL(2, Z/26Z)...\n');
matrices = zeros(4, 200000, 'int8');   % flat (a,b,c,d) columns
nMat = 0;
for a = 0:25
    for b = 0:25
        for c = 0:25
            for d = 0:25
                if gcd(mod(a*d - b*c, 26), 26) == 1
                    nMat = nMat + 1;
                    matrices(:, nMat) = [a; b; c; d];
                end
            end
        end
    end
end
matrices = matrices(:, 1:nMat);
fprintf('  found %d invertible matrices\n\n', nMat);

% Brute force
fprintf('Brute-forcing Hill decryption on cipher 1...\n');
bestBg = -Inf;
bestM = [];
bestPlain = '';
topK = 10;
topBg = -Inf(topK,1);
topM = zeros(4, topK);
topPlain = cell(topK,1);

tic;
for i = 1:nMat
    a = double(matrices(1,i)); b = double(matrices(2,i));
    c = double(matrices(3,i)); d = double(matrices(4,i));
    P = mod([a b; c d] * C2, 26);
    plain = char(P(:)' + 'A');
    % bigram score
    ii = double(plain) - 'A' + 1;
    bg = mean(logP(sub2ind(size(logP), ii(1:end-1), ii(2:end))));
    if bg > min(topBg)
        [~, k] = min(topBg);
        topBg(k) = bg; topM(:,k) = [a;b;c;d]; topPlain{k} = plain;
    end
    if bg > bestBg
        bestBg = bg; bestM = [a b; c d]; bestPlain = plain;
    end
    if mod(i, 20000) == 0
        fprintf('  progress %d/%d (%.0f%%), best so far = %.3f\n', i, nMat, 100*i/nMat, bestBg);
    end
end
t = toc;
fprintf('Done in %.1f s. Best bigram = %.3f\n\n', t, bestBg);

% Sort top-10
[topBg, ord] = sort(topBg, 'descend');
topM = topM(:, ord);
topPlain = topPlain(ord);
fprintf('=== Top-10 Hill matrices by bigram ===\n');
for k = 1:topK
    M = reshape(topM(:,k), 2, 2);
    fprintf('  rank %2d  bg=%.4f  M=[%d %d ; %d %d]\n    plain first 60: %s\n', ...
            k, topBg(k), M(1,1), M(1,2), M(2,1), M(2,2), topPlain{k}(1:min(60,end)));
end

% Best-of-shuffle null: random shuffles of the same 510 letters,
% brute-force find best Hill matrix per shuffle. Just 30 trials
% (each trial does 146k Hill ops).
fprintf('\n=== Null: best Hill bigram from random letter shuffles (n=30) ===\n');
rng(20260521);
nullBest = zeros(30, 1);
for trial = 1:30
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
    fprintf('  trial %2d: best Hill bg = %.3f\n', trial, nb);
end
fprintf('Null best-Hill: mean=%.3f  99%%-ile=%.3f  max=%.3f\n', ...
        mean(nullBest), quantile(nullBest,0.99), max(nullBest));
fprintf('Observed best Hill bg = %.3f, z = %.2f\n', ...
        bestBg, (bestBg - mean(nullBest)) / std(nullBest));

if bestBg > quantile(nullBest, 0.99) && bestBg >= -3.0
    fprintf('** POSSIBLE HIT ** observed beats null 99%% AND clears bigram ≥ −3.0\n');
else
    fprintf('NO Hill 2×2 signal — observed indistinguishable from best-of-brute on random shuffle.\n');
end

% Save top-10 + null distribution
save(fullfile(ROOT, 'results', 'phase5c_hill_results.mat'), ...
     'topBg', 'topM', 'topPlain', 'nullBest', 'bestBg');
