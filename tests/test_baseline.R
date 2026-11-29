source("backend/baseline.R",encoding="UTF-8")
d <- data.frame(USUBJID=letters[1:5],ARM=c("A","A","A","B","B"),AGE=c(10,20,NA,40,NA),SEX=c("F","M",NA,"F","F"))
cfg <- list(group="ARM",continuous=list("AGE"),categorical=list("SEX"),filter="",
            digits=1,overall=TRUE,statistics=list("mean","median","range"),category_orders=list())
r <- baseline(d,cfg)
stopifnot(r$n==5, r$headers[[1]]=="A\n(N=3)",
          r$rows[[2]]$values[[1]]=="2 / 1",
          r$rows[[3]]$values[[1]]=="15.0 (7.1)",
          r$rows[[3]]$values[[2]]=="40.0 (NE)",
          r$rows[[4]]$values[[1]]=="15.0 (12.5, 17.5)",
          r$rows[[7]]$values[[1]]=="1 (50.0%)",
          r$rows[[9]]$values[[1]]=="1")
fails <- function(expr) inherits(tryCatch(expr,error=identity),"error")
stopifnot(fails(baseline(rbind(d,d[1,]),cfg)))
cfg$filter <- "SEX"; cfg$filter_value <- "X"
stopifnot(fails(baseline(d,cfg)))
cfg$filter <- ""; d$AGE <- NA_real_
stopifnot(baseline(d,cfg)$rows[[3]]$values[[1]]=="NE")
d$ARM[1] <- NA
stopifnot(fails(baseline(d,cfg)))
cat("PASS: denominators, quartiles, singleton SD, missingness, duplicate IDs, empty populations.\n")
