function outDir = buildApp(outDir, opts)
% BUILDAPP  CraftedSlide のアプリを MATLAB Compiler で単独アプリにする (MATLAB を持たない人向け。AnimatedSlide の buildApp と同じ作り)
%
%   addpath tools; buildApp                  % dist/app-<win64|glnxa64>/ に作る (インストーラーも)
%   buildApp(outDir, Installer=false)        % 実行ファイルだけ (試すとき。数分速い)
%
%   できるもの (outDir の中):
%     installer/  … CraftedSlideInstaller (MATLAB Runtime をネットから入れてアプリを入れる。利用者にはこれを渡す)
%     app/        … CraftedSlide.exe (Linux は CraftedSlide と run_CraftedSlide.sh)。Runtime を入れてある PC ならこれだけで動く
%     samples/    … 見本の台本と PDF (demo)、はじめに.txt、LICENSE、マニュアルの PDF (docs/manual で組版してあるときだけ)
%   MATLAB Compiler はその OS のものしか作れないので、Windows 版は Windows で、Linux 版は Linux で作る。
%   中身は一時フォルダに CraftedSlide と SlideCore の写しを作ってから固める (テスト・開発の道具・生成物は入れない)。
%   外部のツール (Poppler・ffmpeg・音声合成の Python) は MATLAB 版と同じく、その PC に入れたものを呼ぶ。
%   地図のワールドは Mapping Toolbox の関数を使うので、組み立てる PC に Mapping Toolbox が要る (Runtime に入る)。

arguments
    outDir string = ""
    opts.Installer logical = true
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
if strlength(outDir) == 0, outDir = fullfile(root, "dist", "app-" + computer("arch")); end
if isempty(ver("compiler")) || ~license("test", "Compiler"), error("MATLAB Compiler (製品とライセンス) がありません。アドオン エクスプローラーで入れてください。"); end
run(fullfile(root, "crsSetup.m"));
core = string(fileparts(fileparts(which("slc.version"))));
appVer = regexprep(extractBefore(crs.version(), " "), '[^\d\.]', '');

% --- 写しを作る (SlideCore も同梱)。依存の解析が写しの方を見るよう、パスの先頭に置く ---
stage = fullfile(tempdir, "crs-app-stage");
if isfolder(stage), rmdir(stage, "s"); end
mkdir(stage);
for f = ["+crs", "resources", "CraftedSlideApp.m", "crsSetup.m", "LICENSE", "README.md"]
    copyfile(fullfile(root, f), fullfile(stage, f));
end
copyfile(fullfile(root, "tools", "crsAppMain.m"), fullfile(stage, "crsAppMain.m"));
mkdir(fullfile(stage, "SlideCore"));
for f = ["+slc", "latex", "tools", "resources", "LICENSE"]
    if isfolder(fullfile(core, f)) || isfile(fullfile(core, f)), copyfile(fullfile(core, f), fullfile(stage, "SlideCore", f)); end
end
pc = fullfile(stage, "SlideCore", "tools", "__pycache__"); if isfolder(pc), rmdir(pc, "s"); end
oldPath = path; restore = onCleanup(@() path(oldPath));
addpath(stage, fullfile(stage, "SlideCore"), "-begin");

% 名前で呼ばれない素材 (ブロックの雛形・ミッピーの絵・HTML の雛形・訳の表・音声合成の Python) はフォルダごと渡す
add = fullfile(stage, ["resources", "LICENSE", fullfile("SlideCore", ["latex", "tools", "resources", "LICENSE"]), ...
    fullfile("SlideCore", "+slc", "winrtTts.ps1")]);
add = add(isfolder(add) | isfile(add));
if isfolder(fullfile(outDir, "app")), rmdir(fullfile(outDir, "app"), "s"); end
o = compiler.build.StandaloneApplicationOptions(fullfile(stage, "crsAppMain.m"), ...
    ExecutableName="CraftedSlide", ExecutableVersion=appVer, ...
    ExecutableIcon=fullfile(stage, "resources", "logomsiplab.png"), ...
    OutputDir=fullfile(outDir, "app"), AdditionalFiles=add, ...
    AutoDetectDataFiles=true, TreatInputsAsNumeric=false, Verbose="off");
fprintf("MATLAB Compiler で組み立てています (数分かかります): %s\n", outDir);
if ispc
    % Windows はコンソールの窓を出さない形にし、MATLAB Runtime が立ち上がるまで起動画面を出す
    o.ExecutableSplashScreen = slc.splashImage(fullfile(stage, "splash.png"), App="CraftedSlide", Version=appVer, ...
        Logo=fullfile(stage, "resources", "logomsiplab.png"));
    results = compiler.build.standaloneWindowsApplication(o);
else
    results = compiler.build.standaloneApplication(o);
end

% --- 横に置くもの (利用者が開く・写す) ---
sd = fullfile(outDir, "samples"); if isfolder(sd), rmdir(sd, "s"); end
mkdir(sd);
for f = ["demo.pdf", "demo.md"]
    s = fullfile(root, "samples", "demo", f); if isfile(s), copyfile(s, fullfile(sd, f)); end
end
copyfile(fullfile(root, "LICENSE"), fullfile(outDir, "LICENSE"));
m = fullfile(root, "docs", "manual", "craftedslide-manual.pdf");
if isfile(m), copyfile(m, fullfile(outDir, "CraftedSlideマニュアル.pdf")); end
writeReadme(fullfile(outDir, "はじめに.txt"), appVer);

if opts.Installer
    p = compiler.package.InstallerOptions(results, ...
        InstallerName="CraftedSlideInstaller", ApplicationName="CraftedSlide", Version=appVer, ...
        AuthorName="Shogo MURAMATSU", AuthorCompany="MSIP Lab, Niigata University", ...
        Summary="PDF のスライドと台本から、クイズで進む Minecraft のワールドと、ブラウザで遊べる HTML を作る", ...
        InstallerIcon=fullfile(stage, "resources", "logomsiplab.png"), ...
        RuntimeDelivery="web", OutputDir=fullfile(outDir, "installer"));
    fprintf("インストーラーを作っています: %s\n", p.OutputDir);
    compiler.package.installer(results, Options=p);
end
fprintf("できました: %s\n", outDir);
end

function writeReadme(file, appVer)
t = [
"CraftedSlide " + appVer + " (単独アプリ / standalone application)"
""
"MATLAB を持っていない人のための形です。MATLAB を持っている人は、リポジトリのまま CraftedSlideApp を実行してください。"
""
"■ 入れ方"
"  installer/ の CraftedSlideInstaller を実行します。MATLAB Runtime (無料) もネットから入ります。"
"  (Runtime がすでにある PC では、app/ の CraftedSlide をそのまま実行できます)"
""
"■ 使い方"
"  CraftedSlideマニュアル.pdf の「アプリ」の章を見てください。samples/ に見本の PDF と台本があります。"
"  ［作る］のタブで PDF と台本を選び、［▶ 書き出す］。.mcworld (Minecraft) と .html (ブラウザ版) ができます。"
"  Poppler (pdftoppm) が要ります。声は、その PC に入れた音声合成 (Windows の声・Open JTalk・Kokoro) と ffmpeg を使います。"
""
"--- English ---"
"For users without MATLAB. Run installer/CraftedSlideInstaller (it downloads the free MATLAB Runtime)."
"Choose the PDF and the script on the [Make] tab and press [▶ Export]. Poppler (pdftoppm) is required."
];
writelines(t, file, Encoding="UTF-8");
end
