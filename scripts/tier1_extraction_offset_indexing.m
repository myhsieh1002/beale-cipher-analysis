% TIER1_EXTRACTION_OFFSET_INDEXING  Three independent residual tests on
% the (cipher × key) hypothesis space for ciphers 1 and 3 (and cipher 2
% as positive control where applicable).
%
% Test A — alternative letter-extraction rules
%   Beale's published rule is "first letter of word n". Maybe c1/c3 use
%   "last letter of word n" or "2nd letter of word n" instead. Test all
%   three rules on c1/c2/c3 × top 5 keys.
%
% Test B — letter-indexing
%   Reinterpret cipher numbers as positions in the continuous A–Z stream
%   of the key (strip non-letters first, count letters). c2 max = 1005,
%   c3 max = 975, c1 max = 2906 all fit the Declaration's 6,910 letters.
%
% Test C — Declaration starting-offset sweep
%   Offsets {1, 2, 3, 5, 10, 50, 100, 500} on c2 (sanity) and c3 (target).
%   Tests whether Ward miscounted Beale's enumeration by a small offset.
%
% Decision rule throughout: bigram ≥ −3.0 AND z ≥ +5 vs per-(key, rule)
% null of 200 random integer sequences indexed into the same key under
% the same rule.

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');
RESULTS = fullfile(ROOT, 'results');

% ---- Build KJV-trained bigram model ----
fprintf('[setup] Building bigram reference from KJV...\n');
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
cnt = zeros(26, 26);
idx = ref - 'A' + 1;
for k = 1:numel(idx)-1, cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1; end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));
fprintf('  KJV letters: %d\n', numel(ref));

% ---- Load ciphers ----
ciphers = cell(1,3);
for c = 1:3
    ciphers{c} = jsondecode(fileread(fullfile(ROOT, 'data', sprintf('cipher%d.json', c))));
    ciphers{c} = ciphers{c}(:).';
end
fprintf('  cipher lengths: c1=%d c2=%d c3=%d  maxs: %d %d %d\n', ...
        numel(ciphers{1}), numel(ciphers{2}), numel(ciphers{3}), ...
        max(ciphers{1}), max(ciphers{2}), max(ciphers{3}));

keyFiles = {
    'declaration_body.txt'
    'body_pg_kjv_bible.txt'
    'body_pg_shakespeare.txt'
    'body_pg_federalist.txt'
    'body_pg_wirt_henry.txt'
};
keyShort = {'Decl','KJV','Shake','Fed','Wirt'};

rng(20260521);
NPERM = 200;

