test_that("Given header functions, when fixtures replay, then results agree", {
  root <- Sys.getenv("NUMCONV_ROOT")
  rows <- read.delim(file.path(root, "tests/fixtures/values.tsv"), skip = 1,
                     colClasses = "character", quote = "", comment.char = "",
                     na.strings = NULL, check.names = FALSE)
  header <- readLines(file.path(root, "capi/include/ricemath_numconv.h"))
  declarations <- grep("^int32_t rm_numconv_", header, value = TRUE)
  header_names <- sub("^int32_t rm_numconv_([a-z0-9_]+)\\(.*", "\\1", declarations)
  exceptions <- readLines(file.path(root, "docs/language-coverage.md"))
  exceptions <- grep("^\\| r \\| `\\*", exceptions, value = TRUE)
  suffixes <- sub("^\\| r \\| `\\*([^`]+)` \\|.*", "\\1", exceptions)
  header_names <- header_names[!vapply(header_names, function(name) {
    any(endsWith(name, suffixes))
  }, logical(1))]
  fraction_names <- c("decimal_text_to_fraction", "float_to_fraction_exact", "best_fraction",
                      "best_fraction_exact", "best_fraction_text", "nearest_fraction_of",
                      "nearest_fraction_error", "write_mixed", "write_fraction", "parse_fraction",
                      "is_terminating_decimal", "decimal_digits_needed",
                      "fraction_to_decimal_text", "write_feet_inches")
  expect_setequal(header_names, getNamespaceExports("rmathnumconv"))
  expect_true(all(fraction_names %in% getNamespaceExports("rmathnumconv")))
  seen <- character()
  rendered <- character()
  expected <- character()
  parsed <- character()
  originals <- character()
  for (i in seq_len(nrow(rows))) {
    row <- rows[i, ]
    args <- if (row$args == "") "" else strsplit(row$args, ";", fixed = TRUE)[[1]]
    if (startsWith(row[["function"]], "parse_")) {
      expect_error(do.call(get(row[["function"]]), as.list(args)), row$error)
      seen <- c(seen, row[["function"]])
    } else {
      name <- paste0("write_", row[["function"]])
      if (length(args) == 2L) args <- list(args[1], as.integer(args[2]))
      else args <- as.list(args)
      rendered <- c(rendered, do.call(get(name), args))
      expected <- c(expected, row$value)
      seen <- c(seen, name)
      reader <- paste0("parse_", row[["function"]])
      if (exists(reader, mode = "function")) {
        args[[1]] <- row$value
        parsed <- c(parsed, as.character(do.call(get(reader), args)))
        originals <- c(originals, strsplit(row$args, ";", fixed = TRUE)[[1]][1])
        seen <- c(seen, reader)
      }
    }
  }
  expect_identical(rendered, expected)
  expect_identical(parsed, originals)
  expect_gt(nrow(rows), 4000)
  expect_setequal(unique(seen), setdiff(getNamespaceExports("rmathnumconv"), fraction_names))
})

test_that("Given rejected inputs, when called, then R catches errors and continues", {
  expect_error(write_roman(0), "invalid.*value")
  expect_error(write_roman(65536), "value")
  expect_error(write_cardinal("170141183460469231731687303715884105728"), "overflow")
  expect_error(write_ordinal("340282366920938463463374607431768211456"), "overflow")
  expect_error(write_ordinal("-1"), "value")
  expect_error(parse_radix("2", 2), "invalid.*text")
  expect_error(parse_negative_radix("2", 2), "invalid.*text")
  expect_error(parse_balanced_ternary("2"), "invalid.*text")
  expect_error(parse_cardinal("one and two"), "invalid.*text")
  for (x in list(NA, NaN, Inf, 1.5, 2^53, c(1, 2), NULL, TRUE)) {
    expect_error(write_cardinal(x), "value")
  }
  for (x in list(NA_character_, c("I", "II"), 1, NULL)) {
    expect_error(parse_roman(x), "text")
  }
  for (base in list(NA, Inf, 2.5, -2, 1, 37, c(2, 3), "2", TRUE)) {
    expect_error(write_radix(1, base), "base")
  }
  expect_identical(write_cardinal(42), "forty-two")
  expect_identical(parse_radix("ff", 16), "255")
})

