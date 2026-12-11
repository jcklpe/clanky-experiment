# Test implementation on invented examples only. No study files are read.
source('R/rq1a.R')
make_readers <- function(english, chinese) {
  gaps <- c(english, chinese)
  data.frame(reader_id = seq_along(gaps),
             language = rep(c('English', 'Chinese'), c(length(english), length(chinese))),
             assigned_label = 'no_label', human_style_mean = 2,
             qwen_style_mean = 2 + gaps, source_gap = gaps)
}
near <- function(x, y) stopifnot(isTRUE(all.equal(unname(x), unname(y), tolerance = 1e-10)))
balanced <- make_readers(c(-0.4, 0.2, 0.7, 1.1, 1.4), c(-0.6, -0.1, 0.1, 0.4, 0.7))
result <- run_rq1a(balanced)
long <- rbind(transform(balanced, source = 'human', style = human_style_mean),
              transform(balanced, source = 'qwen', style = qwen_style_mean))
long$reader_id <- factor(long$reader_id)
long$language <- factor(long$language)
long$source <- factor(long$source)
# Give readers different baselines without changing their paired gaps.
long$style <- long$style + as.integer(long$reader_id) / 20
reference <- summary(aov(style ~ source * language + Error(reader_id/source), data = long))
within <- reference[['Error: reader_id:source']][[1]]
near(result$F, within[c(1, 2), 'F value'])
near(result$p_raw, within[c(1, 2), 'Pr(>F)'])

# Independent formulas check unequal group sizes and the equal-language source contrast.
unbalanced <- balanced[-1, ]
result <- run_rq1a(unbalanced)
x <- unbalanced$source_gap[unbalanced$language == 'English']
y <- unbalanced$source_gap[unbalanced$language == 'Chinese']
error_df <- length(x) + length(y) - 2
pooled_variance <- ((length(x)-1)*var(x) + (length(y)-1)*var(y)) / error_df
expected_estimate <- c((mean(x)+mean(y))/2, mean(x)-mean(y))
expected_se <- sqrt(pooled_variance * (1/length(x)+1/length(y))) * c(0.5, 1)
near(result$estimate, expected_estimate)
near(result$standard_error, expected_se)
near(result$F, (expected_estimate/expected_se)^2)
near(result$p_raw, 2 * pt(-abs(expected_estimate/expected_se), error_df))
near(result$ci_low, expected_estimate - qt(.975, error_df)*expected_se)
near(result$partial_eta_squared, result$F/(result$F+error_df))
ordered <- order(result$p_raw)
manual_holm <- pmin(1, cummax(result$p_raw[ordered] * c(2, 1)))
near(result$p_holm[ordered], manual_holm)
near(run_rq1a(unbalanced[nrow(unbalanced):1, ])$F, result$F)

# Guard against accidentally passing labeled readers or missing/duplicate/incorrect gaps.
rejected <- function(x) stopifnot(inherits(try(run_rq1a(x), silent = TRUE), 'try-error'))
bad <- balanced; bad$assigned_label[1] <- 'told_LLM'; rejected(bad)
bad <- balanced; bad$source_gap[1] <- NA_real_; rejected(bad)
bad <- balanced; bad$reader_id[1] <- bad$reader_id[2]; rejected(bad)
bad <- balanced; bad$source_gap[1] <- 3; rejected(bad)
cat('PASS: balanced mixed ANOVA, unequal-size formulas, intervals, effect sizes, Holm, row order and input guards.\n')
