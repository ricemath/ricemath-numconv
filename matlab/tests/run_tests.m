function failures = run_tests()
    % RUN_TESTS Run test() on every matlab/tests/test_*.m file and return the failure count.
    %   failures = run_tests()
    %
    %   The files are found next to this file. Each file holds %!test blocks.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    here = fileparts(mfilename('fullpath'));
    files = dir(fullfile(here, 'test_*.m'));
    failures = 0;
    for k = 1:numel(files)
        [~, name] = fileparts(files(k).name);
        [passed, total] = test(name, 'quiet');
        printf('%s: %d of %d passed\n', name, passed, total);
        failures = failures + (total - passed);
    end
    printf('failures: %d\n', failures);
end
