% PHASE5_CIPHER_TESTER  Long-Vigenere, Autokey, Beaufort vs cipher 3.
%
% Pipeline per (scheme x param x key):
%   1. Book-decode cipher 3 with hyphen-split tokenization -> letters.
%   2. Apply scheme to produce candidate plaintext.
%   3. Score with KJV-trained bigram log-prob.
%   4. z-score vs null of 200 random-index decodes through the same scheme.
%
% Decision rule: hit iff z >= +5 AND bigram >= -3.0.

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');

%% Bigram reference (KJV)
fprintf('[1/6] Building KJV bigram model...\n');
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
cnt = zeros(26,26);
ix = ref - 'A' + 1;
for k = 1:numel(ix)-1
    cnt(ix(k), ix(k+1)) = cnt(ix(k), ix(k+1)) + 1;
end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));

%% Tokenize 7 candidate keys
keyFiles = {
    'declaration_body.txt'
    'body_pg_constitution.txt'
    'body_pg_articles_confed.txt'
    'body_pg_common_sense.txt'
    'body_pg_federalist.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
};
fprintf('[2/6] Tokenizing %d keys...\n', numel(keyFiles));
keyData = cell(size(keyFiles));
for i = 1:numel(keyFiles)
    keyData{i} = tokenizeKey(fullfile(KEYS, keyFiles{i}));
end

%% Load cipher 3
nums = jsondecode(fileread(fullfile(ROOT, 'data', 'cipher3.json')));
nums = nums(:).';

%% Schemes
% Scheme 1: long Vigenere keywords
longVigKWs = {
    'BEALETREASURE'
    'BEDFORDCOUNTYVIRGINIA'
    'THOMASJEFFERSONBEALE'
    'IHAVEDEPOSITEDINTHECOUNTY'
    'WHENINTHECOURSEOFHUMANEVENTS'
    'KINGJAMESBIBLE'
    'GOLDSILVERJEWELS'
    'ROBERTMORRISSLYNCHBURG'
    % five more Beale-related additions:
    'DECLARATIONOFINDEPENDENCE'
    'LIFELIBERTYHAPPINESS'
    'POURVAULTSIXFEETDEEP'
    'STJAMESHOTELLYNCHBURG'
    'TREASUREVAULTBUFORDS'
};

% Scheme 2: Autokey primers
autoPrimers = {'KEY','BEALE','JEFFERSON'};

% Scheme 3: Beaufort keywords = same 8 originals (per spec). Use first 8 of long list.
beaufortKWs = longVigKWs(1:8);

%% RNG and null setup
rng(20260521);
NPERM = 200;
L = numel(nums);
maxN = max(nums);

%% Open CSV
csvPath = fullfile(ROOT, 'results', 'phase5_long_vigenere.csv');
fid = fopen(csvPath, 'w');
fprintf(fid, 'cipher,key,scheme,param,bigram,z\n');

%% Per-key precompute the random null index matrix to reuse across schemes
fprintf('[3/6] Pre-generating null random-index decodes...\n');
rNumsAll = randi(maxN, NPERM, L);

allRows = {};   % {scheme, key, param, bigram, z}

