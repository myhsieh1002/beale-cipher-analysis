% KASISKI_IOC  Test for Vigenère-style periodicity in cipher 1's
% book-decoded letter string (Declaration of Independence, hyphen-split,
% in-range positions only). Falsifies or supports Pelling's
% double-encipherment hypothesis (Phase 5 Skeptic).
%
% Tests:
%   1. Kasiski examination — find repeated trigrams (and 4-grams),
%      record gap distances, take their GCD as candidate period.
%   2. Index of Coincidence (Friedman test) — for each candidate
%      keyword length L = 1..25, partition letters into L columns and
%      compute average column IoC. Real English single-stream ≈ 0.067;
%      Vigenère with period L has column IoC ≈ 0.067, mixed-stream IoC
%      ≈ 0.038–0.045 depending on L. A clear peak at L ≥ 2 = signal.
%   3. Friedman approximation for keyword length.
%
% Output: if any L has column-IoC ≥ 0.060 with strong margin over the
% L = 1 baseline, Pelling's hypothesis gains weight.

% repo-relative; assume BEALE_REPO is pwd
if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');

% Book-decode cipher 1 with Declaration (hyphen-split, in-range only)
nums = jsondecode(fileread(fullfile(ROOT, 'data', 'cipher1.json'))); nums = nums(:).';
raw = fileread(fullfile(KEYS, 'declaration_body.txt'));
raw = regexprep(raw, '\s+', ' '); raw = regexprep(raw, '-', ' '); raw = regexprep(raw, '\s+', ' ');
tokens = regexp(strtrim(raw), '\s+', 'split');
fl = repmat(' ', 1, numel(tokens));
for k=1:numel(tokens)
    m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
    if ~isempty(m), fl(k) = upper(m); end
end
inRange = nums >= 1 & nums <= numel(fl);
pt = repmat('?', 1, numel(nums));
pt(inRange) = fl(nums(inRange));
letters = pt(pt >= 'A' & pt <= 'Z');
fprintf('Cipher 1 × Declaration in-range letters: %d (of %d cipher numbers)\n', ...
        numel(letters), numel(nums));
fprintf('First 60: %s\n\n', letters(1:60));

% --- Kasiski exam: find repeated trigrams and 4-grams ---
fprintf('=== Kasiski exam ===\n');
for ngram = [3 4 5]
    repeats = containers.Map('KeyType','char','ValueType','any');
    for i = 1:numel(letters)-ngram+1
        g = letters(i:i+ngram-1);
        if isKey(repeats, g)
            v = repeats(g); v(end+1) = i; repeats(g) = v;
        else
            repeats(g) = i;
        end
    end
    % Collect gaps from repeated grams
    gaps = [];
    grams = repeats.keys;
    repeated = {};
    for ki = 1:numel(grams)
        g = grams{ki}; v = repeats(g);
        if numel(v) >= 2
            repeated{end+1} = struct('gram', g, 'positions', v, ...
                                     'diffs', diff(v)); %#ok<SAGROW>
            gaps = [gaps, diff(v)]; %#ok<AGROW>
        end
    end
    if isempty(gaps)
        fprintf('  %d-grams: no repeats.\n', ngram);
        continue;
    end
    fprintf('  %d-grams: %d distinct repeated (%d total gap measurements)\n', ...
            ngram, numel(repeated), numel(gaps));
    % Top 10 by repetition count
    [~, ord] = sort(cellfun(@(r) numel(r.positions), repeated), 'descend');
    fprintf('  Top repeated %d-grams (gram | positions | diffs):\n', ngram);
    for k = 1:min(8, numel(ord))
        r = repeated{ord(k)};
        fprintf('    %s  pos=%s  diffs=%s\n', r.gram, ...
                mat2str(r.positions), mat2str(r.diffs));
    end
    % Common factors of all gaps
    gapsCount = histcounts(gaps, 0.5:max(gaps)+0.5);
    [~, freqOrd] = sort(gapsCount, 'descend');
    fprintf('  Most common gap lengths: ');
    shown = 0;
    for k = 1:numel(freqOrd)
        len = freqOrd(k);
        if gapsCount(len) >= 2
            fprintf('%d×%d  ', len, gapsCount(len));
            shown = shown + 1;
            if shown >= 8, break; end
        end
    end
    fprintf('\n  Gap GCD candidate: %d\n\n', gcdAll(gaps));
end

% --- Index of Coincidence ---
fprintf('=== Index of Coincidence by keyword length ===\n');
fprintf('  L   col-IoC mean  col-IoC max  full-string IoC (L=1)\n');
fprintf('  Real English single-stream ≈ 0.067; uniform random ≈ 0.038\n');
fullIoC = computeIoC(letters);
fprintf('  1   %8.4f       %8.4f       (baseline)\n', fullIoC, fullIoC);
bestL = 1; bestIoC = fullIoC;
for L = 2:25
    cols = cell(L,1);
    for i = 1:numel(letters)
        cols{mod(i-1,L)+1}(end+1) = letters(i);
    end
    iocs = cellfun(@computeIoC, cols);
    fprintf('  %2d  %8.4f       %8.4f\n', L, mean(iocs), max(iocs));
    if mean(iocs) > bestIoC, bestIoC = mean(iocs); bestL = L; end
end

fprintf('\nBest column-IoC at L = %d: %.4f\n', bestL, bestIoC);
if bestIoC < 0.055
    fprintf('VERDICT: no clear Vigenère period. column-IoC stays well below English (0.067).\n');
    fprintf('  → Pelling double-encipherment hypothesis NOT supported by this test.\n');
elseif bestIoC < 0.060
    fprintf('VERDICT: marginal — column-IoC slightly above random but below English.\n');
    fprintf('  → Pelling hypothesis weakly supported; investigate L=%d further.\n', bestL);
else
    fprintf('VERDICT: STRONG Vigenère signal at L = %d (column-IoC = %.4f ≥ 0.060).\n', bestL, bestIoC);
    fprintf('  → Pelling hypothesis STRONGLY supported. Attempt key recovery.\n');
end

% Friedman keyword-length estimate
N = numel(letters);
fprintf('\nFriedman estimate: K ≈ (0.027 N) / ((N-1) IoC - 0.038 N + 0.065)\n');
denom = (N-1)*fullIoC - 0.038*N + 0.065;
if denom > 0
    Kfried = 0.027 * N / denom;
    fprintf('  Friedman K = %.2f (full-string IoC = %.4f)\n', Kfried, fullIoC);
else
    fprintf('  Friedman estimate undefined (denominator non-positive)\n');
end

% Persist
fid = fopen(fullfile(ROOT, 'results', 'phase5b_kasiski_ioc.txt'), 'w');
fprintf(fid, 'Cipher 1 × Declaration book-decode (510 in-range letters)\n');
fprintf(fid, 'Best column-IoC at L=%d: %.4f\n', bestL, bestIoC);
fprintf(fid, 'Full-string IoC: %.4f\n', fullIoC);
fclose(fid);


% ===== helpers =====
function ioc = computeIoC(s)
    s = s(s >= 'A' & s <= 'Z');
    n = numel(s);
    if n < 2, ioc = NaN; return; end
    c = histcounts(double(s) - 'A' + 1, 1:27);
    ioc = sum(c .* (c - 1)) / (n * (n - 1));
end

function g = gcdAll(v)
    g = v(1);
    for i = 2:numel(v), g = gcd(g, v(i)); end
end
