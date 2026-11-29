# Pure statistical core: no filesystem or web dependencies.
source("backend/validation.R",encoding="UTF-8")
baseline <- function(d, cfg) {
  validate_baseline(d,cfg)
  vars <- unique(c(cfg$group, unlist(cfg$continuous), unlist(cfg$categorical), cfg$filter))
  vars <- vars[nzchar(vars)]
  if (!all(vars %in% names(d))) stop("Selected variables are missing from the dataset.")
  if (!"USUBJID" %in% names(d)) stop("USUBJID is required.")
  keys <- intersect(c("STUDYID", "USUBJID"), names(d))
  if (anyNA(d[keys]) || any(trimws(as.character(d$USUBJID)) == "")) stop("Subject IDs must not be missing.")
  if (anyDuplicated(d[keys])) stop("Duplicate subject IDs: ADSL must contain one row per subject.")
  if (length(cfg$filter) && nzchar(cfg$filter)) {
    d <- d[!is.na(d[[cfg$filter]]) & as.character(d[[cfg$filter]]) == cfg$filter_value, , drop=FALSE]
  }
  if (!nrow(d)) stop("No subjects remain in the analysis population.")
  if (anyNA(d[[cfg$group]]) || any(trimws(as.character(d[[cfg$group]])) == "")) stop("Treatment group contains missing values.")
  cont <- unlist(cfg$continuous); cat <- unlist(cfg$categorical)
  if (!length(c(cont, cat))) stop("Select at least one baseline variable.")
  if (length(intersect(cont, cat))) stop("A variable cannot be both continuous and categorical.")
  if (cfg$group %in% c(cont, cat)) stop("Grouping variable cannot also be a baseline variable.")
  digits <- as.integer(cfg$digits)
  if (length(digits)!=1 || is.na(digits) || digits<0 || digits>5) stop("Digits must be between 0 and 5.")
  groups <- sort(unique(as.character(d[[cfg$group]])))
  if (length(groups)>8) stop("Select a grouping variable with at most 8 groups.")
  requested <- unlist(cfg$group_order)
  if (length(requested)) {
    if (!setequal(groups, requested) || anyDuplicated(requested)) stop("Group order must list every group exactly once.")
    groups <- requested
  }
  slices <- lapply(groups, function(g) d[as.character(d[[cfg$group]])==g,,drop=FALSE])
  names(slices) <- groups
  if (isTRUE(cfg$overall)) {
    slices <- c(slices, list(d))
    names(slices)[length(slices)] <- "Overall"
  }
  headers <- paste0(names(slices), "\n(N=", vapply(slices, nrow, integer(1)), ")")
  rows <- list()
  add <- function(label, values, section=FALSE) {
    rows[[length(rows)+1L]] <<- list(label=label, values=unname(as.list(values)), section=section)
  }
  fmt <- function(x) ifelse(is.finite(x), formatC(x, format="f", digits=digits), "NE")
  for (v in cont) {
    if (!is.numeric(d[[v]])) stop(paste(v, "must be numeric for continuous statistics."))
    if (any(!is.finite(d[[v]]) & !is.na(d[[v]]))) stop(paste(v, "contains non-finite values."))
    add(v, rep("",length(slices)), TRUE)
    add("n / Missing", vapply(slices,function(z) paste(sum(!is.na(z[[v]])),sum(is.na(z[[v]])),sep=" / "),character(1)))
    for (s in unlist(cfg$statistics)) {
      if (!s %in% c("mean","median","range")) stop("Unknown statistic.")
      values <- vapply(slices, function(z) {
        x <- z[[v]][!is.na(z[[v]])]
        if (!length(x)) return("NE")
        switch(s, mean=paste0(fmt(mean(x))," (",fmt(sd(x)),")"),
          median=paste0(fmt(median(x))," (",fmt(quantile(x,.25)),", ",fmt(quantile(x,.75)),")"),
          range=paste0(fmt(min(x))," – ",fmt(max(x))))
      },character(1))
      add(switch(s,mean="Mean (SD)",median="Median (Q1, Q3)",range="Min – Max"),values)
    }
  }
  for (v in cat) {
    add(v, rep("",length(slices)), TRUE)
    levels <- sort(unique(as.character(d[[v]][!is.na(d[[v]])])))
    specified <- unlist(cfg$category_orders[[v]])
    if (length(specified)) {
      if (!setequal(levels,specified) || anyDuplicated(specified)) stop(paste("Invalid category order for",v))
      levels <- specified
    }
    if (length(levels)>50) stop(paste(v,"has more than 50 categories."))
    for (lev in levels) add(lev, vapply(slices,function(z) {
      den <- sum(!is.na(z[[v]])); n <- sum(as.character(z[[v]])==lev,na.rm=TRUE)
      if (!den) return("0 (NE)")
      sprintf(paste0("%d (%.",digits,"f%%)"),n,100*n/den)
    },character(1)))
    add("Missing",vapply(slices,function(z) as.character(sum(is.na(z[[v]]))),character(1)))
  }
  list(headers=unname(as.list(headers)), rows=rows, n=nrow(d),
    footnote="Categorical percentages use non-missing subjects within each column. Missing counts are reported separately. SD is not estimable for n < 2. NE = not estimable. Quartiles use R quantile type 7.")
}
