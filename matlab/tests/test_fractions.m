function test_fractions()
    % TEST_FRACTIONS Replay of tests/fixtures/fraction.tsv through the fraction wrappers.
    %   Run with test('test_fractions') or through run_tests.
    %
    %   The fixture file is read in place. The tolerance of the Rust test is used for
    %   the error of the nearest fraction. The last test reads the C header and fails
    %   when a function has no wrapper.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_fractions'')');
end

%!function root = repo_root()
%!  root = fileparts(fileparts(fileparts(which('test_fractions'))));
%!endfunction

%!function rows = load_rows(name)
%!  path = fullfile(repo_root(), 'tests', 'fixtures', 'fraction.tsv');
%!  lines = strsplit(fileread(path), "\n");
%!  rows = {};
%!  for k = 3:numel(lines)
%!    f = ostrsplit(lines{k}, "\t");
%!    if numel(f) >= 5 && strcmp(f{1}, name)
%!      rows{end + 1} = f;
%!    endif
%!  end
%!  assert(! isempty(rows), ['no fixture rows for ' name]);
%!endfunction

%!function text = show(r)
%!  text = [r.num '/' r.den];
%!endfunction

%!test
%! % decimal_text_to_fraction, float_to_fraction_exact, parse_fraction: fixture rows
%! names = {'decimal_text_to_fraction', 'float_to_fraction_exact', 'parse_fraction'};
%! for n = 1:numel(names)
%!   rows = load_rows(names{n});
%!   for k = 1:numel(rows)
%!     f = rows{k};
%!     arg = f{2};
%!     if strcmp(names{n}, 'float_to_fraction_exact')
%!       arg = str2double(arg);
%!     endif
%!     [r, err] = ricemath.numconv.(names{n})(arg);
%!     if isempty(f{3})
%!       assert(isempty(err), [names{n} ' ' f{2}]);
%!       assert(show(r), f{4});
%!     else
%!       assert(err.kind_name, f{3});
%!       assert(r, []);
%!     endif
%!   end
%! end

%!test
%! % best_fraction and best_fraction_text
%! rows = load_rows('best_fraction');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   r = ricemath.numconv.best_fraction(str2double(a{1}), str2double(a{2}));
%!   assert(any(strcmp(show(r), strsplit(rows{k}{4}, "|"))), rows{k}{2});
%! end
%! rows = load_rows('best_fraction_text');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   r = ricemath.numconv.best_fraction_text(a{1}, str2double(a{2}));
%!   assert(any(strcmp(show(r), strsplit(rows{k}{4}, "|"))), rows{k}{2});
%! end

%!test
%! % best_fraction_exact: the exact fraction of a double gives the same result as best_fraction
%! rows = load_rows('best_fraction');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   x = str2double(a{1});
%!   e = ricemath.numconv.float_to_fraction_exact(x);
%!   r = ricemath.numconv.best_fraction_exact(e.num, e.den, str2double(a{2}));
%!   assert(any(strcmp(show(r), strsplit(rows{k}{4}, "|"))), rows{k}{2});
%! end

%!test
%! % nearest_fraction_of and nearest_fraction_error
%! rows = load_rows('nearest_fraction_of');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   % The denominator goes as text: a double cannot hold 2^64 - 1 exactly.
%!   r = ricemath.numconv.nearest_fraction_of(str2double(a{1}), a{2});
%!   assert([r.whole ',' r.num ',' r.den], rows{k}{4});
%! end
%! rows = load_rows('nearest_fraction_error');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   x = str2double(a{1});
%!   got = ricemath.numconv.nearest_fraction_error(x, a{2});
%!   assert(abs(got - str2double(rows{k}{4})) <= 1e-15 * abs(x) + 1e-300);
%! end

