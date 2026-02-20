# Final report Seminar Maya Archer
# Setup
rm(list = ls())
set.seed(123)

library(dplyr)
library(ggplot2)
library(e1071)
library(partykit)    
library(gbm)

# 0) Load data

data_path <- "~/Desktop/players_21.csv"
df_raw <- read.csv(data_path, stringsAsFactors = FALSE)


# 1) Duplicate check
dup_rows <- sum(duplicated(df_raw))
cat("\nDuplicate rows:", dup_rows, "\n")

# General missing values check 
colSums(is.na(df_raw))

# Combining required columns for this research
required <- c("player_positions", "preferred_foot", "value_eur",
              "pace", "shooting", "passing", "dribbling", "defending", "physic",
              "overall", "potential", "age", "height_cm", "weight_kg",
              "international_reputation", "skill_moves", "weak_foot")


# 2) Exclude goalkeepers 

# player_positions contains one or more positions per player (e.g. "ST, LW");
# goalkeepers are explicitly labeled as "GK"

is_gk <- grepl("\\bGK\\b", df_raw$player_positions)
df <- df_raw[!is_gk, ]


# 3) Keep a small, conceptually justified variable set

core_skills <- c("pace","shooting","passing","dribbling","defending","physic")

# Create primary position (context variable)
# Take the first listed position (before comma)
df$primary_pos <- trimws(sub(",.*$", "", df$player_positions))

keep_vars <- c(
  "value_eur", "preferred_foot", "primary_pos",
  core_skills,
  "overall", "potential", "age", "height_cm", "weight_kg",
  "international_reputation", "skill_moves", "weak_foot"
)

df <- df[, keep_vars]
summary(df)

# 4) Quick histograms for key numeric variables
vars <- c("value_eur", "overall", "potential", "age",
          "pace", "shooting", "passing", "dribbling", "defending", "physic")

par(mfrow = c(3, 4))  # grid layout
for (v in vars) {
  hist(df[[v]],
       breaks = 40,
       main = v,
       xlab = "",
       col = "grey",
       border = "white")
}
par(mfrow = c(1, 1))


# Remove impossible / missing target
df <- df[!is.na(df$value_eur) & df$value_eur > 0, ] 

# Add log transformed value_eur 
df$log_value_eur <- log1p(df$value_eur)
 
# Quick histograms for key numeric variables (including log market value)
vars1 <- c("value_eur", "log_value_eur",
          "overall", "potential", "age",
          "pace", "shooting", "passing",
          "dribbling", "defending", "physic")

par(mfrow = c(3, 4))  # 11 plots -> 12 slots
for (v in vars1) {
  hist(df[[v]],
       breaks = 40,
       main = v,
       xlab = "",
       col = "grey",
       border = "white")
}
par(mfrow = c(1, 1))


# 5) Exploratory checks in final dataset (missing values, skewness, outliers)

# Missing values

colSums(is.na(df))

# Outlier rate using IQR rule (selected numerics)
iqr_outlier_rate <- function(x) {
  x <- x[is.finite(x)]
  if (length(x) < 20) return(NA_real_)
  q1 <- quantile(x, 0.25)
  q3 <- quantile(x, 0.75)
  iqr <- q3 - q1
  lower <- q1 - 1.5 * iqr
  upper <- q3 + 1.5 * iqr
  mean(x < lower | x > upper)
}

num_vars <- c(core_skills, "overall","potential","age","height_cm","weight_kg",
              "international_reputation","skill_moves","weak_foot","value_eur")
out_tbl <- data.frame(
  variable = num_vars,
  outlier_rate = sapply(num_vars, function(v) iqr_outlier_rate(df[[v]])),
  row.names = NULL
)
out_tbl <- out_tbl[order(-out_tbl$outlier_rate), ]
print(head(out_tbl, 10))

str(df)

# converting characters into factors for analysis 
df$preferred_foot <- factor(df$preferred_foot)
df$primary_pos    <- factor(df$primary_pos)


# 6) Correlation matrix (numeric variables)


corr_vars <- c(
  "value_eur", "log_value_eur",
  "overall", "potential", "age",
  "height_cm", "weight_kg",
  "pace", "shooting", "passing",
  "dribbling", "defending", "physic",
  "international_reputation", "skill_moves", "weak_foot"
)

corr_mat <- cor(df[, corr_vars], use = "pairwise.complete.obs")

# Print rounded matrix
print(round(corr_mat, 2))

# Visual correlation heatmap
corr_df <- as.data.frame(as.table(corr_mat))
names(corr_df) <- c("Var1", "Var2", "Correlation")

