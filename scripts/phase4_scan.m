% PHASE4_SCAN  Composite-cipher hypotheses for ciphers 1 and 3.
%
% Stage A: per (cipher, key), book-decode with hyphen-split tokenization.
% Stage B: apply Caesar shifts 0..25 to the decoded letter string, score.
% Stage C: apply Vigenère with each short candidate keyword, score.
% Score = mean bigram log-prob per char vs KJV-trained bigram model.
% z-score against a per-(cipher,key) null built from 200 random-index
% sequences indexed into the same key, then ALSO Caesar/Vigenère shifted.
%
% Decision rule: require bigram z ≥ +5 to call a hit (matches the
% cipher 2 / Declaration positive-control magnitude).

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');

% ---- Bigram reference from KJV ----
fprintf('[1/5] Building bigram reference...\n');
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
cnt = zeros(26,26);
idx = ref - 'A' + 1;
for k = 1:numel(idx)-1
    cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1;
end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));

% ---- Tokenize keys ----
keyFiles = {
    'declaration_body.txt'
    'body_pg_constitution.txt'
    'body_pg_articles_confed.txt'
    'body_pg_common_sense.txt'
    'body_pg_federalist.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
};
fprintf('[2/5] Tokenizing %d keys...\n', numel(keyFiles));
keyData = cell(size(keyFiles));
for i = 1:numel(keyFiles)
    keyData{i} = tokenizeKey(fullfile(KEYS, keyFiles{i}));
end

% ---- Ciphers ----
cipherNums = cell(1,3);
for c = 1:3
    cipherNums{c} = jsondecode(fileread(fullfile(ROOT, 'data', sprintf('cipher%d.json', c))));
    cipherNums{c} = cipherNums{c}(:).';
end

% ---- Caesar scan ----
fprintf('[3/5] Caesar scan (ciphers 1, 3)...\n');
rng(20260521);
NPERM = 200;
targets = [1 3];

caesarRows = {};
for c = targets
    nums = cipherNums{c};
    for i = 1:numel(keyFiles)
        fl = keyData{i};
        if max(nums) > numel(fl), continue; end
        pt = decodeWith(nums, fl);
        letters0 = pt(pt >= 'A' & pt <= 'Z');
        if numel(letters0) < 10, continue; end

        % null distribution of bigram scores (over 200 random-index decodes)
        nullScores = zeros(NPERM, 26);
        L = numel(nums); maxN = max(nums);
        for p = 1:NPERM
            rNums = randi(maxN, 1, L);
            rPt = decodeWith(rNums, fl);
            rLet = rPt(rPt >= 'A' & rPt <= 'Z');
            for sh = 0:25
                shifted = char(mod(rLet - 'A' - sh, 26) + 'A');
                nullScores(p, sh+1) = bigramScore(shifted, logP);
            end
        end
        mu = mean(nullScores, 1);
        sd = std(nullScores, 0, 1);

        for sh = 0:25
            shifted = char(mod(letters0 - 'A' - sh, 26) + 'A');
            sc = bigramScore(shifted, logP);
            z  = (sc - mu(sh+1)) / sd(sh+1);
            caesarRows(end+1,:) = {c, keyFiles{i}, sh, sc, z}; %#ok<SAGROW>
        end
    end
end

% Print Caesar top-5 per cipher
fprintf('\n--- Caesar top-5 by bigram z (per cipher) ---\n');
for c = targets
    rows = caesarRows(cell2mat(caesarRows(:,1)) == c, :);
    [~, ord] = sort(cell2mat(rows(:,5)), 'descend');
    fprintf('  cipher %d:\n', c);
    for k = 1:min(5, numel(ord))
        r = rows(ord(k), :);
        fprintf('    %-35s  shift=%2d  bg=%.3f  z=%+6.2f\n', r{2}, r{3}, r{4}, r{5});
    end
end

% ---- Vigenère scan ----
fprintf('\n[4/5] Vigenère scan with short keywords...\n');
keywords = {'KEY','BEALE','JEFFERSON','GOLD','SILVER','VAULT','BEDFORD', ...
            'LIBERTY','VIRGINIA','LYNCHBURG','WARD','MORRISS','THOMAS', ...
            'TJ','TJB','SHAKESPEARE','BIBLE','POPE','BURNS','BYRON'};

vigRows = {};
for c = targets
    nums = cipherNums{c};
    for i = 1:numel(keyFiles)
        fl = keyData{i};
        if max(nums) > numel(fl), continue; end
        pt = decodeWith(nums, fl);
        letters0 = pt(pt >= 'A' & pt <= 'Z');
        if numel(letters0) < 10, continue; end

        % null for Vigenère: 200 random-index decodes, score with each kw
        nullScores = zeros(NPERM, numel(keywords));
        L = numel(nums); maxN = max(nums);
        for p = 1:NPERM
            rNums = randi(maxN, 1, L);
            rPt = decodeWith(rNums, fl);
            rLet = rPt(rPt >= 'A' & rPt <= 'Z');
            for kk = 1:numel(keywords)
                nullScores(p, kk) = bigramScore(vigDecode(rLet, keywords{kk}), logP);
            end
        end
        mu = mean(nullScores, 1);
        sd = std(nullScores, 0, 1);

        for kk = 1:numel(keywords)
            dec = vigDecode(letters0, keywords{kk});
            sc = bigramScore(dec, logP);
            z  = (sc - mu(kk)) / sd(kk);
            vigRows(end+1,:) = {c, keyFiles{i}, keywords{kk}, sc, z}; %#ok<SAGROW>
        end
    end
end

fprintf('\n--- Vigenère top-5 by bigram z (per cipher) ---\n');
for c = targets
    rows = vigRows(cell2mat(vigRows(:,1)) == c, :);
    [~, ord] = sort(cell2mat(rows(:,5)), 'descend');
    fprintf('  cipher %d:\n', c);
    for k = 1:min(5, numel(ord))
        r = rows(ord(k), :);
        fprintf('    %-35s  kw=%-12s  bg=%.3f  z=%+6.2f\n', r{2}, r{3}, r{4}, r{5});
    end
end

% ---- Persist ----
fprintf('\n[5/5] Writing CSVs...\n');
fid = fopen(fullfile(ROOT, 'results', 'phase4_caesar.csv'), 'w');
fprintf(fid, 'cipher,key,shift,bigram,z\n');
for r = 1:size(caesarRows,1)
    fprintf(fid, '%d,%s,%d,%.4f,%.3f\n', caesarRows{r,:});
end
fclose(fid);

fid = fopen(fullfile(ROOT, 'results', 'phase4_vigenere.csv'), 'w');
fprintf(fid, 'cipher,key,keyword,bigram,z\n');
for r = 1:size(vigRows,1)
    fprintf(fid, '%d,%s,%s,%.4f,%.3f\n', vigRows{r,:});
end
fclose(fid);
fprintf('Done. Decision threshold: z >= +5 to declare a hit (matches c2/Decl baseline).\n');


% ===== helpers =====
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
    pt(pt == ' ') = '?';
end

function sc = bigramScore(letters, logP)
    if numel(letters) < 2, sc = NaN; return; end
    idx = double(letters) - 'A' + 1;
    sc = mean(logP(sub2ind(size(logP), idx(1:end-1), idx(2:end))));
end

function out = vigDecode(letters, keyword)
    K = double(keyword) - 'A';
    nK = numel(K);
    n  = numel(letters);
    shifts = K(mod(0:n-1, nK) + 1);
    out = char(mod(double(letters) - 'A' - shifts, 26) + 'A');
end
