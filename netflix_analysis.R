# STAT 204: What Have We Been Watching on Netflix?
# run: source("netflix_analysis.R", echo = TRUE)

library(dplyr)
library(ggplot2)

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

# clean data - rows with enough info kept (views and global-availability)
netflix_clean <- netflix %>%
  filter(!is.na(views), !is.na(available_globally))

netflix_clean$log_views <- log(netflix_clean$views + 1)


# if titles appear more than once
repeated_titles <- netflix_clean %>%
  filter(!is.na(title)) %>%
  count(content_type, title) %>%
  filter(n > 1)

nrow(repeated_titles)
head(repeated_titles)


# reporting periods are shortened for legible labels in the plot.
# H1 = January-June; H2 = July-December.
netflix_clean$report_short <- factor(
  netflix_clean$report,
  levels = c("2023Jul-Dec", "2024Jan-Jun", "2024Jul-Dec", "2025Jan-Jun"),
  labels = c("2023 H2", "2024 H1", "2024 H2", "2025 H1")
)


summary(netflix_clean$views)
summary(netflix_clean$hours_viewed)


minimum_views_check <- netflix_clean %>%
  group_by(content_type) %>%
  summarise(
    rows_at_100000 = sum(views == 100000),
    percent_at_100000 = 100 * mean(views == 100000)
  )

print(minimum_views_check)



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
ggsave("netflix_01_missing_dates.png", plot = plot_missing, width = 10, height = 5)

# figure 2
plot_distribution <- ggplot(netflix_clean, aes(x = log_views)) +
  geom_histogram(bins = 30) +
  facet_wrap(~ content_type) +
  labs(
  title = "Distribution of Netflix estimated views",
  x = "Log(estimated views + 1)",
  y = "Number of title-report rows",
  caption = "Figure 2. Distribution of log-transformed estimated views for movies and TV shows.") +
  theme_minimal()
print(plot_distribution)
ggsave("netflix_02_distribution.png", plot = plot_distribution, width = 10, height = 5)

# figure 3
plot_availability <- ggplot(netflix_clean,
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
ggsave("netflix_03_availability.png", plot = plot_availability, width = 10, height = 5)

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
  caption = "Figure 4. Median estimated views for movies and TV shows across reporting periods.") +
  theme_minimal()
print(plot_periods)
ggsave("netflix_04_periods.png", plot = plot_periods, width = 10, height = 5)

# figure 5
# only titles with known release dates are included in this plot
release_data <- netflix_clean %>%
  filter(report == "2025Jan-Jun", !is.na(release_date))


plot_release <- ggplot(release_data,
                       aes(x = release_date, y = log_views)) +
  geom_point(alpha = 0.05, size = 0.7) +
  geom_smooth(method = "lm", se = FALSE) +
  facet_wrap(~ content_type) +
  labs(
  title = "Release date vs. views (2025 H1)",
  x = "Release date",
  y = "Log(estimated views + 1)",
  caption = "Figure 5. Relationship between release date and log-transformed estimated views for titles with known release dates in 2025 H1.") +
  theme_minimal()

print(plot_release)

ggsave("netflix_05_release_dates.png",
       plot = plot_release,
       width = 10, height = 5)


# years since release for the 2025 H1 report
release_data$years_since_release <- as.numeric(
  as.Date("2025-06-30") - release_data$release_date
) / 365.25

#linear regression
release_model <- lm(
  log_views ~ years_since_release + content_type,
  data = release_data
)

summary(release_model)
confint(release_model)

plot(release_model, which = 1)
plot(release_model, which = 2)



# Two-way ANOVA: do average log-views differ by content type and period?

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
  caption = "Figure 6. Mean log-transformed estimated views for movies and TV shows across reporting periods.") +
  theme_minimal()

print(plot_anova)

ggsave("netflix_06_anova_means.png",
       plot = plot_anova,
       width = 10, height = 5)


#multiple linear regression
regression_model <- lm(
  log_views ~ available_globally + content_type + report,
  data = netflix_clean
)

summary(regression_model)
confint(regression_model)


percent_changes <- 100 * (
  exp(coef(regression_model)[-1]) - 1
)

print(percent_changes)


percent_confidence_intervals <- 100 * (
  exp(confint(regression_model)[-1, ]) - 1
)

print(percent_confidence_intervals)


#sensitivity analysis
regression_above_floor <- lm(
  log_views ~ available_globally + content_type + report,
  data = filter(netflix_clean, views > 100000)
)

summary(regression_above_floor)

#compare coefficients
coef(regression_model)
coef(regression_above_floor)


#model diagnostics
plot(regression_model, which = 1) # Residuals vs Fitted
plot(regression_model, which = 2) # Normal Q-Q
plot(regression_model, which = 3) # Scale-Location
plot(regression_model, which = 5) # Residuals vs Leverage







