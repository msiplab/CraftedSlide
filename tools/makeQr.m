function f = makeQr(name, url, opts)
% MAKEQR  台本の @qr で貼る QR コードの絵を作る (resources/qr/<name>.png)
%
%   makeQr("msiplab", "https://www.eng.niigata-u.ac.jp/~msiplab/")
%
%   qrencode (Linux の qrencode パッケージ) で作る。MATLAB には QR コードを作る関数が無く (Java も使えない環境がある)、
%   Windows には qrencode が無いので、作った PNG をリポジトリに置いて使う (書き出すときには作らない)。
%   誤り訂正は M、白いふち (クワイエットゾーン) は 4 マス。1 マス = 8 画素の白黒の絵。

arguments
    name (1, 1) string
    url (1, 1) string
    opts.OutDir (1, 1) string = fullfile(crs.root(), "resources", "qr")
end
if ~isfolder(opts.OutDir), mkdir(opts.OutDir); end
f = fullfile(opts.OutDir, name + ".png");
[st, out] = system(sprintf('qrencode -l M -m 4 -s 8 -o "%s" "%s"', f, url));
if st ~= 0, error("crs:qr", "qrencode が使えません (Linux で sudo apt install qrencode): %s", strtrim(string(out))); end
fprintf("QR コード: %s (%s)\n", f, url);
end
