function f = makeHelpText()
% MAKEHELPTEXT  ヘルプ・アシストの文 resources/help-ja.md を、マニュアル (docs/manual/craftedslide-manual.tex) から作り直す
%
%   tools/makeHelpText
%   マニュアルを直したら、同じコミットでこれも回す (テスト helpAssist が、作り直した文と同じかを確かめる)。

f = fullfile(crs.root(), "resources", "help-ja.md");
writelines(crs.helpText(), f, Encoding="UTF-8");
fprintf("ヘルプの文: %s\n", f);
end
