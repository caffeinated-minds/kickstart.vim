The bundled runtime comes from the archive’s Fuzzbox checkout at commit
`d757bb71d33e9a754edc9588b315cee173584b07`. It includes the upstream
plugin, autoload scripts, help files and MIT license. Help tags are generated
from those files so that `:help fuzzbox` works offline.

Two local changes apply to this version. The menu positions its cursor with
`winrestview()` so opening a picker through a mapping leaves the prompt empty.
File preview checks for a regular file and escapes the path for Vim’s filetype
detection command.
