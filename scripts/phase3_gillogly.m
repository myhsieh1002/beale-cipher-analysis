% GILLOGLY_TEST  Reproduce Gillogly's 1980 alphabet-string anomaly.
% Decode cipher 1 with Declaration of Independence, keeping ONLY positions
% whose cipher number is within the Declaration's word count. Look for
% suspicious near-alphabetic runs (ABCDEFG...) that suggest cipher 1 was
% constructed by Beale (or a hoaxer) FROM the Declaration but without a
% meaningful plaintext.

% repo-relative; assume BEALE_REPO is pwd

% Load
nums = jsondecode(fileread('cipher1.json'));
nums = nums(:).';

raw = fileread('keys/declaration_body.txt');
raw = regexprep(raw, '\s+', ' ');
raw = regexprep(raw, '-', ' ');
raw = regexprep(raw, '\s+', ' ');
tokens = regexp(strtrim(raw), '\s+', 'split');
fl = repmat(' ', 1, numel(tokens));
for k = 1:numel(tokens)
    m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
    if ~isempty(m), fl(k) = upper(m); end
end
fprintf('Declaration tokens: %d (max cipher1 num = %d, %.0f%% in range)\n', ...
        numel(fl), max(nums), 100*sum(nums<=numel(fl))/numel(nums));

% Decode in-range positions
inRange = nums >= 1 & nums <= numel(fl);
pt = repmat('?', 1, numel(nums));
pt(inRange) = fl(nums(inRange));

fprintf('\nFull decoded (? = out of range):\n');
for s = 1:60:numel(pt)
    e = min(s+59, numel(pt));
    fprintf('%4d: %s\n', s, pt(s:e));
end

% Extract just the in-range letters in order (no ?)
letters = pt(pt >= 'A' & pt <= 'Z');
fprintf('\nIn-range letter string (%d letters):\n', numel(letters));
for s = 1:60:numel(letters)
    e = min(s+59, numel(letters));
    fprintf('%4d: %s\n', s, letters(s:e));
end

% Detect monotonic alphabetic runs: where consecutive letters differ by
% 0 or 1 in the alphabet (allowing repeats and forward steps).
diffs = diff(double(letters));
runStarts = find(diffs >= 0 & diffs <= 1);
% Find maximal runs of length ≥ 5
isMono = (diffs >= 0 & diffs <= 1);
runs = {};
i = 1;
while i <= numel(isMono)
    if isMono(i)
        j = i;
        while j <= numel(isMono) && isMono(j), j = j + 1; end
        if j - i + 1 >= 5  % run length in letters = j-i+1
            runs{end+1} = struct('start', i, 'len', j-i+1, ...
                                 'str', letters(i:j)); %#ok<SAGROW>
        end
        i = j + 1;
    else
        i = i + 1;
    end
end

fprintf('\nMonotonic (non-decreasing, step≤1) runs of length ≥ 5:\n');
for r = 1:numel(runs)
    fprintf('  pos %4d  len %2d  "%s"\n', runs{r}.start, runs{r}.len, runs{r}.str);
end

% Null: how often does a random English-letter string of same length
% contain such runs? Use English frequencies derived from KJV.
ref = upper(fileread('keys/body_pg_kjv_bible.txt'));
ref = regexprep(ref, '[^A-Z]', '');
ucnt = histcounts(ref - 'A' + 1, 1:27);
pEng = ucnt / sum(ucnt);
cdf = cumsum(pEng);

rng(20260521);
NTRIAL = 1000;
nullCounts = zeros(NTRIAL,1);
nullMaxLen = zeros(NTRIAL,1);
L = numel(letters);
for t = 1:NTRIAL
    u = rand(1, L);
    rl = arrayfun(@(x) find(cdf >= x, 1, 'first'), u) + 'A' - 1;
    d = diff(double(rl));
    m = (d >= 0 & d <= 1);
    % count length-≥5 runs and max run length
    c = 0; mx = 0; i = 1;
    while i <= numel(m)
        if m(i)
            j = i; while j <= numel(m) && m(j), j = j + 1; end
            len = j - i + 1;
            if len >= 5, c = c + 1; end
            if len > mx, mx = len; end
            i = j + 1;
        else
            i = i + 1;
        end
    end
    nullCounts(t) = c;
    nullMaxLen(t) = mx;
end

obsCount = numel(runs);
obsMaxLen = 0;
for r = 1:numel(runs), if runs{r}.len > obsMaxLen, obsMaxLen = runs{r}.len; end; end

fprintf('\n=== Anomaly test vs English-frequency null (n=1000) ===\n');
fprintf('Observed count of runs len≥5: %d   null mean=%.2f  null 99%%-ile=%.0f  p=%.3f\n', ...
        obsCount, mean(nullCounts), quantile(nullCounts, 0.99), ...
        mean(nullCounts >= obsCount));
fprintf('Observed max run length:      %d   null mean=%.2f  null 99%%-ile=%.0f  p=%.3f\n', ...
        obsMaxLen, mean(nullMaxLen), quantile(nullMaxLen, 0.99), ...
        mean(nullMaxLen >= obsMaxLen));
