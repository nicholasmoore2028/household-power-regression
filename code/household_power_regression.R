# Predicting Daily Household Electricity Demand: EDA + Linear Regression
# Authors: Nick Moore and Cody Conrad
#
# Data: UCI Individual Household Electric Power Consumption
#   https://archive.ics.uci.edu/dataset/235/individual+household+electric+power+consumption
#   Download and save "household_power_consumption.txt" in data/

library(tidyverse)
library(lubridate)
library(naniar)
library(lmtest)

# ---- Load data ----
power <- read_delim("data/household_power_consumption.txt", delim = ";",
                    na = c("?", ""), show_col_types = FALSE)
dim(power)   # 2,075,259 one-minute readings, 9 columns
summary(select(power, -Date, -Time))

# ---- Cleaning ----
power <- power %>% mutate(datetime = dmy_hms(paste(Date, Time)))
range(power$datetime)
sum(duplicated(power$datetime))   # 0 duplicates
miss_var_summary(power)           # about 1.25% missing in every measurement column
gg_miss_var(power, show_pct = TRUE) +
  labs(title = "About 1.25% of readings are missing in every measurement column")

# One row per day: minutes recorded and daily kWh (average kW x 24 hours)
daily <- power %>%
  group_by(date = as_date(datetime)) %>%
  summarize(daily_minutes_recorded = sum(!is.na(Global_active_power)),
            kwh = mean(Global_active_power, na.rm = TRUE) * 24)

# Predictors: previous day's kWh, season, weekend; flag complete days (90%+ of minutes)
daily <- daily %>%
  arrange(date) %>%
  mutate(complete      = daily_minutes_recorded >= 1296,
         prev_day_kwh  = lag(kwh),
         prev_complete = lag(complete, default = FALSE),
         season = case_when(month(date) %in% c(12, 1, 2) ~ "Winter",
                            month(date) %in% 3:5        ~ "Spring",
                            month(date) %in% 6:8        ~ "Summer",
                            TRUE                        ~ "Fall"),
         weekend = if_else(wday(date, week_start = 1) %in% 6:7, "Yes", "No"))

daily_clean <- daily %>% filter(complete, prev_complete)
nrow(daily) - nrow(daily_clean)   # 32 days removed
nrow(daily_clean)                 # 1,410 days analyzed

# ---- Exploratory data analysis ----
daily_clean %>% summarize(mean = mean(kwh), median = median(kwh), sd = sd(kwh),
                          min = min(kwh), max = max(kwh))

daily_clean %>%
  mutate(season = factor(season, levels = c("Winter", "Spring", "Summer", "Fall"))) %>%
  ggplot(aes(x = season, y = kwh, fill = season)) +
  geom_boxplot(show.legend = FALSE) +
  labs(title = "Winter days use the most electricity, summer days the least",
       x = "Season", y = "Daily energy use (kWh)")

daily_clean %>% group_by(season) %>%
  summarize(mean = mean(kwh), median = median(kwh), sd = sd(kwh),
            min = min(kwh), max = max(kwh))

# Outlier check: mean and median with vs. without outlier days
daily_clean %>%
  group_by(season) %>%
  mutate(outlier = kwh > quantile(kwh, 0.75) + 1.5 * IQR(kwh) |
                   kwh < quantile(kwh, 0.25) - 1.5 * IQR(kwh)) %>%
  ungroup() %>%
  summarize(mean_with = mean(kwh), median_with = median(kwh),
            mean_without = mean(kwh[!outlier]), median_without = median(kwh[!outlier]))

daily_clean %>%
  mutate(month = floor_date(date, "month")) %>%
  group_by(month) %>%
  summarize(avg_kwh = mean(kwh), season = first(season)) %>%
  mutate(season = factor(season, levels = c("Winter", "Spring", "Summer", "Fall"))) %>%
  ggplot(aes(x = month, y = avg_kwh)) +
  geom_line(color = "gray50") +
  geom_point(aes(color = season), size = 2.5) +
  labs(title = "Electricity use peaks every winter and drops every summer",
       x = "Month (Dec 2006 - Nov 2010)", y = "Average daily energy use (kWh)", color = "Season")

ggplot(daily_clean, aes(x = prev_day_kwh, y = kwh)) +
  geom_point(alpha = 0.4, color = "blue") +
  geom_smooth(method = "lm", se = FALSE, color = "red") +
  labs(title = "High-usage days tend to follow high-usage days",
       x = "Previous day's energy use (kWh)", y = "Today's energy use (kWh)")

cor(daily_clean$kwh, daily_clean$prev_day_kwh)                                # 0.61
cor(power$Global_active_power, power$Global_intensity, use = "complete.obs") # 0.999, excluded

# ---- Regression models ----
simple_model <- lm(kwh ~ prev_day_kwh, data = daily_clean)
summary(simple_model)

multiple_model <- lm(kwh ~ prev_day_kwh + season + weekend, data = daily_clean)
summary(multiple_model)

par(mfrow = c(2, 2)); plot(multiple_model); par(mfrow = c(1, 1))
dwtest(multiple_model)   # no significant autocorrelation

daily_clean$predicted_kwh <- predict(multiple_model)
ggplot(daily_clean, aes(x = kwh, y = predicted_kwh)) +
  geom_point(alpha = 0.4, color = "blue") +
  geom_abline(intercept = 0, slope = 1, color = "red", linewidth = 1) +
  labs(title = "Actual vs. Predicted Daily Electricity Consumption",
       x = "Actual Daily Electricity Use (kWh)", y = "Predicted Daily Electricity Use (kWh)") +
  theme_minimal()

# ---- Out-of-sample test: chronological 80/20 split ----
split_point <- floor(0.80 * nrow(daily_clean))
train_data  <- daily_clean[1:split_point, ]
test_data   <- daily_clean[(split_point + 1):nrow(daily_clean), ]

simple_model_test   <- lm(kwh ~ prev_day_kwh, data = train_data)
multiple_model_test <- lm(kwh ~ prev_day_kwh + season + weekend, data = train_data)

simple_rmse   <- sqrt(mean((test_data$kwh - predict(simple_model_test,   test_data))^2))
multiple_rmse <- sqrt(mean((test_data$kwh - predict(multiple_model_test, test_data))^2))
simple_rmse     # 6.19 kWh
multiple_rmse   # 5.96 kWh
