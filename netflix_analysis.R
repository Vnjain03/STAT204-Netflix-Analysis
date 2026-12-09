# STAT 204: What Have We Been Watching on Netflix?
# run: source("netflix_analysis.R", echo = TRUE)

library(dplyr)
library(ggplot2)

# the report refers to figures.
# this is for creating it when needed so a fresh clone does not depend on existing outputs
dir.create("figures", showWarnings = FALSE)

# import data
tuesdata <- tidytuesdayR::tt_load("2025-07-29")
movies <- tuesdata$movies
shows <- tuesdata$shows

dim(movies)
dim(shows)
colSums(is.na(movies))
colSums(is.na(shows))

# combine datasets
movies$content_type <- "Movie"
shows$content_type <- "TV show"
netflix <- rbind(movies, shows)
netflix$content_type <- factor(netflix$content_type)
netflix$available_globally <- factor(netflix$available_globally)
netflix$report <- factor(netflix$report)

# keeping the rows with a recorded outcome for analyses that use views.
# missing global availability is not a reason to remove a row from ANOVA
# or the release-timing model because those models do not use it
netflix_clean <- netflix %>%
  filter(!is.na(views))

# the log transformation reduces the influence of extremely large views
# adding 1 is a well-defined convention if zero views were ever present
netflix_clean$log_views <- log(netflix_clean$views + 1)

# only the global-availability boxplot and main regression require this
# predictor to be observed. Keep a separate model specific data object
netflix_global <- netflix_clean %>%
  filter(!is.na(available_globally))

# Checking counts after BOTH filters. In these files, every row with a missing
# availability value also has missing views so the second filter removes 0
nrow(netflix)          # 63,924 before cleaning
nrow(netflix_clean)    # 63,900 with recorded views
nrow(netflix_global)   # 63,900 with recorded views and availability
sum(is.na(netflix_clean$available_globally))  # 0


# counting repeated title names because the same title may appear in
# multiple reporting periods, this flags possible non-independent rows also
# identical names do not always mean identical productions
repeated_titles <- netflix_clean %>%
  filter(!is.na(title)) %>%
  count(content_type, title) %>%
  filter(n > 1)

nrow(repeated_titles)
head(repeated_titles)


# using short period labels so the time-series plots remain readable
# H1 = January-June, H2 = July-December
netflix_clean$report_short <- factor(
  netflix_clean$report,
  levels = c("2023Jul-Dec", "2024Jan-Jun", "2024Jul-Dec", "2025Jan-Jun"),
  labels = c("2023 H2", "2024 H1", "2024 H2", "2025 H1")
)


summary(netflix_clean$views)
summary(netflix_clean$hours_viewed)


# The engagement data have a large concentration at 100,000 views
# counting these rows before deciding how to interpret the histogram/model
minimum_views_check <- netflix_clean %>%
  group_by(content_type) %>%
  summarise(
    rows_at_100000 = sum(views == 100000),
    percent_at_100000 = 100 * mean(views == 100000)
  )

print(minimum_views_check)



# release dates are missing for many titles, knowing that before
# interpreting any trend among titles with observed release dates
missing_dates <- data.frame(
  content_type = c("Movie", "TV show"),
  percent_missing = c(
    100 * mean(is.na(movies$release_date)),
    100 * mean(is.na(shows$release_date))
  )
)
print(missing_dates)

# figure 1
plot_missing <- ggplot(missing_dates,
                       aes(x = content_type, y = percent_missing)) +
  geom_col() +
  labs(
  title = "Many Netflix release dates are missing",
  x = "Content type",
  y = "Missing release dates (%)",
  caption = "Figure 1. Percentage of missing release dates for movies and TV shows.") +
  theme_minimal()
print(plot_missing)
ggsave("figures/netflix_01_missing_dates.png", plot = plot_missing, width = 10, height = 5)