ggplot(corr_df, aes(Var1, Var2, fill = Correlation)) +
  geom_tile() +
  scale_fill_gradient2(low = "blue", mid = "white", high = "red", midpoint = 0) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
  labs(title = "Correlation matrix of numeric variables", x = "", y = "")



# 7) K-means clustering (archetypes) on core skills

X_clust <- df[, core_skills]

# Scale so each skill contributes equally
X_scaled <- scale(X_clust)


# K-means elbow plot


wss <- sapply(1:9, function(k) {
  set.seed(123)
  kmeans(X_scaled, centers = k, nstart = 20)$tot.withinss
})

plot(
  1:9, wss,
  type = "b",
  pch = 19,
  xlab = "Number of clusters (k)",
  ylab = "Total within-cluster sum of squares",
  main = "Elbow plot for K-means (core skills)"
)

# Choose k based on elbow and interpretability
k <- 5
set.seed(123)
km <- kmeans(X_scaled, centers = k, nstart = 30)
df$cluster <- factor(km$cluster)


# Cluster centers in original (unscaled) units for interpretation
centers_scaled <- km$centers
centers_unscaled <- sweep(centers_scaled, 2, attr(X_scaled, "scaled:scale"), `*`)
centers_unscaled <- sweep(centers_unscaled, 2, attr(X_scaled, "scaled:center"), `+`)
centers_tbl <- data.frame(cluster = factor(1:k), round(centers_unscaled, 2))
centers_tbl

# creating table
library(ggpubr)

tab_centers <- centers_tbl
names(tab_centers) <- c("Cluster", "Pace", "Shooting", "Passing", "Dribbling", "Defending", "Physic")

t1 <- ggtexttable(
  tab_centers,
  rows = NULL,
  theme = ttheme(base_size = 12)
)

print(t1)


# Interpret clusters USING position composition (context, not input)

cluster_pos <- as.data.frame(table(df$cluster, df$primary_pos))
names(cluster_pos) <- c("cluster", "primary_pos", "n")
cluster_pos <- cluster_pos %>%
  group_by(cluster) %>%
  mutate(share = n / sum(n)) %>%
  arrange(cluster, desc(share))
cluster_pos

# Compare market value by cluster
cluster_value <- df %>%
  group_by(cluster) %>%
  summarise(
    n = n(),
    mean_value = mean(value_eur),
    median_value = median(value_eur),
    mean_log_value = mean(log_value_eur),
    .groups = "drop"
  ) %>%
  arrange(desc(mean_value))

cluster_value

# creating tables
library(ggpubr)
library(dplyr)

# Prepare table for display
tab_value <- cluster_value %>%
  mutate(
    mean_value = round(mean_value, 0),
    median_value = round(median_value, 0),
    mean_log_value = round(mean_log_value, 2)
  )

# Clean column names for reporting
names(tab_value) <- c(
  "Cluster",
  "n",
  "Mean value (€)",
  "Median value (€)",
  "Mean log value"
)

# Create clean table graphic
t2 <- ggtexttable(
  tab_value,
  rows = NULL,
  theme = ttheme(base_size = 12)
)

# Display in plot pane
print(t2)


# 8) Prepare data for prediction (classification + regression)

# Classification: High vs Low value (top 20% = High)
thr <- quantile(df$value_eur, 0.80)
df$high_value <- factor(ifelse(df$value_eur >= thr, "High", "Low"))

# Train/test split (stratified-ish by sampling within class)
set.seed(123)
idx_high <- which(df$high_value == "High")
idx_low  <- which(df$high_value == "Low")

train_high <- sample(idx_high, size = floor(0.8 * length(idx_high)))
train_low  <- sample(idx_low,  size = floor(0.8 * length(idx_low)))
train_idx <- c(train_high, train_low)

train <- df[train_idx, ]
test  <- df[-train_idx, ]

# Use position in predictive models (and cluster as a compact archetype feature)
predictors <- c(core_skills, "overall","potential","age","height_cm","weight_kg",
                "international_reputation","skill_moves","weak_foot",
                "preferred_foot","primary_pos","cluster")

# Model frame
train_m <- train[, c("high_value", "log_value_eur", predictors)]
test_m  <- test[,  c("high_value", "log_value_eur", predictors)]

# One-hot encode categoricals for SVM and boosting
X_train <- model.matrix(~ . - 1 - high_value - log_value_eur, data = train_m)
X_test  <- model.matrix(~ . - 1 - high_value - log_value_eur, data = test_m)

y_train_class <- train_m$high_value
y_test_class  <- test_m$high_value
y_train_reg   <- train_m$log_value_eur
y_test_reg    <- test_m$log_value_eur

# Metrics helpers
accuracy <- function(y_true, y_pred) mean(y_true == y_pred)

