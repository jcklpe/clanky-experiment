source('R/simulate.R')
source('R/analysis.R')

near <- function(actual, expected) {
  stopifnot(isTRUE(all.equal(unname(actual), unname(expected), tolerance = 1e-9)))
}

study <- simulate_study()
stopifnot(identical(study, simulate_study()))
stopifnot(!identical(study, simulate_study(seed = 392L)))
source <- study$passages$actual_source[match(study$ratings$passage_id, study$passages$passage_id)]
topic <- study$passages$topic[match(study$ratings$passage_id, study$passages$passage_id)]
stopifnot(all(table(study$ratings$reader_id, source) == 6L))
stopifnot(all(vapply(split(topic, study$ratings$reader_id), function(x) length(unique(x)) == 12L, logical(1))))
stopifnot(all(vapply(study$ratings[c('llm_style', features)], function(x) {
  anyNA(x) && all(na.omit(x) %in% 1:5)
}, logical(1))))

results <- analyze_study(study)
first_reader <- results$paired$reader_id[1]
first_ratings <- study$ratings$llm_style[study$ratings$reader_id == first_reader]
first_sources <- source[study$ratings$reader_id == first_reader]
near(results$paired$source_gap[1],
     mean(first_ratings[first_sources == 'qwen'], na.rm = TRUE) -
       mean(first_ratings[first_sources == 'human'], na.rm = TRUE))

missing <- study
missing$ratings$llm_style[study$ratings$reader_id == first_reader & source == 'qwen'] <- NA_integer_
without_pair <- analyze_study(missing)
stopifnot(!(first_reader %in% without_pair$paired$reader_id),
          nrow(without_pair$paired) == nrow(results$paired) - 1L)

as_long <- function(readers) {
  long <- rbind(transform(readers, source = 'human', style = human_style_mean),
                transform(readers, source = 'qwen', style = qwen_style_mean))
  long$reader_id <- factor(long$reader_id)
  long$source <- factor(long$source)
  long
}

baseline <- subset(results$paired, assigned_label == 'no_label')
baseline$language <- factor(baseline$language)
source_fit <- summary(aov(style ~ source * language + Error(reader_id/source), as_long(baseline)))
near(results$source_tests$F, source_fit[['Error: reader_id:source']][[1]][1:2, 'F value'])
near(results$source_tests$p_holm, p.adjust(results$source_tests$p_raw, method = 'holm'))

for (lang in c('English', 'Chinese')) {
  readers <- results$paired[results$paired$language == lang, ]
  readers$assigned_label <- factor(readers$assigned_label)
  label_fit <- summary(aov(style ~ source * assigned_label + Error(reader_id/source), as_long(readers)))
  reported <- results$label_tests[results$label_tests$language == lang, ]
  near(reported$F, c(label_fit[['Error: reader_id']][[1]][1, 'F value'],
                     label_fit[['Error: reader_id:source']][[1]][2, 'F value']))
  gaps <- tapply(readers$source_gap, readers$assigned_label, mean)
  near(results$label_contrasts$estimate[results$label_contrasts$language == lang],
       gaps['told_llm'] - gaps['no_label'])
}

reader_row <- match(study$ratings$reader_id, study$readers$reader_id)
english <- study$readers$language[reader_row] == 'English'
no_label <- study$readers$assigned_label[reader_row] == 'no_label'
passage_ratings <- study$ratings[english & no_label, ]
style <- tapply(passage_ratings$llm_style, passage_ratings$passage_id, mean, na.rm = TRUE)
generality <- tapply(passage_ratings$generality, passage_ratings$passage_id, mean, na.rm = TRUE)
reported <- subset(results$correlations, language == 'English' & feature == 'generality' & source == 'pooled')
near(reported$spearman_rho, cor(round(generality, 12), round(style, 12), method = 'spearman'))

cat('Checks passed for the simulation, missing ratings, ANOVA, planned contrasts, and passage correlations.\n')
