function test_replay()
    % TEST_REPLAY Replay of every fixture row through the public wrappers.
    %   Run with test('test_replay') or through run_tests.
    %
    %   The file named by RICEMATH_NUMCONV_RESULTS holds the results of the Rust core: R lines
    %   and a last END line (see docs/c-api.md, section Fixture results file). Each R line is
    %   run through the wrapper and compared for status, result bits and detail field.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_replay'')');
end

%!function lines = load_results()
%!  path = getenv('RICEMATH_NUMCONV_RESULTS');
%!  if isempty(path)
%!    error('RICEMATH_NUMCONV_RESULTS is not set: it must name the fixture results file');
%!  end
%!  fid = fopen(path, 'r');
%!  if fid < 0
%!    error('RICEMATH_NUMCONV_RESULTS names a file that cannot be opened: %s', path);
%!  end
%!  text = fread(fid, Inf, 'char=>char')';
%!  fclose(fid);
%!  lines = strsplit(strtrim(text), "\n");
%!endfunction

%!function name = wrapper_name(case_name)
%!  family = strtok(case_name, ':');
%!  if any(strcmp(family, {'parse_roman', 'parse_cardinal'}))
%!    name = family;
%!  else
%!    name = ['write_' family];
%!  end
%!endfunction

%!function hex = to_hex(bytes)
%!  hex = '';
%!  if ~isempty(bytes)
%!    hex = lower(reshape(dec2hex(double(bytes), 2)', 1, []));
%!  end
%!endfunction

%!function value = decode_arg(field)
%!  if field(1) == 't'
%!    hex = field(2:end);
%!    value = '';
%!    if ~isempty(hex)
%!      value = char(hex2dec(reshape(hex, 2, [])'))';
%!    end
%!  elseif numel(field) > 16
%!    value = field(2:end);
%!  else
%!    value = str2double(field(2:end));
%!  end
%!endfunction

%!function args = decode_args(field)
%!  parts = strsplit(field, ',');
%!  args = cell(1, numel(parts));
%!  for k = 1:numel(parts)
%!    args{k} = decode_arg(parts{k});
%!  end
%!endfunction

%!function text = encode_result(value)
%!  if ischar(value)
%!    text = ['t' to_hex(value)];
%!  else
%!    text = sprintf('i%d', value);
%!  end
%!endfunction

%!function [count, diffs, seen] = replay(lines)
%!  count = 0;
%!  diffs = {};
%!  seen = {};
%!  for k = 1:numel(lines)
%!    f = ostrsplit(lines{k}, "\t");
%!    if ~strcmp(f{1}, 'R')
%!      continue
%!    end
%!    name = wrapper_name(f{4});
%!    seen{end + 1} = name;
%!    args = decode_args(f{5});
%!    [r, err] = ricemath.numconv.(name)(args{:});
%!    count = count + 1;
%!    status = 0;
%!    detail = '-';
%!    got = '-';
%!    if ~isempty(err)
%!      status = err.status;
%!      if isfield(err, 'argument')
%!        detail = err.argument;
%!      end
%!    else
%!      got = encode_result(r);
%!    end
%!    if status ~= str2double(f{7}) || ~strcmp(detail, f{8}) || ~strcmp(got, f{6})
%!      diffs{end + 1} = sprintf('line %d, %s', k, name);
%!    end
%!  end
%!endfunction

%!test
%! % every R line gives the same status, result bits and detail field; the count equals END
%! t0 = tic();
%! lines = load_results();
%! [count, diffs, seen] = replay(lines);
%! last = strsplit(lines{end}, ' ');
%! printf('replayed %d lines in %.1f s, differences: %d\n', count, toc(t0), numel(diffs));
%! for k = 1:min(10, numel(diffs))
%!   printf('difference: %s\n', diffs{k});
%! end
%! assert(last{1}, 'END');
%! assert(count, str2double(last{2}));
%! assert(numel(diffs), 0);
%! bound = {'write_roman', 'write_cardinal', 'write_ordinal', 'write_ordinal_number', ...
%!          'write_radix', 'write_negative_radix', 'write_balanced_ternary', ...
%!          'parse_roman', 'parse_cardinal'};
%! for k = 1:numel(bound)
%!   assert(any(strcmp(seen, bound{k})), ['no R line for ' bound{k}]);
%! end

%!test
%! % the bound functions with no row in the results file (the fraction ones are replayed
%! % from tests/fixtures/fraction.tsv by test_fractions): the test fails when this list changes
%! listed = sort({'parse_radix', 'parse_negative_radix', 'parse_balanced_ternary', ...
%!                'write_mixed', 'write_fraction', ...
%!                'decimal_text_to_fraction', 'float_to_fraction_exact', 'best_fraction', ...
%!                'best_fraction_exact', 'best_fraction_text', 'nearest_fraction_of', ...
%!                'nearest_fraction_error', 'parse_fraction', 'is_terminating_decimal', ...
%!                'decimal_digits_needed', 'fraction_to_decimal_text', 'write_feet_inches'});
%! files = dir(fullfile(fileparts(which('ricemath.numconv.parse_radix')), '*.m'));
%! names = strrep({files.name}, '.m', '');
%! names = names(~strcmp(names, 'version'));
%! lines = load_results();
%! [~, ~, seen] = replay(lines);
%! missing = sort(setdiff(names, seen));
%! assert(missing, listed);

%!test
%! % RICEMATH_NUMCONV_RESULTS unset: the failure message names the variable
%! saved = getenv('RICEMATH_NUMCONV_RESULTS');
%! unsetenv('RICEMATH_NUMCONV_RESULTS');
%! message = '';
%! try
%!   load_results();
%! catch caught
%!   message = caught.message;
%! end
%! setenv('RICEMATH_NUMCONV_RESULTS', saved);
%! assert(! isempty(strfind(message, 'RICEMATH_NUMCONV_RESULTS')));

%!test
%! % a field with no detail is none: err has no argument field
%! [r, err] = ricemath.numconv.write_roman(70000);
%! assert(! isfield(err, 'argument'));