f1_score <- function(y_true, y_pred, positive = "High") {
  tp <- sum(y_true == positive & y_pred == positive)
  fp <- sum(y_true != positive & y_pred == positive)
  fn <- sum(y_true == positive & y_pred != positive)
  if ((2*tp + fp + fn) == 0) return(NA_real_)
  2*tp / (2*tp + fp + fn)
}

rmse <- function(y_true, y_pred) sqrt(mean((y_true - y_pred)^2))
mae  <- function(y_true, y_pred) mean(abs(y_true - y_pred))


# 9) Conditional inference tree (CIT) — Classification

set.seed(123)
library(partykit)

cit_fit <- ctree(
  high_value ~ .,
  data = train_m[, c("high_value", predictors)],
  control = ctree_control(minsplit = 300, minbucket = 150, mincriterion = 0.99)
)


# Evaluate on the test set and plot
cit_pred <- predict(cit_fit, newdata = test_m, type = "response")
cat("\nCIT Accuracy:", round(accuracy(y_test_class, cit_pred), 3),
    "F1:", round(f1_score(y_test_class, cit_pred), 3), "\n")

plot(cit_fit, main = "Conditional inference tree (classification)")

# Simplified CIT for interpretation
cit_present <- ctree(
  high_value ~ .,
  data = train_m[, c("high_value", predictors)],
  control = ctree_control(
    mincriterion = 0.995,
    minsplit     = 800,
    minbucket    = 400,
    maxdepth     = 3
  )
)

plot(cit_present, main = "CIT (simplified for interpretation)")

# Variable importance for CIT.  
cit_importance <- varimp(cit_fit)
cit_importance


# 10) SVM - sensitivity check (C, gamma)

library(e1071)

# Scale numeric inputs for SVM
# (model.matrix already numeric; we scale columns)
scale_train <- scale(X_train)
scale_center <- attr(scale_train, "scaled:center")
scale_scale <- attr(scale_train, "scaled:scale")
X_test_scaled <- sweep(X_test, 2, scale_center, "-")
X_test_scaled <- sweep(X_test_scaled, 2, scale_scale, "/")

cost_vals  <- c(0.5, 1, 2, 5)
gamma_vals <- c(0.005, 0.01, 0.02, 0.05)

svm_results <- expand.grid(cost = cost_vals, gamma = gamma_vals)
svm_results$Accuracy <- NA
svm_results$F1 <- NA

set.seed(123)
for (i in 1:nrow(svm_results)) {
  fit <- svm(
    x = scale_train,
    y = y_train_class,
    kernel = "radial",
    cost = svm_results$cost[i],
    gamma = svm_results$gamma[i]
  )
  
  pred <- predict(fit, X_test_scaled)
  
  svm_results$Accuracy[i] <- accuracy(y_test_class, pred)
  svm_results$F1[i] <- f1_score(y_test_class, pred)
}

# Show results sorted by F1
svm_results[order(-svm_results$F1), ]

# SVM — Classification (radial)

set.seed(123)
svm_fit <- svm(x = scale_train, y = y_train_class,
               kernel = "radial", cost = 2, gamma = 0.01,
               probability = FALSE)

svm_pred <- predict(svm_fit, X_test_scaled)
cat("SVM (classification) Accuracy:", round(accuracy(y_test_class, svm_pred), 3),
    "F1:", round(f1_score(y_test_class, svm_pred), 3), "\n")


# 11) Boosting — Classification (gbm)

# gbm needs numeric 0/1 outcome
y_train_bin <- ifelse(y_train_class == "High", 1, 0)

train_gbm <- as.data.frame(X_train)
train_gbm$y <- y_train_bin
test_gbm <- as.data.frame(X_test)

set.seed(123)
gbm_fit <- gbm(
  y ~ .,
  data = train_gbm,
  distribution = "bernoulli",
  n.trees = 1500,
  interaction.depth = 3,
  shrinkage = 0.02,
  bag.fraction = 0.7,
  train.fraction = 1.0,
  verbose = FALSE
)

prob <- predict(gbm_fit, newdata = test_gbm, n.trees = 1500, type = "response")
gbm_pred <- factor(ifelse(prob >= 0.5, "High", "Low"), levels = c("Low","High"))

cat("Boosting (classification) Accuracy:", round(accuracy(y_test_class, gbm_pred), 3),
    "F1:", round(f1_score(y_test_class, gbm_pred), 3), "\n")

# Variable influence (nice for report)
infl <- summary(gbm_fit, plotit = FALSE)
infl


# Boosting — Classification (gbm) WITHOUT overall

X_train_no_overall <- X_train[, colnames(X_train) != "overall", drop = FALSE]
X_test_no_overall  <- X_test[,  colnames(X_test)  != "overall", drop = FALSE]

