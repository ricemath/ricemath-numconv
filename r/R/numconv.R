# Turn exact small R numbers into decimal text. Wide values must be strings.
.value <- function(value) {
  if (is.character(value) && length(value) == 1L && !is.na(value)) return(value)
  if (!(is.integer(value) || is.double(value)) || length(value) != 1L ||
      is.na(value) || !is.finite(value) || value != trunc(value) ||
      abs(value) > 2^53 - 1) {
    stop("invalid: value: use one exact integer or a decimal string", call. = FALSE)
  }
  sprintf("%.0f", value)
}

.call <- function(id, text, base = 10L) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    stop("invalid: text: use one string", call. = FALSE)
  }
  if (!(is.integer(base) || is.double(base)) || length(base) != 1L ||
      is.na(base) || !is.finite(base) || base != trunc(base) || base < 2 || base > 36) {
    stop("invalid: base: use a whole number from 2 to 36", call. = FALSE)
  }
  .Call(C_convert, as.integer(id), text, as.integer(base))
}

# See the write_roman help topic for the rule, errors and an example.
write_roman <- function(value) .call(0L, .value(value))

# See the write_cardinal help topic for the rule, errors and an example.
write_cardinal <- function(value) .call(1L, .value(value))

# See the write_ordinal help topic for the rule, errors and an example.
write_ordinal <- function(value) .call(2L, .value(value))

# See the write_ordinal_number help topic for the rule, errors and an example.
write_ordinal_number <- function(value) .call(3L, .value(value))

# See the write_radix help topic for the rule, errors and an example.
write_radix <- function(value, base) .call(4L, .value(value), base)

# See the write_negative_radix help topic for the rule, errors and an example.
write_negative_radix <- function(value, base) .call(5L, .value(value), base)

# See the write_balanced_ternary help topic for the rule, errors and an example.
write_balanced_ternary <- function(value) .call(6L, .value(value))

# See the parse_roman help topic for the rule, errors and an example.
parse_roman <- function(text) .call(7L, text)

# See the parse_cardinal help topic for the rule, errors and an example.
parse_cardinal <- function(text) .call(8L, text)

# See the parse_radix help topic for the rule, errors and an example.
parse_radix <- function(text, base) .call(9L, text, base)

# See the parse_negative_radix help topic for the rule, errors and an example.
parse_negative_radix <- function(text, base) .call(10L, text, base)

# See the parse_balanced_ternary help topic for the rule, errors and an example.
parse_balanced_ternary <- function(text) .call(11L, text)

# Fractions. A 128-bit value is a decimal string or an exact small number; a fraction result is
# a named character vector c(numerator = , denominator = ) because R has no 128-bit integer.
.x <- function(x) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) && !is.nan(x)) {
    stop("invalid: x: use one number", call. = FALSE)
  }
  as.double(x)
}

.fraction <- function(id, text = "", den = "", x = 0, limit = "0", mode = 0L) {
  .Call(C_fraction, as.integer(id), text, den, x, limit, as.integer(mode))
}

.named <- function(result) stats::setNames(result, c("numerator", "denominator"))

# See the decimal_text_to_fraction help topic for the rule, errors and an example.
decimal_text_to_fraction <- function(text) .named(.fraction(0L, text))

# See the float_to_fraction_exact help topic for the rule, errors and an example.
float_to_fraction_exact <- function(x) .named(.fraction(1L, x = .x(x)))

# See the best_fraction help topic for the rule, errors and an example.
best_fraction <- function(x, max_denominator) {
  .named(.fraction(2L, x = .x(x), limit = .value(max_denominator)))
}

# See the best_fraction_exact help topic for the rule, errors and an example.
best_fraction_exact <- function(numerator, denominator, max_denominator) {
  .named(.fraction(3L, .value(numerator), .value(denominator), limit = .value(max_denominator)))
}

# See the best_fraction_text help topic for the rule, errors and an example.
best_fraction_text <- function(text, max_denominator) {
  .named(.fraction(4L, text, limit = .value(max_denominator)))
}

# See the nearest_fraction_of help topic for the rule, errors and an example.
nearest_fraction_of <- function(x, denominator) {
  stats::setNames(.fraction(5L, x = .x(x), limit = .value(denominator)),
                  c("whole", "numerator", "denominator"))
}

# See the nearest_fraction_error help topic for the rule, errors and an example.
nearest_fraction_error <- function(x, denominator) {
  .fraction(6L, x = .x(x), limit = .value(denominator))
}

# See the write_mixed help topic for the rule, errors and an example.
write_mixed <- function(numerator, denominator) {
  .fraction(7L, .value(numerator), .value(denominator))
}

# See the write_fraction help topic for the rule, errors and an example.
write_fraction <- function(numerator, denominator) {
  .fraction(8L, .value(numerator), .value(denominator))
}

# See the parse_fraction help topic for the rule, errors and an example.
parse_fraction <- function(text) .named(.fraction(9L, text))

# See the is_terminating_decimal help topic for the rule, errors and an example.
is_terminating_decimal <- function(denominator) .fraction(10L, den = .value(denominator))

# See the decimal_digits_needed help topic for the rule, errors and an example.
decimal_digits_needed <- function(denominator) .fraction(11L, den = .value(denominator))

# See the fraction_to_decimal_text help topic for the rule, errors and an example.
fraction_to_decimal_text <- function(numerator, denominator, digits, rounding = "half-even") {
  codes <- c("half-even" = 0L, "half-up" = 1L, "toward-zero" = 2L)
  if (!is.character(rounding) || length(rounding) != 1L || !(rounding %in% names(codes))) {
    stop("invalid: rounding: use half-even, half-up or toward-zero", call. = FALSE)
  }
  result <- .fraction(12L, .value(numerator), .value(denominator), limit = .value(digits),
                      mode = codes[[rounding]])
  list(text = result[[1L]], exact = identical(result[[2L]], "exact"))
}

# See the write_feet_inches help topic for the rule, errors and an example.
write_feet_inches <- function(total_inches, denominator) {
  .fraction(13L, x = .x(total_inches), limit = .value(denominator))
}