% ===== TEST A: ALTERNATIVE LETTER-EXTRACTION RULES =====
fprintf('\n========== TEST A: alternative letter-extraction rules ==========\n');
fprintf('%-7s %-7s %-8s   %7s  %6s   %s\n','cipher','key','rule','bigram','z','verdict');
resultsA = {};
rules = {'first','last','second','posmod'};
for c = 1:3
    nums = ciphers{c};
    for ki = 1:numel(keyFiles)
        % Pre-tokenize key (whitespace + hyphen split)
        raw = fileread(fullfile(KEYS, keyFiles{ki}));
        raw = regexprep(raw, '\s+', ' '); raw = regexprep(raw, '-', ' ');
        raw = regexprep(raw, '\s+', ' ');
        tokens = regexp(strtrim(raw), '\s+', 'split');
        if max(nums) > numel(tokens), continue; end

        % Pre-compute each rule's per-token output letter
        firstL  = repmat(' ', 1, numel(tokens));
        lastL   = repmat(' ', 1, numel(tokens));
        secondL = repmat(' ', 1, numel(tokens));
        posmodL = repmat(' ', 1, numel(tokens));
        for t = 1:numel(tokens)
            letts = regexp(tokens{t}, '[A-Za-z]', 'match');
            if isempty(letts), continue; end
            letts = upper([letts{:}]);
            firstL(t)  = letts(1);
            lastL(t)   = letts(end);
            if numel(letts) >= 2, secondL(t) = letts(2); end
        end

        for ri = 1:numel(rules)
            rule = rules{ri};
            switch rule
                case 'first',  L = firstL;
                case 'last',   L = lastL;
                case 'second', L = secondL;
                case 'posmod'
                    % cipher number mod word length picks letter; needs per-call
                    L = '';
            end
            % decode
            if strcmp(rule, 'posmod')
                pt = repmat('?', 1, numel(nums));
                for j = 1:numel(nums)
                    n = nums(j);
                    if n < 1 || n > numel(tokens), continue; end
                    letts = regexp(tokens{n}, '[A-Za-z]', 'match');
                    if isempty(letts), continue; end
                    letts = upper([letts{:}]);
                    pt(j) = letts(mod(n-1, numel(letts)) + 1);
                end
            else
                pt = repmat('?', 1, numel(nums));
                v = nums >= 1 & nums <= numel(L);
                pt(v) = L(nums(v));
                pt(pt == ' ') = '?';
            end
            letters = pt(pt >= 'A' & pt <= 'Z');
            if numel(letters) < 5, continue; end
            ii = double(letters) - 'A' + 1;
            bg = mean(logP(sub2ind(size(logP), ii(1:end-1), ii(2:end))));

            % null (re-use per-rule extraction)
            nullVals = zeros(NPERM, 1);
            maxN = max(nums); Ncipher = numel(nums);
            for p = 1:NPERM
                rNums = randi(maxN, 1, Ncipher);
                if strcmp(rule, 'posmod')
                    rpt = repmat('?', 1, Ncipher);
                    for j = 1:Ncipher
                        n = rNums(j);
                        if n < 1 || n > numel(tokens), continue; end
                        letts = regexp(tokens{n}, '[A-Za-z]', 'match');
                        if isempty(letts), continue; end
                        letts = upper([letts{:}]);
                        rpt(j) = letts(mod(n-1, numel(letts)) + 1);
                    end
                else
                    rpt = repmat('?', 1, Ncipher);
                    rv = rNums >= 1 & rNums <= numel(L);
                    rpt(rv) = L(rNums(rv));
                    rpt(rpt == ' ') = '?';
                end
                rl = rpt(rpt >= 'A' & rpt <= 'Z');
                if numel(rl) < 5, nullVals(p) = NaN; continue; end
                ri2 = double(rl) - 'A' + 1;
                nullVals(p) = mean(logP(sub2ind(size(logP), ri2(1:end-1), ri2(2:end))));
            end
            mu = mean(nullVals, 'omitnan'); sd = std(nullVals, 'omitnan');
            z = (bg - mu) / sd;

            verdict = ' ';
            if bg >= -3.0 && z >= 5, verdict = ' ** HIT **'; end
            fprintf('  c%d   %-6s  %-7s   %7.3f  %+6.2f  %s\n', ...
                    c, keyShort{ki}, rule, bg, z, verdict);
            resultsA(end+1,:) = {c, keyShort{ki}, rule, bg, z}; %#ok<SAGROW>
        end
    end
end

% Persist Test A
fid = fopen(fullfile(RESULTS, 'tier1_A_extraction.csv'), 'w');
fprintf(fid, 'cipher,key,rule,bigram,z\n');
for r = 1:size(resultsA, 1)
    fprintf(fid, '%d,%s,%s,%.4f,%.3f\n', resultsA{r,:});
end
fclose(fid);

% ===== TEST B: LETTER-INDEXING =====
fprintf('\n========== TEST B: letter-indexing (cipher num = nth letter) ==========\n');
fprintf('%-7s %-7s   %7s  %6s   %7s   %s\n','cipher','key','bigram','z','letters','verdict');
resultsB = {};
keyB = {'declaration_body.txt','body_pg_kjv_bible.txt','body_pg_federalist.txt','body_pg_shakespeare.txt'};
keyBshort = {'Decl','KJV','Fed','Shake'};
for c = 1:3
    nums = ciphers{c};
    for ki = 1:numel(keyB)
        % Build continuous letter stream
        raw = upper(fileread(fullfile(KEYS, keyB{ki})));
        stream = regexprep(raw, '[^A-Z]', '');
        if max(nums) > numel(stream), continue; end

        % decode: pt[i] = stream(nums(i))
        pt = stream(nums);
        ii = double(pt) - 'A' + 1;
        bg = mean(logP(sub2ind(size(logP), ii(1:end-1), ii(2:end))));

        % null
        nullVals = zeros(NPERM, 1);
        for p = 1:NPERM
            rNums = randi(max(nums), 1, numel(nums));
            rpt = stream(rNums);
            ri2 = double(rpt) - 'A' + 1;
            nullVals(p) = mean(logP(sub2ind(size(logP), ri2(1:end-1), ri2(2:end))));
        end
        z = (bg - mean(nullVals)) / std(nullVals);
        verdict = ' ';
        if bg >= -3.0 && z >= 5, verdict = ' ** HIT **'; end
        fprintf('  c%d   %-6s    %7.3f  %+6.2f   %7d   %s\n', ...
                c, keyBshort{ki}, bg, z, numel(stream), verdict);
        resultsB(end+1,:) = {c, keyBshort{ki}, numel(stream), bg, z}; %#ok<SAGROW>
    end