# gbm needs numeric 0/1 outcome
y_train_bin <- ifelse(y_train_class == "High", 1, 0)

train_gbm_no <- as.data.frame(X_train_no_overall)
train_gbm_no$y <- y_train_bin
test_gbm_no <- as.data.frame(X_test_no_overall)

set.seed(123)
gbm_fit_no_overall <- gbm(
  y ~ .,
  data = train_gbm_no,
  distribution = "bernoulli",
  n.trees = 1500,
  interaction.depth = 3,
  shrinkage = 0.02,
  bag.fraction = 0.7,
  train.fraction = 1.0,
  verbose = FALSE
)

prob_no <- predict(gbm_fit_no_overall, newdata = test_gbm_no,
                   n.trees = 1500, type = "response")

gbm_pred_no <- factor(ifelse(prob_no >= 0.5, "High", "Low"),
                      levels = c("Low","High"))

cat("Boosting (NO overall) Accuracy:", round(accuracy(y_test_class, gbm_pred_no), 3),
    "F1:", round(f1_score(y_test_class, gbm_pred_no), 3), "\n")

# Variable influence (nice for report)
infl_no <- summary(gbm_fit_no_overall, plotit = FALSE)
infl_no

# creating table
library(ggpubr)

tab3 <- data.frame(
  Model = c("Conditional inference tree (CIT)",
            "SVM (radial kernel)",
            "Gradient boosting",
            "Gradient boosting - no overall"),
  Accuracy = c(
    accuracy(y_test_class, cit_pred),
    accuracy(y_test_class, svm_pred),
    accuracy(y_test_class, gbm_pred),
    accuracy(y_test_class, gbm_pred_no)
  ),
  F1 = c(
    f1_score(y_test_class, cit_pred),
    f1_score(y_test_class, svm_pred),
    f1_score(y_test_class, gbm_pred),
    f1_score(y_test_class, gbm_pred_no)
  )
)

# Round for reporting
tab3$Accuracy <- round(tab3$Accuracy, 3)
tab3$F1 <- round(tab3$F1, 3)


# Make the table graphic
t3 <- ggtexttable(tab3, rows = NULL, theme = ttheme(base_size = 12)) %>%
  tab_add_title("Table 3. Classification performance on test set")

print(t3)



# 12) Regression models (predict log market value)


# 12.1 Conditional inference tree (CIT) regression

cit_reg <- ctree(
  log_value_eur ~ .,
  data = train_m[, c("log_value_eur", predictors)],
  control = ctree_control(minsplit = 60, mincriterion = 0.95)
)

pred_cit_reg <- predict(cit_reg, newdata = test_m)

cat("\nCIT regression RMSE:", round(rmse(y_test_reg, pred_cit_reg), 3),
    "MAE:", round(mae(y_test_reg, pred_cit_reg), 3), "\n")

plot(cit_reg, main = "Conditional inference tree (regression)")

# Simplified CIT regression for interpretation 
cit_reg_present <- ctree(
  log_value_eur ~ .,
  data = train_m[, c("log_value_eur", predictors)],
  control = ctree_control(
    mincriterion = 0.995,  # stricter significance threshold
    minsplit     = 800,    # require large node to split
    minbucket    = 400,    # require large terminal nodes
    maxdepth     = 3       # keep it interpretable
  )
)

plot(cit_reg_present, main = "CIT regression (simplified for interpretation)")


# 12.2 SVR (SVM regression)
set.seed(123)
svr_fit <- svm(x = scale_train, y = y_train_reg,
               type = "eps-regression", kernel = "radial",
               cost = 2, gamma = 0.01)
pred_svr <- predict(svr_fit, X_test_scaled)
cat("SVR (regression) RMSE:", round(rmse(y_test_reg, pred_svr), 3),
    "MAE:", round(mae(y_test_reg, pred_svr), 3), "\n")
svr_fit

# 12.3 Boosting regression
train_gbm_r <- as.data.frame(X_train)
train_gbm_r$y <- y_train_reg
test_gbm_r <- as.data.frame(X_test)

set.seed(123)
gbm_reg <- gbm(
  y ~ .,
  data = train_gbm_r,
  distribution = "gaussian",
  n.trees = 2500,
  interaction.depth = 4,
  shrinkage = 0.02,
  bag.fraction = 0.7,
  verbose = FALSE
)

pred_gbm_reg <- predict(gbm_reg, newdata = test_gbm_r, n.trees = 2500)
cat("Boosting (regression) RMSE:", round(rmse(y_test_reg, pred_gbm_reg), 3),
    "MAE:", round(mae(y_test_reg, pred_gbm_reg), 3), "\n")

infl_r <- summary(gbm_reg, plotit = FALSE)
infl_r