%!test
%! % is_terminating_decimal and decimal_digits_needed
%! rows = load_rows('is_terminating_decimal');
%! for k = 1:numel(rows)
%!   got = ricemath.numconv.is_terminating_decimal(str2double(rows{k}{2}));
%!   assert(islogical(got));
%!   assert(got, strcmp(rows{k}{4}, 'true'));
%! end
%! rows = load_rows('decimal_digits_needed');
%! for k = 1:numel(rows)
%!   assert(ricemath.numconv.decimal_digits_needed(str2double(rows{k}{2})), str2double(rows{k}{4}));
%! end

%!test
%! % fraction_to_decimal_text: text and the exact flag
%! rows = load_rows('fraction_to_decimal_text');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   r = ricemath.numconv.fraction_to_decimal_text(a{1}, a{2}, str2double(a{3}), a{4});
%!   assert(r.text, rows{k}{4});
%!   assert(r.exact, strcmp(rows{k}{5}, 'exact'));
%! end

%!test
%! % write_feet_inches
%! rows = load_rows('write_feet_inches');
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   got = ricemath.numconv.write_feet_inches(str2double(a{1}), str2double(a{2}));
%!   assert(got, rows{k}{4});
%! end

%!test
%! % an invalid input gives ricemath:numconv:invalid, or the err struct with two outputs
%! assert_invalid = @(varargin) 0;
%! [r, err] = ricemath.numconv.best_fraction(Inf, 10);
%! assert(err.kind_name, 'invalid');
%! [r, err] = ricemath.numconv.best_fraction_exact(1, 0, 10);
%! assert(err.kind_name, 'invalid');
%! [r, err] = ricemath.numconv.decimal_text_to_fraction('abc');
%! assert(err.kind_name, 'invalid');
%! [r, err] = ricemath.numconv.fraction_to_decimal_text(1, 8, 3, 'sideways');
%! assert(err.kind_name, 'invalid');
%! [r, err] = ricemath.numconv.write_feet_inches(1, 0);
%! assert(err.kind_name, 'invalid');
%! try
%!   ricemath.numconv.parse_fraction('1/0');
%!   assert(false);
%! catch caught
%!   assert(caught.identifier, 'ricemath:numconv:invalid');
%! end
%! try
%!   ricemath.numconv.best_fraction([1 2], 10);
%!   assert(false);
%! catch caught
%!   assert(caught.identifier, 'ricemath:numconv:invalid');
%! end

%!function missing = missing_functions(folder, exceptions)
%!  header = fileread(fullfile(repo_root(), 'capi', 'include', 'ricemath_numconv.h'));
%!  tokens = regexp(header, 'int32_t\s+rm_numconv_(\w+)\s*\(', 'tokens');
%!  coverage = fileread(fullfile(repo_root(), 'docs', 'language-coverage.md'));
%!  suffixes = regexp(coverage, '\| matlab \| `\*([^`]+)` \|', 'tokens');
%!  missing = {};
%!  for k = 1:numel(tokens)
%!    name = tokens{k}{1};
%!    if any(cellfun(@(suffix) endsWith(name, suffix{1}), suffixes))
%!      continue;
%!    endif
%!    if ! any(strcmp(name, exceptions)) && ! exist(fullfile(folder, [name '.m']), 'file')
%!      missing{end + 1} = name;
%!    endif
%!  end
%!endfunction

%!test
%! % coverage: every function of the C header has a wrapper or a documented exception
%! folder = fileparts(which('ricemath.numconv.version'));
%! missing = missing_functions(folder, {});
%! assert(isempty(missing), ['no wrapper for: ' strjoin(missing, ', ')]);

%!test
%! % coverage: a copy of the folder without one wrapper fails and names the function
%! folder = fileparts(which('ricemath.numconv.version'));
%! copy = tempname();
%! mkdir(copy);
%! copyfile(fullfile(folder, '*.m'), copy);
%! delete(fullfile(copy, 'write_feet_inches.m'));
%! missing = missing_functions(copy, {});
%! confirm_recursive_rmdir(false, 'local');
%! rmdir(copy, 's');
%! assert(missing, {'write_feet_inches'});
