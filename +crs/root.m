function r = root()
% ROOT  CraftedSlide のフォルダ (+crs・resources のある所)
%
%   r = crs.root()

r = string(fileparts(fileparts(mfilename("fullpath"))));
end