# figure 2
plot_distribution <- ggplot(netflix_clean, aes(x = log_views)) +
  geom_histogram(bins = 30) +
  facet_wrap(~ content_type) +
  labs(
  title = "Distribution of Netflix estimated views",
  x = "Log(estimated views + 1)",
  y = "Number of title-report rows",
  caption = "Figure 2. Distribution of log-transformed estimated views 
  for movies and TV shows.") +
  theme_minimal()
print(plot_distribution)
ggsave("figures/netflix_02_distribution.png", plot = plot_distribution, width = 10, height = 5)

# figure 3
plot_availability <- ggplot(netflix_global,
                            aes(x = available_globally, y = log_views)) +
  geom_boxplot() +
  facet_wrap(~ content_type) +
  labs(
  title = "Netflix estimated views by global availability",
  x = "Available globally",
  y = "Log(estimated views + 1)",
  caption = "Figure 3. Estimated views by global availability and content type.") +
  theme_minimal()
print(plot_availability)
ggsave("figures/netflix_03_availability.png", plot = plot_availability, width = 10, height = 5)

# figure 4
period_summary <- netflix_clean %>%
  group_by(report_short, content_type) %>%
  summarise(median_views = median(views), .groups = "drop")
print(period_summary)

plot_periods <- ggplot(period_summary,
                       aes(x = report_short, y = median_views / 1000000,
                           color = content_type, group = content_type)) +
  geom_point(size = 3) +
  geom_line() +
  labs(
  title = "Median estimated Netflix views over time",
  x = "Reporting period",
  y = "Median estimated views (millions)",
  color = "Content type",
  caption = "Figure 4. Median estimated views for movies 
  and TV shows across reporting periods.") +
  theme_minimal()
print(plot_periods)
ggsave("figures/netflix_04_periods.png", plot = plot_periods, width = 10, height = 5)

# figure 5: using a common reporting window and observed release dates
# so the scatterplot does not mix different exposure windows, also this is
# still a selected sample, missing dates may not be random
release_data <- netflix_clean %>%
  filter(report == "2025Jan-Jun", !is.na(release_date))

# the separate release-date model uses far fewer rows due to missing dates
nrow(release_data)


plot_release <- ggplot(release_data,
                       aes(x = release_date, y = log_views)) +
  geom_point(alpha = 0.05, size = 0.7) +
  geom_smooth(method = "lm", se = FALSE) +
  facet_wrap(~ content_type) +
  labs(
  title = "Release date vs. views (2025 H1)",
  x = "Release date",
  y = "Log(estimated views + 1)",
  caption = "Figure 5. Relationship between release date and 
  log-transformed estimated views for titles with known release dates
   in 2025 H1.") +
  theme_minimal()

print(plot_release)

ggsave("figures/netflix_05_release_dates.png",
       plot = plot_release,
       width = 10, height = 5)


# expressing release timing as years before the END of the 2025 H1 window
# this would let a linear regression coefficient describe a one year age change
release_data$years_since_release <- as.numeric(
  as.Date("2025-06-30") - release_data$release_date
) / 365.25

# adjusting release date association for movie versus TV show, this is
# descriptive but not evidence that title age itself causes lower views
release_model <- lm(
  log_views ~ years_since_release + content_type,
  data = release_data
)

summary(release_model)
confint(release_model)

plot(release_model, which = 1)
plot(release_model, which = 2)



# Two-way ANOVA: compare mean log-views by type and reporting period
# including an interaction to test whether the movie-show gap changes across
# periods. Global availability is not required for this model

anova_model <- aov(log_views ~ content_type * report, data = netflix_clean)
summary(anova_model)

# comparing mean log-views across reporting periods

mean_summary <- netflix_clean %>%
  group_by(report_short, content_type) %>%
  summarise(
    mean_log_views = mean(log_views),
    .groups = "drop"
  )

print(mean_summary)

plot_anova <- ggplot(mean_summary,
                     aes(x = report_short,
                         y = mean_log_views,
                         color = content_type,
                         group = content_type)) +
  geom_point(size = 3) +
  geom_line() +
  labs(
  title = "Mean log-views by content type and report",
  x = "Reporting period",
  y = "Mean log(estimated views + 1)",
  color = "Content type",
  caption = "Figure 6. Mean log-transformed estimated views for 
  movies and TV shows across reporting periods.") +
  theme_minimal()

print(plot_anova)

ggsave("figures/netflix_06_anova_means.png",
       plot = plot_anova,
       width = 10, height = 5)


# Multiple linear regression: for assessing the global-availability association
# while comparing titles of the same content type and reporting period,
# here we do need to keep only observed global-availability values
regression_model <- lm(
  log_views ~ available_globally + content_type + report,
  data = netflix_global
)

summary(regression_model)
confint(regression_model)


# because the response is log(views + 1), exp(beta) - 1 converts
# the categorical coefficient into a proportional contrast in views + 1
percent_changes <- 100 * (
  exp(coef(regression_model)[-1]) - 1
)

print(percent_changes)


percent_confidence_intervals <- 100 * (
  exp(confint(regression_model)[-1, ]) - 1
)

print(percent_confidence_intervals)


# sensitivity analysis: checking whether the association changes when
# the 100,000 view concentration is excluded, this is a different subset,
# not a correction that should automatically replace the main model
regression_above_floor <- lm(
  log_views ~ available_globally + content_type 
  + report,
  data = filter(netflix_global, views > 100000)
)

summary(regression_above_floor)

#comparing coefficients
coef(regression_model)
coef(regression_above_floor)


# residual and Q-Q plots assess model assumptions, repeated titles can
# violate the independence and they are not fixed by log transformation alone
plot(regression_model, which = 1) # Residuals vs Fitted
plot(regression_model, which = 2) # Normal Q-Q
plot(regression_model, which = 3) # Scale-Location
plot(regression_model, which = 5) # Residuals vs Leverage



# saving two diagnostic figures for the report appendix
# removing the automatic long model subtitle keep labels readable
png("figures/diagnostic_residuals.png", width = 1600, height = 850, res = 150)
plot(regression_model, which = 1, sub.caption = "")
dev.off()

png("figures/diagnostic_qq.png", width = 1600, height = 850, res = 150)
plot(regression_model, which = 2, sub.caption = "")
dev.off()
