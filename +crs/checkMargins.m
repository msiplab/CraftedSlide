function T = checkMargins(pdf, opts)
% CHECKMARGINS  スライドの PDF で、字や図が左右の余白 (端の帯) に入っているページを探す
%
%   T = crs.checkMargins("slides.pdf")                 % table: page・side ("右"・"左")・ratio (帯の中の、地と違う画素の割合)
%   T = crs.checkMargins(pdf, Margin=0.05, Top=0.16, Bottom=0.09)
%
%   ページを小さな絵にして (pdftoppm)、左右の端の幅 Margin (ページの幅に対して) の帯を見る。
%   上の Top (題の帯) と下の Bottom (下の帯) は、端まで塗る作りなので見ない。
%   帯の中でいちばん多い色を地とし、地と違う画素が Threshold を超えたら、余白に字や図が入っているとみなす
%   (濃い地のページでも、地が帯の中で一様なら見つからない)。左右の帯で同じ色が端まで一様に続く行 (作りの帯) は見ない。MSIP Quest・MSIP Lab ツアーのスライドを作るときに使う。

arguments
    pdf (1, 1) string
    opts.Margin (1, 1) double = 0.05
    opts.Top (1, 1) double = 0.16
    opts.Bottom (1, 1) double = 0.09
    opts.Threshold (1, 1) double = 0.004
    opts.Dpi (1, 1) double = 40
    opts.Pdftoppm (1, 1) string = "pdftoppm"
end
d = tempname; mkdir(d); c = onCleanup(@() rmdir(d, "s"));
[st, out] = system(sprintf('"%s" -r %d -png "%s" "%s"', opts.Pdftoppm, opts.Dpi, pdf, fullfile(d, "p")));
if st ~= 0, error("crs:margins", "PDF を絵にできませんでした: %s", out); end
fs = dir(fullfile(d, "p-*.png"));
pg = zeros(0, 1); side = strings(0, 1); ratio = zeros(0, 1);
for f = fs'
    k = str2double(regexp(f.name, '\d+', "match", "once"));
    im = double(imread(fullfile(f.folder, f.name)));
    if size(im, 3) == 1, im = repmat(im, 1, 1, 3); end
    [h, w, ~] = size(im);
    rows = max(1, round(h * opts.Top)):min(h, round(h * (1 - opts.Bottom)));
    m = max(2, round(w * opts.Margin));
    % 端まで塗った帯 (左右の帯で同じ色が一様に続く行) は作りなので見ない
    Lr = im(rows, 1:m, :); Rr = im(rows, w - m + 1:w, :);
    lm = squeeze(mean(Lr, 2)); rm = squeeze(mean(Rr, 2));
    ls = squeeze(max(std(Lr, 0, 2), [], 3)); rs = squeeze(max(std(Rr, 0, 2), [], 3));
    band = ls < 12 & rs < 12 & sqrt(sum((lm - rm) .^ 2, 2)) < 30;
    for s = ["左", "右"]
        if s == "左", cols = 1:m; else, cols = w - m + 1:w; end
        A = im(rows, cols, :); B = reshape(A, [], 3);
        q = round(B / 16);                                  % 色を粗くして、いちばん多い色を地に
        [u, ~, j] = unique(q, "rows"); [~, top] = max(accumarray(j, 1));
        bg = u(top, :) * 16;
        far = reshape(sqrt(sum((B - bg) .^ 2, 2)) > 60, numel(rows), numel(cols));
        far(band & all(far, 2), :) = false;                 % 帯の行 (左右が同じ色で一様。地と違っても作り)
        r = mean(far(:));
        if r > opts.Threshold
            pg(end+1, 1) = k; side(end+1, 1) = s; ratio(end+1, 1) = r; %#ok<AGROW>
        end
    end
end
T = table(pg, side, ratio, VariableNames=["page", "side", "ratio"]);
T = sortrows(T, "page");
end
