source("backend/validation.R",encoding="UTF-8")
d <- data.frame(USUBJID=letters[1:4],ARM=c("A","A","B","B"),
                AGE=c(10,20,30,40),SEX=c("F","M","F","M"))
cfg <- list(group="ARM",continuous=list("AGE"),categorical=list("SEX"),
  filter="",filter_value="Y",digits=1,statistics=list("mean"),
  group_order=list(),category_orders=list())
check <- function(change,field,data=d) {
  c <- cfg
  for (name in names(change)) c[name] <- change[name]
  e <- tryCatch({validate_baseline(data,c); NULL},error=identity)
  stopifnot(inherits(e,"input_error"),identical(e$field,field),
            !grepl("get1index",conditionMessage(e)))
}
check(list(group=NULL),"group")
check(list(group=character()),"group")
check(list(group="NONE"),"group")
check(list(filter="SEX",filter_value=""),"filter-value")
check(list(filter="SEX",filter_value="X"),"filter-value")
check(list(continuous=list("SEX"),categorical=list()),"continuous")
check(list(continuous=list("AGE"),categorical=list("AGE")),"categorical")
check(list(statistics=list()),"statistics")
check(list(digits=NULL),"digits")
check(list(digits=1.5),"digits")
check(list(group_order=list("A","C")),"group-order")
check(list(category_orders=list(SEX=list("Female","Male"))),"category-orders")
check(list(), "dataset", rbind(d,d[1,]))
check(list(), "group",transform(d,ARM=c(NA,"A","B","B")))
stopifnot(error_payload(simpleError("attempt to select less than one element in get1index"))$field=="system")
cat("PASS: 14 invalid configurations map to the correct input; unexpected errors stay system errors.\n")
