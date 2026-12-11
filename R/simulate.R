simulate_study <- function(seed = 391L, readers_per_cell = 60L) {
  stopifnot(length(readers_per_cell) == 1L, is.finite(readers_per_cell),
            readers_per_cell == trunc(readers_per_cell), readers_per_cell >= 12L)
  set.seed(seed)
  languages <- c('English', 'Chinese')
  labels <- c('no_label', 'told_human', 'told_llm')
  sources <- c('human', 'qwen')
  topics <- seq_len(18L)

  readers <- expand.grid(
    replicate = seq_len(readers_per_cell), assigned_label = labels,
    language = languages, stringsAsFactors = FALSE
  )
  readers$reader_id <- sprintf('reader%04d', seq_len(nrow(readers)))
  readers$replicate <- NULL
  reader_tendency <- rnorm(nrow(readers), sd = 0.40)

  passages <- expand.grid(
    topic = topics, actual_source = sources, language = languages,
    stringsAsFactors = FALSE
  )
  passages$passage_id <- sprintf('passage%03d', seq_len(nrow(passages)))
  index <- array(seq_len(nrow(passages)), dim = lengths(list(topics, sources, languages)),
                 dimnames = list(as.character(topics), sources, languages))
  qwen <- as.integer(passages$actual_source == 'qwen')
  cue_names <- c('generality', 'template_like', 'vividness', 'personal_experience')
  cues <- cbind(
    generality = 3 + 0.3 * qwen + rnorm(nrow(passages), sd = 0.48),
    template_like = 3 + 0.4 * qwen + rnorm(nrow(passages), sd = 0.48),
    vividness = 3 - 0.2 * qwen + rnorm(nrow(passages), sd = 0.48),
    personal_experience = 3 - 0.2 * qwen + rnorm(nrow(passages), sd = 0.48)
  )
  style <- 2.8 + 0.35 * qwen + drop((cues - 3) %*% c(0.25, 0.30, -0.22, -0.12)) +
    rnorm(nrow(passages), sd = 0.18)
  label_effect <- rbind(no_label = c(human = 0, qwen = 0),
                        told_human = c(human = -0.12, qwen = -0.18),
                        told_llm = c(human = 0.40, qwen = 0.18))
  to_rating <- function(x) as.integer(pmax(1, pmin(5, round(x))))

  ratings <- do.call(rbind, lapply(seq_len(nrow(readers)), function(i) {
    reader <- readers[i, ]
    selected <- sample(topics, size = 12L)
    rows <- sample(c(index[as.character(selected[1:6]), 'human', reader$language],
                     index[as.character(selected[7:12]), 'qwen', reader$language]))
    shift <- label_effect[reader$assigned_label, passages$actual_source[rows]]
    scores <- data.frame(
      reader_id = reader$reader_id, passage_id = passages$passage_id[rows],
      llm_style = to_rating(style[rows] + shift + reader_tendency[i] + rnorm(12L, sd = 0.72))
    )
    for (cue in cue_names) {
      scores[[cue]] <- to_rating(cues[rows, cue] + rnorm(12L, sd = 0.74))
    }
    scores
  }))

  for (item in c('llm_style', cue_names)) {
    ratings[[item]][runif(nrow(ratings)) < 0.05] <- NA_integer_
  }

  list(readers = readers, passages = passages, ratings = ratings)
}
