% PHASE3_SCAN  Batch-test candidate key texts against Beale ciphers.
%
% Pipeline (per cipher × key pair):
%   1. Tokenize key text with whitespace + hyphen split.
%   2. Decode cipher → letter string (first-letter mapping).
%   3. Score the letter string with:
%        bigram_logprob  : mean log-prob per char under English bigram model
%        word_hit_rate   : substring rate of {THE AND OF TO IN IS IT FOR
%                          WITH ARE} per 1000 chars
%        chi2_unigram    : χ² of letter freq vs English (lower = more English)
%   4. Null distribution: 200 random integer sequences of same length and
%      same value range, indexed into the SAME key, scored identically.
%      Z-score = (observed - mean_null) / std_null.
%
% Reference bigram model is built once from the KJV Bible body.

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');

% ---- Build reference English bigram model from KJV --------------------
fprintf('[1/4] Building bigram reference from KJV...\n');
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
fprintf('  reference letters: %d\n', numel(ref));

cnt = zeros(26,26);
idx = ref - 'A' + 1;
for k = 1:numel(idx)-1
    cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1;
end
% Laplace smoothing then log-prob
cnt = cnt + 1;
rowsum = sum(cnt, 2);
logP = log(cnt ./ rowsum);
% unigram English frequencies (from same corpus, for χ²)
ucnt = histcounts(idx, 1:27);
pEng = ucnt / sum(ucnt);

% ---- Tokenize helper as anonymous-style function via subfunction ----
% (defined at end of script)

% ---- Candidate keys ----
keyFiles = {
    'declaration_body.txt'
    'body_pg_constitution.txt'
    'body_pg_articles_confed.txt'
    'body_pg_common_sense.txt'
    'body_pg_federalist.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
};

fprintf('[2/4] Loading & tokenizing %d candidate keys...\n', numel(keyFiles));
keyData = cell(size(keyFiles));
for i = 1:numel(keyFiles)
    keyData{i} = tokenizeKey(fullfile(KEYS, keyFiles{i}));
    fprintf('  %-35s  %6d tokens, max-first-letter idx ok\n', ...
            keyFiles{i}, numel(keyData{i}));
end

% ---- Ciphers ----
ciphers = {1, 2, 3};
cipherNums = cell(1,3);
for c = 1:3
    cipherNums{c} = jsondecode(fileread(fullfile(ROOT, 'data', sprintf('cipher%d.json', c))));
    cipherNums{c} = cipherNums{c}(:).';
end

% ---- Run scan ----
fprintf('[3/4] Running scan (cipher × key)...\n');
rng(20260521);
NPERM = 200;
results = {};
for c = 1:3
    nums = cipherNums{c};
    for i = 1:numel(keyFiles)
        firstLetters = keyData{i};
        if max(nums) > numel(firstLetters)
            results(end+1,:) = {c, keyFiles{i}, numel(firstLetters), ...
                                NaN, NaN, NaN, NaN, NaN, NaN, ...
                                'key too short'}; %#ok<SAGROW>
            fprintf('  c%d × %-35s  SKIP (key has %d tokens, cipher max %d)\n', ...
                    c, keyFiles{i}, numel(firstLetters), max(nums));
            continue;
        end
        pt = decodeWith(nums, firstLetters);
        [bg, wh, ch] = scoreText(pt, logP, pEng);

        % Null: random ints in [1, max(nums)] of same length
        nullBg = zeros(NPERM,1); nullWh = nullBg; nullCh = nullBg;
        maxN = max(nums);
        L = numel(nums);
        for p = 1:NPERM
            rNums = randi(maxN, 1, L);
            rPt = decodeWith(rNums, firstLetters);
            [nullBg(p), nullWh(p), nullCh(p)] = scoreText(rPt, logP, pEng);
        end
        zBg = (bg - mean(nullBg)) / std(nullBg);
        zWh = (wh - mean(nullWh)) / std(nullWh);
        zCh = (mean(nullCh) - ch) / std(nullCh);  % χ² lower=better, flip sign

        results(end+1,:) = {c, keyFiles{i}, numel(firstLetters), ...
                            bg, zBg, wh, zWh, ch, zCh, ''}; %#ok<SAGROW>
        fprintf('  c%d × %-35s  bg=%6.3f (z=%+6.2f)  wh=%5.1f (z=%+5.2f)  χ²=%6.1f (z=%+5.2f)\n', ...
                c, keyFiles{i}, bg, zBg, wh, zWh, ch, zCh);
    end
end

% ---- Persist ----
fprintf('[4/4] Writing phase3_results.csv...\n');
fid = fopen(fullfile(ROOT, 'results', 'phase3_results.csv'), 'w');
fprintf(fid, 'cipher,key,key_tokens,bigram_logprob,bigram_z,word_hit,word_hit_z,chi2,chi2_z,note\n');
for r = 1:size(results,1)
    fprintf(fid, '%d,%s,%d,%.4f,%.3f,%.2f,%.3f,%.2f,%.3f,%s\n', results{r,:});
end
fclose(fid);
fprintf('Done.\n');


% ===== local functions =====
function firstLetters = tokenizeKey(path)
    raw = fileread(path);
    raw = regexprep(raw, '\s+', ' ');
    raw = regexprep(raw, '-', ' ');
    raw = regexprep(raw, '\s+', ' ');
    tokens = regexp(strtrim(raw), '\s+', 'split');
    fl = repmat(' ', 1, numel(tokens));
    for k = 1:numel(tokens)
        m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
        if ~isempty(m), fl(k) = upper(m); end
    end
    firstLetters = fl;
end

function pt = decodeWith(nums, firstLetters)
    pt = repmat('?', 1, numel(nums));
    valid = nums >= 1 & nums <= numel(firstLetters);
    pt(valid) = firstLetters(nums(valid));
    % Replace any space-token result with '?'
    pt(pt == ' ') = '?';
end

function [bgLogP, wordHit, chi2] = scoreText(pt, logP, pEng)
    letters = pt(pt >= 'A' & pt <= 'Z');
    if numel(letters) < 2
        bgLogP = NaN; wordHit = NaN; chi2 = NaN; return;
    end
    idx = letters - 'A' + 1;
    bgLogP = mean(logP(sub2ind(size(logP), idx(1:end-1), idx(2:end))));

    words = {'THE','AND','OFF','OF','TO','IN','IS','IT','FOR','WITH','ARE'};
    hits = 0;
    for w = 1:numel(words)
        hits = hits + numel(strfind(letters, words{w}));
    end
    wordHit = 1000 * hits / numel(letters);

    cnt = histcounts(idx, 1:27);
    obs = cnt / sum(cnt);
    chi2 = sum( ((obs - pEng).^2) ./ max(pEng, 1e-6) ) * numel(letters);
end
