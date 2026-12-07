# Predicting Daily Household Electricity Demand (EDA + Linear Regression)

**Nick Moore & Cody Conrad** · MS Business Analytics, University of Houston (C.T. Bauer College of Business) · BZAN 6351 Project 1 · R

![Electricity use is strongly seasonal](images/slide-3.png)

## 1. Problem Statement
Utilities must forecast daily electricity demand to plan power supply and set pricing. **What drives a household's daily electricity use, and can linear regression predict it accurately enough to help with that planning?**

## 2. Data
- **Source:** [UCI Individual Household Electric Power Consumption](https://archive.ics.uci.edu/dataset/235/individual+household+electric+power+consumption) (Hebrail & Berard, 2006), file `household_power_consumption.txt`
- **Description:** **2,075,259 one-minute readings** from one household in Sceaux, France, December 2006 to November 2010. Nine columns: date, time, global active and reactive power, voltage, current intensity, and three sub-meters.

## 3. Data Mining Operations
**Data wrangling**
- Combined date and time into a timestamp; confirmed **0 duplicate timestamps**.
- About **1.25%** of readings were missing in every measurement column (checked with `naniar`).
- **Aggregated minute readings into daily kWh** (average kW × 24 hours): 1,442 days.
- Kept only days with 90%+ of minutes recorded (and a complete previous day): removed 32 days, leaving **1,410 days**.
- Engineered predictors: **previous day's kWh** (lag), **season**, and **weekend**.
- Kept the 52 outlier days (about 4%) because they reflect real behavior; removing them changed the mean by only 0.4 kWh.
- Excluded `Global_intensity`, which has a 0.999 correlation with power and so carries the same information.

**Modeling**
1. **Simple linear regression:** today's kWh ~ previous day's kWh.
2. **Multiple linear regression:** + season + weekend.
3. Checked residual diagnostics and ran a **Durbin-Watson test** (DW = 2.00, p = 0.46: no significant autocorrelation).
4. Evaluated out-of-sample with a **chronological 80/20 split** (train on earlier days, test on later days) to mimic real forecasting.

**Why this algorithm:** linear regression is transparent, so planners can see exactly how much each factor adds to demand, and it provides a clear baseline before moving to more complex time-series models.

**Libraries:** `tidyverse`, `lubridate`, `naniar`, `lmtest`

## 4. Model Outputs
![Yesterday's usage helps predict today's](images/slide-4.png)

![Model results](images/slide-5.png)

| Model | Key coefficients | Fit | Test RMSE |
|---|---|---|---|
| Simple | Previous-day kWh: β = 0.606 | R² = 37.0% | 6.19 kWh |
| **Multiple** | Previous-day kWh: 0.380 · Summer: −6.11 · Winter: +3.97 · Weekend: +4.00 (all p < .001) | **Adj. R² = 47.8%** | **5.96 kWh** |

**Insights**
- **Recent usage matters:** yesterday's consumption correlates with today's at r = 0.61.
- **Season matters:** the winter median (about 33 kWh/day) is nearly double the summer median (about 18 kWh/day).
- **Weekends matter:** weekend usage is about 4 kWh higher.

**Recommendations**
1. Include lagged usage in short-term forecasts.
2. Include seasonal and weekend effects in planning.
3. Expand the model with weather, temperature, holidays, and additional lags.

## 5. Limitations
- **A single household**, so results may not generalize to other homes or regions.
- **No weather or temperature data**, likely the biggest missing driver of seasonal demand.
- **Older data (2006-2010).**
- The model **underpredicts extreme high-usage days**, so it is more reliable for typical demand than for peak demand.
- About half the day-to-day variation (adjusted R² = 47.8%) remains unexplained.

## 6. Was the Problem Solved?
**Partially.** The multiple regression explains about 48% of daily variation and predicts typical daily demand within about 6 kWh, and it clearly identifies the drivers: recent usage, season and weekends. That is useful for routine planning, but it is not yet reliable for peak days, which matter most for supply planning. Adding weather data is the clear next step.

## Team
This was a two-person group project by **Nick Moore** and **Cody Conrad**.

## Files
| Path | Contents |
|---|---|
| [`code/household_power_regression.R`](code/household_power_regression.R) | Full analysis script |
| [`report/household-power-report.pdf`](report/household-power-report.pdf) | Knitted R Markdown report |
| [`slides/household-power-slides.pdf`](slides/household-power-slides.pdf) | Presentation slides |

**To run:** download `household_power_consumption.txt` from the UCI link above into a `data/` folder, then run the script in R.

---
[← Back to portfolio](https://nicholasmoore2028.github.io)
