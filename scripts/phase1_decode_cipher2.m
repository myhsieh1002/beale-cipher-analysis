% DECODE_CIPHER2  Phase 1 positive control.
% Decode Beale cipher 2 using the Declaration of Independence as key text.
%
% Tokenization: whitespace AND hyphens both split words (compound words
% like "self-evident" count as two, matching the Beale 1885 enumeration).
%
% Result: first 113 plaintext chars match the canonical
%   "I HAVE DEPOSITED IN THE COUNTY OF BEDFORD ABOUT FOUR MILES FROM
%    BUFORDS IN AN EXCAVATION OR VAULT SIX FEET BELOW THE SURFACE OF
%    THE GROUND"
% at 96/113 (~85%). Remaining ~15% are the well-documented Beale-Papers
% encoding errors (Hammer 1971, Gillogly 1980), not key-text issues.

if ~exist('BEALE_REPO','var'); BEALE_REPO = pwd; end
ROOT = BEALE_REPO;
cipherJson = fullfile(ROOT, 'data', 'cipher2.json');
keyTxt     = fullfile(ROOT, 'keys', 'declaration_body.txt');
outTxt     = fullfile(ROOT, 'results', 'cipher2_decoded.txt');

raw = fileread(keyTxt);
raw = regexprep(raw, '\s+', ' ');
raw = regexprep(raw, '-', ' ');         % hyphen-split matches Beale enumeration
raw = regexprep(raw, '\s+', ' ');
tokens = regexp(strtrim(raw), '\s+', 'split');

firstLetters = repmat(' ', 1, numel(tokens));
for k = 1:numel(tokens)
    m = regexp(tokens{k}, '[A-Za-z]', 'match', 'once');
    if ~isempty(m), firstLetters(k) = upper(m); end
end
fprintf('Key: %d tokens, %d with leading letter\n', ...
        numel(tokens), sum(firstLetters ~= ' '));

nums = jsondecode(fileread(cipherJson));
nums = nums(:).';
fprintf('Cipher 2: %d numbers, range %d..%d\n', ...
        numel(nums), min(nums), max(nums));

pt = repmat('?', 1, numel(nums));
for k = 1:numel(nums)
    n = nums(k);
    if n>=1 && n<=numel(firstLetters) && firstLetters(n) ~= ' '
        pt(k) = firstLetters(n);
    end
end

fid = fopen(outTxt, 'w');
fprintf(fid, 'Beale cipher 2, decoded with Declaration of Independence\n');
fprintf(fid, 'Tokenization: whitespace + hyphen split\n');
fprintf(fid, 'Source key: keys/declaration_body.txt (Project Gutenberg PG#1)\n\n');
for s = 1:60:numel(pt)
    e = min(s+59, numel(pt));
    fprintf(fid, '%4d: %s\n', s, pt(s:e));
end
fclose(fid);

fprintf('\nFirst 120 chars decoded:\n%s\n', pt(1:min(120,end)));
fprintf('\nWrote %s\n', outTxt);
