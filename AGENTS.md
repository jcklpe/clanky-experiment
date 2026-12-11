# Project instructions
Start with [README.md](README.md) for the project layout, pinned environment, and commands for reproducing the analysis.

## Report and inputs
- Edit [analysis.qmd](analysis.qmd) for changes to the original analysis or report. Build it with `quarto render analysis.qmd` from the repository root, then use the verified `_output/analysis.html` to update [the GitHub Pages copy](docs/index.html).
- Keep the instructor-supplied CSVs and codebook in the ignored `data/raw/` directory. Obtain the instructor's permission before sharing those files.
- Describe the original input as instructor-generated synthetic data. The [independent simulation](examples/simulation.qmd) uses a separate dataset and produces different estimates.

## Validation
- For changes anyone can check in a public clone, run `quarto render examples/simulation.qmd` and `Rscript tests/check-analysis.R`.
- When the original CSVs are available, render the original report and run `Rscript tests/check-rq1a.R`, `Rscript tests/check-full-analysis.R`, and `python3 tests/check-correlations.py`.

## Collaboration
Get explicit approval before pushing or publishing. See [Project Workflows](https://github.com/jcklpe/project-workflows) for optional guidance on scoped changes and review.
