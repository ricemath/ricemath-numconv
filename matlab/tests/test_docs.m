function test_docs()
    % TEST_DOCS Tests that docs/matlab.md matches matlab/examples/example.m.
    %   Run with test('test_docs') or through run_tests from the repository folder.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_docs'')');
end

%!function lines = doc_block(doc, start_pattern)
%!  % lines of the first fenced block that follows the line start_pattern
%!  all = strsplit(doc, "\n");
%!  first = find(! cellfun(@isempty, regexp(all, start_pattern, 'once')), 1);
%!  assert(! isempty(first), ['the document has no line ' start_pattern]);
%!  open = first + find(strncmp(all(first + 1:end), '```', 3), 1);
%!  close = open + find(strcmp(all(open + 1:end), '```'), 1);
%!  lines = all(open + 1:close - 1);
%!endfunction

%!test
%! % the output of the example equals the text block after the marker, line by line
%! root = pwd();
%! doc = fileread(fullfile(root, 'docs', 'matlab.md'));
%! want = doc_block(doc, '^<!-- expected output of matlab/examples/example.m -->$');
%! % the script text runs in place, so the load path stays as it is
%! script = fileread(fullfile(root, 'matlab', 'examples', 'example.m'));
%! got = strsplit(strtrim(evalc(script)), "\n");
%! assert(numel(got), numel(want), 'the example prints a different number of lines');
%! for k = 1:numel(want)
%!   assert(got{k}, want{k}, sprintf('output line %d differs from docs/matlab.md', k));
%! end

%!test
%! % the matlab block of the Example section equals the script
%! root = pwd();
%! doc = fileread(fullfile(root, 'docs', 'matlab.md'));
%! want = doc_block(doc, '^The script `matlab/examples/example.m`:$');
%! got = strsplit(strtrim(fileread(fullfile(root, 'matlab', 'examples', 'example.m'))), "\n");
%! assert(numel(got), numel(want));
%! for k = 1:numel(want)
%!   assert(got{k}, want{k}, sprintf('script line %d differs from docs/matlab.md', k));
%! end

%!test
%! % the document names every function of the generator list
%! doc = fileread(fullfile(pwd(), 'docs', 'matlab.md'));
%! [status, listing] = system('python3 -I tools/matlab/gen_mex.py --list');
%! assert(status, 0);
%! names = strsplit(strtrim(listing), "\n");
%! assert(numel(names), 12);
%! for k = 1:numel(names)
%!   assert(! isempty(strfind(doc, ['### `' names{k} '`'])), ['the document lacks ' names{k}]);
%! end
