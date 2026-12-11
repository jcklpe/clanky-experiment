# Compatibility helper: the Quarto document owns the code; these scripts do not duplicate it.
source_qmd_chunk <- function(label, envir = parent.frame()) {
  lines <- readLines('analysis.qmd', warn = FALSE)
  start <- which(lines == paste0('#| label: ', label))
  if (length(start) != 1L) stop('Expected exactly one named Quarto chunk.')
  finish <- which(seq_along(lines) > start & lines == '```')[1]
  if (is.na(finish)) stop('Unclosed Quarto chunk.')
  eval(parse(text = lines[seq.int(start + 1L, finish - 1L)]), envir = envir)
}
