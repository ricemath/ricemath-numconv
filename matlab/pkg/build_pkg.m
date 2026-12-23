function tarball = build_pkg(out_dir, mex_file)
    % BUILD_PKG Build the Octave package ricemath-numconv-<version>.tar.gz in out_dir.
    %   tarball = build_pkg(out_dir, mex_file)
    %
    %   The files are copied into a staging folder under out_dir. Nothing is written
    %   into the source tree. The INDEX file is written from the function list of the
    %   generator (python3 tools/matlab/gen_mex.py --list).
    %
    %   Copyright (c) 2026 Kevin J. Rice

    here = fileparts(mfilename('fullpath'));
    root = fileparts(fileparts(here));
    desc = fileread(fullfile(here, 'DESCRIPTION'));
    tok = regexp(desc, '^Version:\s*(\S+)', 'tokens', 'lineanchors', 'once');
    name = ['ricemath-numconv-' tok{1}];
    stage = fullfile(out_dir, name);
    if ~isfolder(stage)
        mkdir(stage);
    end
    inst = fullfile(stage, 'inst');
    mkdir(inst);
    copyfile(fullfile(root, 'matlab', 'src', '*.m'), inst);
    copyfile(fullfile(root, 'matlab', 'generated', '+ricemath'), fullfile(inst, '+ricemath'));
    copyfile(mex_file, inst);
    copyfile(fullfile(here, 'DESCRIPTION'), stage);
    copyfile(fullfile(root, 'LICENSE-MIT'), stage);
    copyfile(fullfile(root, 'LICENSE-MIT'), fullfile(stage, 'COPYING'));
    copyfile(fullfile(root, 'LICENSE-APACHE'), stage);
    write_index(stage, root);
    tar_name = [name '.tar'];
    tar(fullfile(out_dir, tar_name), name, out_dir);
    gzip(fullfile(out_dir, tar_name), out_dir);
    delete(fullfile(out_dir, tar_name));
    tarball = fullfile(out_dir, [name '.tar.gz']);
end

function write_index(stage, root)
    [status, listing] = system(['python3 -I "' fullfile(root, 'tools', 'matlab', 'gen_mex.py') ...
                                '" --list']);
    if status != 0
        error('build_pkg:list', 'gen_mex.py --list failed');
    end
    names = strsplit(strtrim(listing), "\n");
    fid = fopen(fullfile(stage, 'INDEX'), 'w');
    fprintf(fid, 'ricemath-numconv >> ricemath numconv\nNumber conversion\n');
    fprintf(fid, '  ricemath.numconv.%s\n', names{:});
    fprintf(fid, '  ricemath.numconv.version\n');
    fclose(fid);
end
