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