test_that("Given the fraction rows, when each function runs, then it agrees with the oracle", {
  root <- Sys.getenv("NUMCONV_ROOT")
  rows <- read.delim(file.path(root, "tests/fixtures/fraction.tsv"), skip = 1,
                     colClasses = "character", quote = "", comment.char = "",
                     na.strings = NULL, check.names = FALSE)
  pair <- function(got) paste0(got[["numerator"]], "/", got[["denominator"]])
  expect_gt(nrow(rows), 1000)
  for (i in seq_len(nrow(rows))) {
    row <- rows[i, ]
    f <- row[["function"]]
    a <- strsplit(row$args, ";", fixed = TRUE)[[1]]
    v <- row$value
    if (f == "decimal_text_to_fraction") {
      expect_identical(pair(decimal_text_to_fraction(row$args)), v, info = row$args)
    } else if (f == "float_to_fraction_exact") {
      expect_identical(pair(float_to_fraction_exact(as.double(row$args))), v, info = row$args)
    } else if (f == "best_fraction") {
      got <- best_fraction(as.double(a[1]), a[2])
      expect_true(pair(got) %in% strsplit(v, "|", fixed = TRUE)[[1]], info = row$args)
      exact <- float_to_fraction_exact(as.double(a[1]))
      again <- best_fraction_exact(exact[["numerator"]], exact[["denominator"]], a[2])
      expect_identical(again, got, info = row$args)
    } else if (f == "best_fraction_text") {
      expect_identical(pair(best_fraction_text(a[1], a[2])), v, info = row$args)
    } else if (f == "nearest_fraction_of") {
      expect_identical(paste(nearest_fraction_of(as.double(a[1]), a[2]), collapse = ","), v,
                       info = row$args)
    } else if (f == "nearest_fraction_error") {
      got <- nearest_fraction_error(as.double(a[1]), a[2])
      expect_lte(abs(got - as.double(v)), 1e-15 * abs(as.double(a[1])) + 1e-300)
    } else if (f == "write_feet_inches") {
      expect_identical(write_feet_inches(as.double(a[1]), a[2]), v, info = row$args)
    } else if (f == "write_mixed") {
      expect_identical(write_mixed(a[1], a[2]), v, info = row$args)
      back <- parse_fraction(write_fraction(a[1], a[2]))
      expect_identical(write_mixed(back[["numerator"]], back[["denominator"]]),
                       write_mixed(a[1], a[2]), info = row$args)
    } else if (f == "parse_fraction") {
      if (nzchar(row$error)) expect_error(parse_fraction(row$args), "invalid")
      else expect_identical(pair(parse_fraction(row$args)), v, info = row$args)
    } else if (f == "is_terminating_decimal") {
      expect_identical(is_terminating_decimal(a[1]), v == "true", info = row$args)
    } else if (f == "decimal_digits_needed") {
      expect_identical(decimal_digits_needed(a[1]), as.integer(v), info = row$args)
    } else if (f == "fraction_to_decimal_text") {
      got <- fraction_to_decimal_text(a[1], a[2], a[3], a[4])
      expect_identical(got$text, v, info = row$args)
      expect_identical(got$exact, row$scale == "exact", info = row$args)
    } else {
      fail(paste("unknown function", f))
    }
  }
})

test_that("Given invalid fraction input, when called, then R catches an error and continues", {
  expect_error(parse_fraction("1/0"), "invalid.*")
  expect_error(best_fraction(NaN, 10))
  expect_error(best_fraction(1.5, 0))
  expect_error(decimal_digits_needed(3))
  expect_error(fraction_to_decimal_text(1, 3, 2, "up"), "rounding")
  expect_error(write_mixed("170141183460469231731687303715884105728", 1), "overflow")
  expect_error(best_fraction(1e-300, 10), "overflow")
  expect_error(write_mixed("x", 1), "invalid")
  expect_identical(write_mixed(7, 2), "3 1/2")
})
