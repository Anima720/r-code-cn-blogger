library(piecewiseSEM)

dat <- read.csv("sem_data.csv")

sem_model <- psem(
  lm(TN ~ SOC, data = dat),
  lm(Biomass ~ TN + SOC, data = dat),
  data = dat
)

sem_summary <- summary(sem_model)

coef_table <- coefs(sem_model)
write.csv(coef_table, "SEM_coefficients.csv", row.names = FALSE)

fisher_c <- sem_summary$CStat
write.csv(fisher_c, "SEM_Fishers_C.csv", row.names = FALSE)

r2_table <- rsquared(sem_model)
write.csv(r2_table, "SEM_R2.csv", row.names = FALSE)
