% PHASE5B_NEWKEYS_SCAN  Test 3 untested Phase-5-Text-Hunter candidates
% (Watts hymns, Wirt Patrick Henry, Beale-Papers narrative) against all
% three ciphers using the same Phase-3 harness: bigram log-prob + word
% hits + χ², z-scored against a per-pair null of 200 random integer
% sequences indexed into the same key.
%
% Decision rule (revised Phase 5): z ≥ +5 AND absolute bigram ≥ −3.0.

% repo-relative; assume BEALE_REPO is pwd
if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
KEYS = fullfile(ROOT, 'keys');

% Reference bigram from KJV
ref = upper(fileread(fullfile(KEYS, 'body_pg_kjv_bible.txt')));
ref = regexprep(ref, '[^A-Z]', '');
cnt = zeros(26,26);
idx = ref - 'A' + 1;
for k = 1:numel(idx)-1
    cnt(idx(k), idx(k+1)) = cnt(idx(k), idx(k+1)) + 1;
end
cnt = cnt + 1;
logP = log(cnt ./ sum(cnt, 2));
pEng = histcounts(idx, 1:27); pEng = pEng / sum(pEng);

% Tokenize helper inline
function fl = tok(p)
    raw = fileread(p);
    raw = regexprep(raw, '\s+', ' ');
    raw = regexprep(raw, '-', ' ');
    raw = regexprep(raw, '\s+', ' ');
    tokens = regexp(strtrim(raw), '\s+', 'split');
    fl = repmat(' ', 1, numel(tokens));
    for k = 1:numel(tokens)
        m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
        if ~isempty(m), fl(k) = upper(m); end
    end
end

keyFiles = {
    'body_pg_watts_hymns.txt'
    'body_pg_wirt_henry.txt'
    'body_pg_beale_pamphlet.txt'
};
keyData = cell(size(keyFiles));
for i = 1:numel(keyFiles)
    keyData{i} = tok(fullfile(KEYS, keyFiles{i}));
    fprintf('  %-35s  %6d tokens (hyphen-split)\n', keyFiles{i}, numel(keyData{i}));
end

cipherNums = cell(1,3);
for c = 1:3
    cipherNums{c} = jsondecode(fileread(fullfile(ROOT, 'data', sprintf('cipher%d.json', c))));
    cipherNums{c} = cipherNums{c}(:).';
end

rng(20260521);
NPERM = 200;
fprintf('\n%-9s %-35s %6s  %7s  %6s  %6s  %6s\n', ...
        'cipher','key','tokens','bg','bg_z','wh_z','chi_z');
results = {};
for c = 1:3
    nums = cipherNums{c};
    for i = 1:numel(keyFiles)
        fl = keyData{i};
        if max(nums) > numel(fl)
            fprintf('  c%d × %-35s  SKIP (key too short)\n', c, keyFiles{i});
            continue;
        end
        % decode
        pt = repmat('?', 1, numel(nums));
        v = nums>=1 & nums<=numel(fl);
        pt(v) = fl(nums(v));
        let = pt(pt>='A'&pt<='Z');
        if numel(let) < 10, continue; end
        ix = double(let) - 'A' + 1;
        bg = mean(logP(sub2ind(size(logP), ix(1:end-1), ix(2:end))));

        words = {'THE','AND','OF','TO','IN','IS','IT','FOR','WITH','ARE'};
        hits = 0;
        for w = 1:numel(words), hits = hits + numel(strfind(let, words{w})); end
        wh = 1000 * hits / numel(let);

        ucnt = histcounts(ix, 1:27); obs = ucnt / sum(ucnt);
        ch = sum( ((obs - pEng).^2) ./ max(pEng, 1e-6) ) * numel(let);

        % null
        nbg = zeros(NPERM,1); nwh = nbg; nch = nbg;
        L = numel(nums); maxN = max(nums);
        for p = 1:NPERM
            r = randi(maxN, 1, L);
            rpt = repmat('?',1,L); rv = r>=1 & r<=numel(fl); rpt(rv) = fl(r(rv));
            rl = rpt(rpt>='A'&rpt<='Z');
            if numel(rl) < 2, continue; end
            rix = double(rl) - 'A' + 1;
            nbg(p) = mean(logP(sub2ind(size(logP), rix(1:end-1), rix(2:end))));
            h = 0;
            for w=1:numel(words), h = h + numel(strfind(rl, words{w})); end
            nwh(p) = 1000 * h / numel(rl);
            rucnt = histcounts(rix, 1:27); robs = rucnt / sum(rucnt);
            nch(p) = sum( ((robs - pEng).^2) ./ max(pEng, 1e-6) ) * numel(rl);
        end
        bgz = (bg - mean(nbg)) / std(nbg);
        whz = (wh - mean(nwh)) / std(nwh);
        chz = (mean(nch) - ch) / std(nch);

        verdict = '';
        if bgz >= 5 && bg >= -3.0, verdict = '  ** HIT **'; end
        fprintf('  c%d × %-35s  %6d  %7.3f  %+6.2f  %+6.2f  %+6.2f%s\n', ...
                c, keyFiles{i}, numel(fl), bg, bgz, whz, chz, verdict);
        results(end+1,:) = {c, keyFiles{i}, numel(fl), bg, bgz, wh, whz, ch, chz}; %#ok<SAGROW>
    end
end

% Persist CSV
fid = fopen(fullfile(ROOT, 'results', 'phase5b_newkeys.csv'), 'w');
fprintf(fid, 'cipher,key,tokens,bigram,bigram_z,word_hit,word_hit_z,chi2,chi2_z\n');
for r = 1:size(results,1)
    fprintf(fid, '%d,%s,%d,%.4f,%.3f,%.2f,%.3f,%.2f,%.3f\n', results{r,:});
end
fclose(fid);
fprintf('\nWrote phase5b_newkeys.csv\n');

% Reference baselines for context
fprintf('\nReminder baselines:\n');
fprintf('  c2 × Declaration (positive control):  bg=-2.82, bg_z=+12.5\n');
fprintf('  c1 × Articles of Confederation:       bg=-3.66, bg_z=+0.95 (best prior c1)\n');
fprintf('  Real KJV English (1000 letters):      bg=-2.60\n');
fprintf('  English-freq random:                   bg=-3.48\n');
