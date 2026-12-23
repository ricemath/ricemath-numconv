function test_pkg()
    % TEST_PKG Tests that the Octave package builds, installs and loads from a temporary prefix.
    %   Run with test('test_pkg') or through run_tests from the repository folder.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_pkg'')');
end

%!test
%! % build_pkg, pkg install -local, pkg load and one call; nothing is written into the tree
%! root = pwd();
%! mex_file = file_in_loadpath('ricemath_numconv_mex.mex');
%! assert(! isempty(mex_file), 'the MEX file is not on the path');
%! [~, before] = system(['git -C "' root '" status --porcelain --ignored']);
%! work = tempname();
%! mkdir(work);
%! [old_prefix, old_arch] = pkg('prefix');
%! old_list = pkg('local_list');
%! old_path = path();
%! unwind_protect
%!   addpath(fullfile(root, 'matlab', 'pkg'));
%!   tarball = build_pkg(fullfile(work, 'out'), mex_file);
%!   assert(exist(tarball, 'file') == 2);
%!   prefix = fullfile(work, 'prefix');
%!   mkdir(prefix);
%!   pkg('prefix', prefix, prefix);
%!   pkg('local_list', fullfile(work, 'octave_packages'));
%!   pkg('install', '-local', tarball);
%!   pkg('load', 'ricemath-numconv');
%!   assert(ricemath.numconv.write_roman(1994), 'MCMXCIV');
%!   assert(! isempty(strfind(which('ricemath_numconv_call'), work)));
%!   [~, after] = system(['git -C "' root '" status --porcelain --ignored']);
%!   assert(after, before);
%! unwind_protect_cleanup
%!   try
%!     pkg('unload', 'ricemath-numconv');
%!     pkg('uninstall', 'ricemath-numconv');
%!   catch
%!   end_try_catch
%!   pkg('prefix', old_prefix, old_arch);
%!   pkg('local_list', old_list);
%!   path(old_path);
%!   confirm_recursive_rmdir(false, 'local');
%!   rmdir(work, 's');
%! end_unwind_protect