%% Loop over keys
for i = 1:numel(keyFiles)
    fl = keyData{i};
    if maxN > numel(fl)
        fprintf('  skipping %s (max idx %d > key length %d)\n', keyFiles{i}, maxN, numel(fl));
        continue;
    end

    % Real decode
    pt = decodeWith(nums, fl);
    letters0 = pt(pt >= 'A' & pt <= 'Z');
    if numel(letters0) < 10, continue; end

    % Null random-index decodes (200) -> stored as cell of letter strings
    nullLetters = cell(NPERM,1);
    for p = 1:NPERM
        rPt = decodeWith(rNumsAll(p,:), fl);
        nullLetters{p} = rPt(rPt >= 'A' & rPt <= 'Z');
    end

    % ---- Scheme 1: long Vigenere ----
    for kk = 1:numel(longVigKWs)
        kw = longVigKWs{kk};
        dec = vigDecode(letters0, kw);
        sc  = bigramScore(dec, logP);
        nullSc = zeros(NPERM,1);
        for p = 1:NPERM
            nullSc(p) = bigramScore(vigDecode(nullLetters{p}, kw), logP);
        end
        mu = mean(nullSc); sd = std(nullSc);
        z = (sc - mu) / sd;
        allRows(end+1,:) = {'longvig', keyFiles{i}, kw, sc, z}; %#ok<SAGROW>
        fprintf(fid, '3,%s,longvig,%s,%.4f,%.3f\n', keyFiles{i}, kw, sc, z);
    end

    % ---- Scheme 2: Autokey ----
    for pp = 1:numel(autoPrimers)
        primer = autoPrimers{pp};
        dec = autokeyDecode(letters0, primer);
        sc  = bigramScore(dec, logP);
        nullSc = zeros(NPERM,1);
        for p = 1:NPERM
            nullSc(p) = bigramScore(autokeyDecode(nullLetters{p}, primer), logP);
        end
        mu = mean(nullSc); sd = std(nullSc);
        z = (sc - mu) / sd;
        allRows(end+1,:) = {'autokey', keyFiles{i}, primer, sc, z}; %#ok<SAGROW>
        fprintf(fid, '3,%s,autokey,%s,%.4f,%.3f\n', keyFiles{i}, primer, sc, z);
    end

    % ---- Scheme 3: Beaufort ----
    for kk = 1:numel(beaufortKWs)
        kw = beaufortKWs{kk};
        dec = beaufortDecode(letters0, kw);
        sc  = bigramScore(dec, logP);
        nullSc = zeros(NPERM,1);
        for p = 1:NPERM
            nullSc(p) = bigramScore(beaufortDecode(nullLetters{p}, kw), logP);
        end
        mu = mean(nullSc); sd = std(nullSc);
        z = (sc - mu) / sd;
        allRows(end+1,:) = {'beaufort', keyFiles{i}, kw, sc, z}; %#ok<SAGROW>
        fprintf(fid, '3,%s,beaufort,%s,%.4f,%.3f\n', keyFiles{i}, kw, sc, z);
    end

    fprintf('  done key %s\n', keyFiles{i});
end

fclose(fid);

%% Report top-5 per scheme
fprintf('\n[5/6] Top-5 per scheme (bigram, z):\n');
schemes = {'longvig','autokey','beaufort'};
topReport = struct();
anyHit = false;
for s = 1:numel(schemes)
    mask = strcmp(allRows(:,1), schemes{s});
    rows = allRows(mask, :);
    bg = cell2mat(rows(:,4));
    zs = cell2mat(rows(:,5));
    [~, ord] = sort(zs, 'descend');
    fprintf('\n  %s:\n', schemes{s});
    topReport.(schemes{s}) = cell(min(5,numel(ord)), 4);
    for k = 1:min(5, numel(ord))
        r = rows(ord(k), :);
        fprintf('    key=%-35s param=%-30s bg=%+.3f z=%+6.2f\n', r{2}, r{3}, r{4}, r{5});
        topReport.(schemes{s})(k,:) = {r{2}, r{3}, r{4}, r{5}};
        if r{5} >= 5 && r{4} >= -3.0
            anyHit = true;
            fprintf('      *** HIT ***\n');
        end
    end
end

fprintf('\n[6/6] Any hit clearing (z>=5 AND bg>=-3.0)? %d\n', anyHit);

% Save top report to MAT for the markdown writer
save(fullfile(ROOT, 'results', 'phase5_top.mat'), 'topReport', 'anyHit');


%% ===== helpers =====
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

function out = beaufortDecode(letters, keyword)
    % Beaufort: pt[i] = (key[i] - ct[i]) mod 26
    K = double(keyword) - 'A';
    nK = numel(K);
    n  = numel(letters);
    keystream = K(mod(0:n-1, nK) + 1);
    out = char(mod(keystream - (double(letters) - 'A'), 26) + 'A');
end

function out = autokeyDecode(letters, primer)
    % Plaintext-autokey: keystream = primer || pt[1..n-|primer|]
    % pt[i] = (ct[i] - keystream[i]) mod 26
    n = numel(letters);
    np = numel(primer);
    ctN = double(letters) - 'A';
    primN = double(primer) - 'A';
    pt = zeros(1, n);
    for i = 1:n
        if i <= np
            ks = primN(i);
        else
            ks = pt(i - np);
        end
        pt(i) = mod(ctN(i) - ks, 26);
    end
    out = char(pt + 'A');
end
