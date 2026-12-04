# Run: Rscript BA4301_Home_Credit_Analysis.R application_train.csv
# Outputs are written to BA4301_R_Results in the working directory.
args <- commandArgs(trailingOnly = TRUE)
input <- if (length(args)) args[1] else "application_train.csv"
output <- "BA4301_R_Results"
dir.create(output, showWarnings = FALSE)

fields <- c(SK_ID_CURR = "integer", TARGET = "integer",
            NAME_CONTRACT_TYPE = "character", AMT_INCOME_TOTAL = "numeric",
            AMT_CREDIT = "numeric", AMT_ANNUITY = "numeric",
            DAYS_BIRTH = "numeric", EXT_SOURCE_2 = "numeric",
            EXT_SOURCE_3 = "numeric")
headers <- names(read.csv(input, nrows = 0))
stopifnot(all(names(fields) %in% headers))
types <- rep("NULL", length(headers))
names(types) <- headers
types[names(fields)] <- fields
data <- read.csv(input, colClasses = types, na.strings = c("", "NA"))
stopifnot(!anyNA(data$SK_ID_CURR), !anyDuplicated(data$SK_ID_CURR),
          all(data$TARGET %in% c(0, 1)), all(table(data$TARGET) > 0))

contract <- aggregate(TARGET ~ NAME_CONTRACT_TYPE, data,
                      function(x) c(total = length(x), difficulty = sum(x), rate = mean(x)))
contract <- data.frame(contract_type = contract$NAME_CONTRACT_TYPE,
                       contract$TARGET, row.names = NULL)
write.csv(contract, file.path(output, "contract_summary.csv"), row.names = FALSE)

features <- data.frame(
  target = data$TARGET,
  revolving = as.integer(data$NAME_CONTRACT_TYPE == "Revolving loans"),
  log_income = log1p(data$AMT_INCOME_TOTAL),
  log_credit = log1p(data$AMT_CREDIT),
  log_annuity = log1p(data$AMT_ANNUITY),
  age_years = -data$DAYS_BIRTH / 365.25,
  external_score_2 = data$EXT_SOURCE_2,
  external_score_3 = data$EXT_SOURCE_3
)
missing <- colSums(is.na(features))
set.seed(4301)
train_idx <- unlist(lapply(split(seq_len(nrow(features)), features$target),
                           function(idx) sample(idx, floor(.75 * length(idx)))))
train <- features[train_idx, ]
test <- features[-train_idx, ]
for (field in setdiff(names(features), c("target", "revolving"))) {
  replacement <- median(train[[field]], na.rm = TRUE)
  train[[field]][is.na(train[[field]])] <- replacement
  test[[field]][is.na(test[[field]])] <- replacement
}
model <- glm(target ~ ., data = train, family = binomial())
stopifnot(model$converged)
prob <- predict(model, newdata = test, type = "response")

evaluate <- function(threshold) {
  predicted <- as.integer(prob >= threshold)
  tp <- sum(predicted == 1 & test$target == 1)
  fp <- sum(predicted == 1 & test$target == 0)
  tn <- sum(predicted == 0 & test$target == 0)
  fn <- sum(predicted == 0 & test$target == 1)
  data.frame(threshold, tn, fp, fn, tp, accuracy = (tp + tn) / nrow(test),
             precision = if (tp + fp > 0) tp / (tp + fp) else NA_real_,
             recall = tp / (tp + fn), f1 = 2 * tp / (2 * tp + fp + fn))
}
metrics <- rbind(evaluate(.50), evaluate(.10))
positive <- test$target == 1
n_pos <- sum(positive)
n_neg <- sum(!positive)
auc <- (sum(rank(prob)[positive]) - n_pos * (n_pos + 1) / 2) / (n_pos * n_neg)
write.csv(metrics, file.path(output, "model_metrics.csv"), row.names = FALSE)
write.csv(as.data.frame(coef(summary(model))), file.path(output, "coefficients.csv"))

summary_lines <- c(
  sprintf("Applications: %s   |   Repayment difficulty: %.2f%%", nrow(data), mean(data$TARGET)*100),
  sprintf("Training rows: %s   |   Held-out test rows: %s", nrow(train), nrow(test)),
  sprintf("Held-out ROC AUC: %.4f   |   Majority-class accuracy: %.2f%%", auc, mean(!positive)*100),
  "",
  "Method: stratified 75:25 split, seed 4301, logistic regression.",
  "Missing numeric values were filled with medians from training data only.",
  "Missing model inputs before imputation:",
  paste(names(missing), missing, collapse = "  |  "),
  "",
  "Thresholds 0.50 and 0.10 illustrate the precision-recall trade-off.",
  "These are academic results. Production use would require further validation."
)
writeLines(summary_lines, file.path(output, "summary.txt"))

pdf(file.path(output, "BA4301_R_Evidence.pdf"), width = 10, height = 7)
par(mar = c(1, 1, 1, 1))
plot.new()
text(.03, .95, "Home Credit Default Risk | R analysis", adj = 0, cex = 1.55, font = 2)
text(.03, seq(.83, .27, length.out = length(summary_lines)), summary_lines,
     adj = 0, cex = .72)
result_lines <- apply(metrics, 1, function(x) {
  sprintf("Threshold %.2f    TN %d    FP %d    FN %d    TP %d    Precision %.1f%%    Recall %.1f%%",
          x[1], x[2], x[3], x[4], x[5], 100*x[7], 100*x[8])
})
text(.03, c(.17, .11), result_lines, adj = 0, cex = .9)
par(mar = c(5, 5, 4, 2))
heights <- 100 * contract$rate
mid <- barplot(heights, names.arg = contract$contract_type, col = c("#126773", "#67A8A0"),
               ylim = c(0, 1.2 * max(heights)), ylab = "Repayment difficulty (%)",
               main = "Observed repayment difficulty by contract")
text(mid, heights, labels = sprintf("%.2f%%", heights), pos = 3)
barplot(t(100 * as.matrix(metrics[, c("precision", "recall", "f1")])), beside = TRUE,
        names.arg = c("Threshold 0.50", "Threshold 0.10"), ylim = c(0, 100),
        col = c("#126773", "#67A8A0", "#EDAF5A"), ylab = "Percent",
        main = "Held-out model performance")
legend("topright", legend = c("Precision", "Recall", "F1"),
       fill = c("#126773", "#67A8A0", "#EDAF5A"), bty = "n")
invisible(dev.off())
