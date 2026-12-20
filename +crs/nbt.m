classdef nbt
    % NBT  統合版 (Bedrock・Education) の level.dat の読み書き (little-endian の NBT)
    %
    %   root = crs.nbt.readLevelDat("level.dat")            % 名前つきタグの木
    %   root = crs.nbt.set(root, "LevelName", 8, "題")     % 一番上のタグを変える (無ければ足す)。8 = 文字列
    %   v = crs.nbt.get(root, "GameType")
    %   crs.nbt.writeLevelDat("level.dat", root)
    %
    %   タグは struct(t, name, v)。t: 1 byte・2 short・3 int・4 long・5 float・6 double・7 byte の配列・8 文字列・
    %   9 リスト・10 compound・11 int の配列・12 long の配列。compound の v はタグの cell、リストの v は
    %   struct(et, items) (items は値の cell)。level.dat は先頭 8 バイト (版・長さ) のあとに名前つきの compound が 1 つ。

    methods (Static)
        function root = readLevelDat(file)
            fid = fopen(file, "r", "ieee-le"); c = onCleanup(@() fclose(fid));
            b = fread(fid, inf, "*uint8")';
            p = 9;                                   % 先頭 8 バイト (版・長さ) を飛ばす
            [root, ~] = crs.nbt.readNamed(b, p);
            root.version = typecast(b(1:4), "int32");
        end

        function writeLevelDat(file, root)
            body = crs.nbt.writeNamed(root);
            ver = int32(10); if isfield(root, "version"), ver = root.version; end
            head = [typecast(int32(ver), "uint8"), typecast(int32(numel(body)), "uint8")];
            fid = fopen(file, "w", "ieee-le"); c = onCleanup(@() fclose(fid));
            fwrite(fid, [head, body], "uint8");
        end

        function v = get(root, name)
            v = [];
            for i = 1:numel(root.v)
                if root.v{i}.name == name, v = root.v{i}.v; return; end
            end
        end

        function root = set(root, name, t, v)
            for i = 1:numel(root.v)
                if root.v{i}.name == name, root.v{i} = struct(t=t, name=string(name), v=v); return; end
            end
            root.v{end+1} = struct(t=t, name=string(name), v=v);
        end

        function [tag, p] = readNamed(b, p)
            t = b(p); p = p + 1;
            [name, p] = crs.nbt.readStr(b, p);
            [v, p] = crs.nbt.readPayload(b, p, t);
            tag = struct(t=double(t), name=name, v={v});
            tag.v = v;
        end

        function [v, p] = readPayload(b, p, t)
            switch t
                case 1, v = typecast(b(p), "int8"); p = p + 1;
                case 2, v = typecast(b(p:p+1), "int16"); p = p + 2;
                case 3, v = typecast(b(p:p+3), "int32"); p = p + 4;
                case 4, v = typecast(b(p:p+7), "int64"); p = p + 8;
                case 5, v = typecast(b(p:p+3), "single"); p = p + 4;
                case 6, v = typecast(b(p:p+7), "double"); p = p + 8;
                case 7, n = double(typecast(b(p:p+3), "int32")); p = p + 4; v = typecast(b(p:p+n-1), "int8"); p = p + n;
                case 8, [v, p] = crs.nbt.readStr(b, p);
                case 9
                    et = double(b(p)); p = p + 1;
                    n = double(typecast(b(p:p+3), "int32")); p = p + 4;
                    items = cell(1, n);
                    for i = 1:n, [items{i}, p] = crs.nbt.readPayload(b, p, et); end
                    v = struct(et=et, items={items});
                case 10
                    v = {};
                    while b(p) ~= 0
                        [tag, p] = crs.nbt.readNamed(b, p);
                        v{end+1} = tag; %#ok<AGROW>
                    end
                    p = p + 1;
                case 11, n = double(typecast(b(p:p+3), "int32")); p = p + 4; v = typecast(b(p:p+4*n-1), "int32"); p = p + 4 * n;
                case 12, n = double(typecast(b(p:p+3), "int32")); p = p + 4; v = typecast(b(p:p+8*n-1), "int64"); p = p + 8 * n;
                otherwise, error("crs:nbt", "知らないタグ %d (位置 %d)", t, p);
            end
        end

        function [s, p] = readStr(b, p)
            n = double(typecast(b(p:p+1), "uint16")); p = p + 2;
            s = string(native2unicode(b(p:p+n-1), "UTF-8")); p = p + n;
        end

        function out = writeNamed(tag)
            out = [uint8(tag.t), crs.nbt.str(tag.name), crs.nbt.payload(tag.t, tag.v)];
        end

        function out = payload(t, v)
            switch t
                case 1, out = typecast(int8(v), "uint8");
                case 2, out = typecast(int16(v), "uint8");
                case 3, out = typecast(int32(v), "uint8");
                case 4, out = typecast(int64(v), "uint8");
                case 5, out = typecast(single(v), "uint8");
                case 6, out = typecast(double(v), "uint8");
                case 7, out = [typecast(int32(numel(v)), "uint8"), typecast(int8(v(:)'), "uint8")];
                case 8, out = crs.nbt.str(v);
                case 9
                    parts = cellfun(@(x) crs.nbt.payload(v.et, x), v.items, UniformOutput=false);
                    out = [uint8(v.et), typecast(int32(numel(v.items)), "uint8"), parts{:}];
                case 10
                    parts = cellfun(@crs.nbt.writeNamed, v, UniformOutput=false);
                    out = [parts{:}, uint8(0)];
                case 11, out = [typecast(int32(numel(v)), "uint8"), typecast(int32(v(:)'), "uint8")];
                case 12, out = [typecast(int32(numel(v)), "uint8"), typecast(int64(v(:)'), "uint8")];
                otherwise, error("crs:nbt", "知らないタグ %d", t);
            end
        end

        function out = str(s)
            u = unicode2native(char(string(s)), "UTF-8");
            out = [typecast(uint16(numel(u)), "uint8"), u];
        end
    end
end
