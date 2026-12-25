test_that("Given header functions, when fixtures replay, then results agree", {
  root <- Sys.getenv("NUMCONV_ROOT")
  rows <- read.delim(file.path(root, "tests/fixtures/values.tsv"), skip = 1,
                     colClasses = "character", quote = "", comment.char = "",
                     na.strings = NULL, check.names = FALSE)
  header <- readLines(file.path(root, "capi/include/ricemath_numconv.h"))
  declarations <- grep("^int32_t rm_numconv_", header, value = TRUE)
  header_names <- sub("^int32_t rm_numconv_([a-z_]+)\\(.*", "\\1", declarations)
  not_offered <- c("decimal_text_to_fraction", "float_to_fraction_exact", "best_fraction",
                   "best_fraction_exact", "best_fraction_text", "nearest_fraction_of",
                   "nearest_fraction_error", "write_mixed", "write_fraction", "parse_fraction",
                   "is_terminating_decimal", "decimal_digits_needed",
                   "fraction_to_decimal_text", "write_feet_inches")
  expect_setequal(setdiff(header_names, not_offered), getNamespaceExports("rmathnumconv"))
  expect_true(all(vapply(not_offered, grepl, logical(1), paste(readLines(file.path(root, "r/README.md")), collapse = " "), fixed = TRUE)))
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
  expect_setequal(unique(seen), getNamespaceExports("rmathnumconv"))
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
