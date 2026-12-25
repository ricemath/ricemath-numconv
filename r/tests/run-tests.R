library(rmathnumconv)
stopifnot(requireNamespace("testthat", quietly = TRUE))
root <- Sys.getenv("NUMCONV_ROOT")
started <- proc.time()[["elapsed"]]
testthat::test_dir(file.path(root, "r/tests/testthat"), reporter = "silent",
                   stop_on_failure = TRUE)
elapsed <- proc.time()[["elapsed"]] - started
stopifnot(elapsed < 60)
for (name in getNamespaceExports("rmathnumconv")) {
  example(name, package = "rmathnumconv", character.only = TRUE, echo = FALSE)
}
cat(sprintf("R: all 26 functions, fixture replay, errors and examples passed (%.2f s)\n", elapsed))