end
fid = fopen(fullfile(RESULTS, 'tier1_B_letter_indexing.csv'), 'w');
fprintf(fid, 'cipher,key,stream_letters,bigram,z\n');
for r = 1:size(resultsB, 1)
    fprintf(fid, '%d,%s,%d,%.4f,%.3f\n', resultsB{r,:});
end
fclose(fid);

% ===== TEST C: DECLARATION OFFSET SWEEP =====
fprintf('\n========== TEST C: Declaration starting-offset sweep ==========\n');
% Pre-tokenize Declaration with hyphen-split
raw = fileread(fullfile(KEYS, 'declaration_body.txt'));
raw = regexprep(raw, '\s+', ' '); raw = regexprep(raw, '-', ' ');
raw = regexprep(raw, '\s+', ' ');
tokens = regexp(strtrim(raw), '\s+', 'split');
fl = repmat(' ', 1, numel(tokens));
for k = 1:numel(tokens)
    m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
    if ~isempty(m), fl(k) = upper(m); end
end

offsets = [0 1 2 3 5 10 50 100 500];
fprintf('%-7s %-6s   %7s  %6s   %s\n','cipher','offset','bigram','z','verdict');
resultsC = {};
for c = [2 3]    % c2 sanity, c3 target
    nums = ciphers{c};
    for oi = 1:numel(offsets)
        off = offsets(oi);
        shifted = nums + off;
        if max(shifted) > numel(fl), continue; end
        pt = repmat('?', 1, numel(nums));
        v = shifted >= 1 & shifted <= numel(fl);
        pt(v) = fl(shifted(v));
        pt(pt == ' ') = '?';
        letters = pt(pt >= 'A' & pt <= 'Z');
        if numel(letters) < 5, continue; end
        ii = double(letters) - 'A' + 1;
        bg = mean(logP(sub2ind(size(logP), ii(1:end-1), ii(2:end))));

        % null
        nullVals = zeros(NPERM, 1);
        maxN = max(nums); Ncipher = numel(nums);
        for p = 1:NPERM
            rNums = randi(maxN, 1, Ncipher) + off;
            rv = rNums >= 1 & rNums <= numel(fl);
            rpt = repmat('?', 1, Ncipher);
            rpt(rv) = fl(rNums(rv)); rpt(rpt == ' ') = '?';
            rl = rpt(rpt >= 'A' & rpt <= 'Z');
            if numel(rl) < 5, nullVals(p) = NaN; continue; end
            ri2 = double(rl) - 'A' + 1;
            nullVals(p) = mean(logP(sub2ind(size(logP), ri2(1:end-1), ri2(2:end))));
        end
        z = (bg - mean(nullVals,'omitnan')) / std(nullVals,'omitnan');
        verdict = ' ';
        if bg >= -3.0 && z >= 5, verdict = ' ** HIT **'; end
        fprintf('  c%d   %5d   %7.3f  %+6.2f   %s\n', c, off, bg, z, verdict);
        resultsC(end+1,:) = {c, off, bg, z}; %#ok<SAGROW>
    end
end
fid = fopen(fullfile(RESULTS, 'tier1_C_offset.csv'), 'w');
fprintf(fid, 'cipher,offset,bigram,z\n');
for r = 1:size(resultsC, 1)
    fprintf(fid, '%d,%d,%.4f,%.3f\n', resultsC{r,:});
end
fclose(fid);

fprintf('\nDone. Wrote tier1_{A,B,C}_*.csv to results/.\n');
fprintf('Reminder anchor: c2 × Declaration × first-letter rule = bigram -2.82, z +12.5.\n');
fprintf('Any English would clear bigram ≥ -3.0 AND z ≥ +5. Watch above.\n');
