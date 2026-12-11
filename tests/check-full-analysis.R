# Validate the Quarto RQ2 implementation using invented data, then check saved results with independent formulas.
source('R/source-qmd-chunk.R')
source_qmd_chunk('rq2-functions')
near <- function(x, y) stopifnot(isTRUE(all.equal(unname(x), unname(y), tolerance = 1e-9)))
toy <- data.frame(reader_id = 1:18, assigned_label = rep(c('no_label', 'told_human', 'told_llm'), each = 6),
                  source_gap = c(-.3, .2, .5, .7, .8, 1.1, -.4, -.1, .2, .5, .6, .9, -.7, -.5, -.2, .1, .4, .8),
                  overall_style_mean = 2.5 + sin(1:18)/3 + rep(c(0, -.2, .3), each = 6))
out <- run_rq2(toy)
long <- rbind(transform(toy, source = 'human', style = overall_style_mean-source_gap/2),
              transform(toy, source = 'qwen', style = overall_style_mean+source_gap/2))
long$reader_id <- factor(long$reader_id)
long$source <- factor(long$source)
long$assigned_label <- factor(long$assigned_label)
a <- summary(aov(style ~ source*assigned_label + Error(reader_id/source), long))
near(out$omnibus$F[1], a[['Error: reader_id']][[1]][1,'F value'])
near(out$omnibus$F[2], a[['Error: reader_id:source']][[1]][2,'F value'])

readers <- read.csv('data/derived/reader_summary.csv')
readers <- readers[readers$paired_source_available, ]
reported <- read.csv('data/derived/rq2_omnibus.csv')
contrasts <- read.csv('data/derived/rq2_planned_contrasts.csv')
for (lang in c('English', 'Chinese')) {
  d <- readers[readers$language == lang, ]
  for (v in c('overall_style_mean', 'source_gap')) {
    groups <- split(d[[v]], d$assigned_label)
    means <- sapply(groups, mean); sizes <- lengths(groups)
    ss_between <- sum(sizes*(means-mean(d[[v]]))^2)
    ss_within <- sum(sapply(groups, function(x) sum((x-mean(x))^2)))
    df2 <- nrow(d)-length(groups)
    f <- (ss_between/2)/(ss_within/df2)
    p <- (df2/(df2+2*f))^(df2/2) # Closed-form F upper tail when df1 is 2.
    row <- reported[reported$language == lang & reported$family == if(v=='source_gap') 3 else 2, ]
    near(row$F, f); near(log(row$p_raw), log(p)); near(row$partial_eta_squared, ss_between/(ss_between+ss_within))
    if(v == 'source_gap') {
      estimate <- means['told_llm']-means['no_label']
      se <- sqrt((ss_within/df2)*(1/sizes['told_llm']+1/sizes['no_label']))
      row <- contrasts[contrasts$language == lang, ]
      near(row$estimate, estimate); near(row$se, se); near(row$t, estimate/se)
      near(row$ci_low, estimate-qt(.975,df2)*se); near(row$ci_high, estimate+qt(.975,df2)*se)
      near(row$standardized_difference, estimate/sqrt(ss_within/df2))
      p_numeric <- 2*integrate(function(x) dt(x,df2), abs(estimate/se), Inf, abs.tol=1e-18, rel.tol=1e-12, subdivisions=1000)$value
      near(log(row$p_raw), log(p_numeric))
    }
  }
}
for(family in c(2,3)) {
  r <- reported[reported$family==family, ]; ord <- order(r$p_raw)
  near(r$p_holm[ord], pmin(1,cummax(r$p_raw[ord]*c(2,1))))
}
ord <- order(contrasts$p_raw)
near(contrasts$p_holm[ord],pmin(1,cummax(contrasts$p_raw[ord]*c(2,1))))
cat('PASS: mixed-ANOVA equivalence on toy data; actual RQ2 sums of squares, F tails, contrasts, intervals, effect sizes and Holm.\n')
