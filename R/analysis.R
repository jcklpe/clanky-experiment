source('R/source-qmd-chunk.R')
source_qmd_chunk('rq1a-function')
source_qmd_chunk('rq2-functions')

features <- c('generality', 'template_like', 'vividness', 'personal_experience')
feature_labels <- c('Generality', 'Template-likeness', 'Vividness', 'Apparent personal experience')
spearman_summary <- function(data, features) {
  do.call(rbind, lapply(c('English', 'Chinese'), function(lang) {
    do.call(rbind, lapply(c('pooled', 'human', 'qwen'), function(src) {
      d <- data[data$language == lang & (src == 'pooled' | data$actual_source == src), ]
      do.call(rbind, lapply(features, function(v) {
        ok <- complete.cases(d[c('llm_style_mean', paste0(v, '_mean'))])
        x <- d[[paste0(v, '_mean')]][ok]; y <- d$llm_style_mean[ok]
        data.frame(language = lang, source = src, feature = v, n_passages = sum(ok),
                   spearman_rho = if (length(x) > 1 && sd(x) > 0 && sd(y) > 0) cor(round(x, 12), round(y, 12), method = 'spearman') else NA_real_)
      }))
    }))
  }))
}

available_mean <- function(x) {
  if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
}

analyze_study <- function(study) {
  readers <- study$readers
  passages <- study$passages
  ratings <- study$ratings
  reader_row <- match(ratings$reader_id, readers$reader_id)
  passage_row <- match(ratings$passage_id, passages$passage_id)
  stopifnot(
    !anyDuplicated(readers$reader_id), !anyDuplicated(passages$passage_id),
    !anyNA(reader_row), !anyNA(passage_row),
    !anyDuplicated(ratings[c('reader_id', 'passage_id')]),
    all(readers$language[reader_row] == passages$language[passage_row])
  )

  source <- passages$actual_source[passage_row]
  for (group in c('human', 'qwen')) {
    rows <- source == group
    values <- split(ratings$llm_style[rows], ratings$reader_id[rows])
    readers[[paste0(group, '_style_mean')]] <- vapply(values, available_mean, numeric(1))[readers$reader_id]
  }
  readers$source_gap <- readers$qwen_style_mean - readers$human_style_mean
  readers$overall_style_mean <- (readers$qwen_style_mean + readers$human_style_mean) / 2
  paired <- readers[!is.na(readers$source_gap), ]
  no_label <- ratings[readers$assigned_label[reader_row] == 'no_label', ]
  for (item in c('llm_style', features)) {
    values <- split(no_label[[item]], no_label$passage_id)
    passages[[paste0(item, '_mean')]] <- vapply(values, available_mean, numeric(1))[passages$passage_id]
  }

  languages <- c('English', 'Chinese')
  label_tests <- setNames(lapply(languages, function(lang) {
    run_rq2(paired[paired$language == lang, ])
  }), languages)
  combine <- function(field) {
    do.call(rbind, lapply(languages, function(lang) {
      cbind(language = lang, label_tests[[lang]][[field]])
    }))
  }
  omnibus <- combine('omnibus')
  omnibus$p_holm <- ave(omnibus$p_raw, omnibus$family, FUN = function(p) p.adjust(p, method = 'holm'))
  contrasts <- combine('contrast')
  contrasts$p_holm <- p.adjust(contrasts$p_raw, method = 'holm')

  list(
    paired = paired,
    source_tests = run_rq1a(paired[paired$assigned_label == 'no_label', ]),
    correlations = spearman_summary(passages, features),
    label_tests = omnibus,
    label_contrasts = contrasts
  )
}

mean_interval <- function(x) {
  x <- x[is.finite(x)]
  n <- length(x)
  margin <- qt(0.975, n - 1) * sd(x) / sqrt(n)
  c(mean = mean(x), lower = mean(x) - margin, upper = mean(x) + margin)
}
