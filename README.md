# What Have We Been Watching on Netflix?

**STAT 204 — Introduction to Statistical Data Analysis**  
**Project by:** Vanshika Jain

## About the project

For this project, I used Netflix engagement data from the July 29, 2025 TidyTuesday dataset. I wanted to understand how viewing performance differs between movies and TV shows, whether globally available titles receive more views, and whether newer releases tend to perform better than older ones.

The data comes from Netflix's engagement reports and covers July 2023 through June 2025. It has two files: `movies.csv` (36,121 rows) and `shows.csv` (27,803 rows), with eight variables in each. The variables include title, reporting period, release date, global availability, hours viewed, runtime, and estimated views, along with the source file name. A title can appear in more than one reporting period, so the rows do not necessarily represent unique titles.

**Dataset:** https://github.com/rfordatascience/tidytuesday/blob/main/data/2025/2025-07-29/readme.md

## Questions I explored

1. Do newer Netflix releases generally receive more views than older ones?
2. Is viewing performance different for globally available and regionally restricted titles?
3. How do movies and TV shows compare across reporting periods?

## What I did in R

I started by combining the movie and TV-show datasets and checking missing values. I then looked at the distribution of estimated views, compared groups using plots, and used a log transformation because the viewing numbers are highly skewed.

I used a two-way ANOVA to compare content types across reporting periods and linear regression to examine global availability, content type, and reporting period together. I also fitted a separate regression for release timing using records with known release dates from the first half of 2025. To check the models, I looked at residual and Q-Q plots, counted repeated title names, and compared the main regression with a model excluding rows with exactly 100,000 estimated views.

## How to run the code

Open this project folder in Positron. If the packages are not installed, run this once in the **R Console**:

```r
install.packages(c("tidytuesdayR", "dplyr", "ggplot2"))
```

Then run:

```r
source("netflix_analysis.R", echo = TRUE)
```

Six figures are saved as PNG files in the current working directory:

| File | What it shows |
| --- | --- |
| `netflix_01_missing_dates.png` | Missing release dates for movies and TV shows |
| `netflix_02_distribution.png` | Distribution of log-transformed estimated views |
| `netflix_03_availability.png` | Estimated views by global availability |
| `netflix_04_periods.png` | Median estimated views across reporting periods |
| `netflix_05_release_dates.png` | Release date and estimated views in 2025 H1 |
| `netflix_06_anova_means.png` | Mean log-views by content type and reporting period |

The regression diagnostic plots appear in the R plotting pane. They are not automatically saved as separate files.

## Things to keep in mind

There are several limitations to this analysis. Around 81% of movie release dates and 50% of TV-show release dates are missing, so the release-date analysis only uses a subset of the data. Many rows are also concentrated at the minimum reported value of 100,000 estimated views. Some titles appear in multiple reports, which means that observations may not be fully independent. Finally, the models describe associations, not causes, and their assumptions need to be considered when interpreting p-values.
