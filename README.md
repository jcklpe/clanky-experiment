# Clankiness Across Languages

Do readers notice the same clues in English and Chinese when writing sounds like it came from an LLM? This project shows one way to design and analyze that study. It compares passage source, the authorship label readers see, and four qualities readers might notice in the writing.

The [full report](https://jcklpe.github.io/clanky-experiment/) shows the original results, calculated from instructor-generated synthetic data for a course exercise. The repository includes the [rendered HTML](docs/index.html), which can be viewed without the input CSVs. A study with real readers would be needed to answer the research questions.

## Reproduce the report

The environment is pinned to R 4.6.1, Quarto 1.10.18, and the R package versions in `renv.lock`. Rebuilding the original results requires the instructor-supplied CSVs for readers, passages, ratings, and sessions. These inputs are withheld. If you have authorized access to them, place them in `data/raw/` before rendering.

```sh
Rscript -e 'renv::restore(prompt = FALSE)'
quarto render analysis.qmd
Rscript tests/check-rq1a.R
Rscript tests/check-full-analysis.R
python3 tests/check-correlations.py
```

Open `_output/analysis.html`. Rendering also writes recalculated tables under `data/derived/`.

## Run the simulation example

The optional example generates independent ratings from a fixed seed. Those ratings and the resulting estimates will differ from the original synthetic data and findings. Use it to try the workflow with inputs you can generate yourself.

```sh
Rscript -e 'renv::restore(prompt = FALSE)'
quarto render examples/simulation.qmd
Rscript tests/check-analysis.R
```

Open `_output/examples/simulation.html`. The example's estimates describe its own generated dataset.

## Files

| File | Purpose |
| --- | --- |
| `docs/index.html` | Full rendered report for GitHub Pages |
| `analysis.qmd` | Original report, including study design, analysis code, figures, and findings |
| `examples/simulation.qmd`, `R/simulate.R`, `R/analysis.R` | Separate simulation walkthrough, data generator, and analysis helpers |
| `R/source-qmd-chunk.R`, `R/prepare.R`, `R/rq1a.R` | Entry points to the original code in the report |
| `tests/` | Numerical checks for the main report and simulation |
| `_quarto.yml` | Report rendering settings |
| `renv.lock`, `.Rprofile`, `renv/` | R package versions and project activation |

## Credits

The report links the published work that informed the survey items and label conditions. Aslan French developed the study questions and design. An LLM agent wrote and ran the initial R code, including the planned hypothesis tests, and helped check the results, make figures, and revise the report.

## Licenses

The project code is [AGPL-3.0-only](LICENSES/AGPL-3.0-only.txt). Aslan French's report prose and original figures are [CC BY 4.0](LICENSES/CC-BY-4.0.txt). In the Quarto files, the code license covers executable chunks and the content license covers the authored prose and figures. The [renv bootstrap](renv/activate.R) retains its [MIT license](LICENSES/renv-MIT.txt). These licenses cover the specified works. The instructor-provided data are separate.
