boin_decision_table <- function(target, lower, upper, max_n) {
  fail <- function(field,msg) stop(structure(list(message=msg,field=field),class=c("dose_input_error","error","condition")))
  if(any(vapply(list(target,lower,upper),function(x)length(x)!=1||!is.finite(x)||x<=0||x>=1,logical(1)))) fail("dose-boin-target","目标 DLT 概率、下界和上界均需在 (0,1) 内。")
  if(lower>=upper) fail("dose-boin-error-upper","上界必须大于下界。")
  if(lower>=target) fail("dose-boin-error-lower","标准 BOIN 需要下界小于目标 DLT 概率。")
  if(target>=upper) fail("dose-boin-error-upper","标准 BOIN 需要上界大于目标 DLT 概率。")
  if(length(max_n)!=1||!is.finite(max_n)||max_n<1||max_n>30||max_n!=floor(max_n)) fail("dose-boin-error-maxn","每队列人数必须是 1–30 的整数。")
  lambda_e <- log((1-lower)/(1-target))/log(target*(1-lower)/(lower*(1-target)))
  lambda_d <- log((1-target)/(1-upper))/log(upper*(1-target)/(target*(1-upper)))
  out <- lapply(seq_len(max_n),function(n) {
    x <- 0:n; rate <- x/n
    posterior_over_target <- 1 - pbeta(target,x+1,n-x+1)
    action <- ifelse(n>=3 & posterior_over_target>0.95,"DE",
      ifelse(rate<=lambda_e,"E",ifelse(rate>=lambda_d,"D","S")))
    data.frame(n=n,dlt=x,observed=rate,posterior_over_target=posterior_over_target,action=action,stringsAsFactors=FALSE)
  })
  list(type="boin",target=target,lower=lower,upper=upper,lambda_e=lambda_e,lambda_d=lambda_d,
       max_n=max_n,table=do.call(rbind,out),rule="BOIN: observed DLT rate <= lambda_e: escalate; >= lambda_d: de-escalate; otherwise stay. DE: after at least 3 patients, eliminate the current and higher doses when Pr(p > target | data, Beta(1,1)) > 0.95.")
}

mtpi_analysis <- function(rows, target, epsilon, current) {
  fail <- function(field,msg) stop(structure(list(message=msg,field=field),class=c("dose_input_error","error","condition")))
  if(length(target)!=1||!is.finite(target)||target<=0||target>=1) fail("dose-mtpi-target","目标 DLT 概率需在 (0,1) 内。")
  if(length(epsilon)!=1||!is.finite(epsilon)||epsilon<=0||epsilon>=min(target,1-target)) fail("dose-mtpi-error-epsilon","epsilon 必须大于 0，且目标等价区间须完整落在 (0,1) 内。")
  dat <- as.data.frame(rows,stringsAsFactors=FALSE)
  if(!all(c("dose","treated","dlt")%in%names(dat))) fail("dose-mtpi-error-data","剂量数据必须包含 dose、treated、dlt 三列。")
  dat$dose <- trimws(as.character(dat$dose)); dat$treated <- suppressWarnings(as.numeric(as.character(dat$treated))); dat$dlt <- suppressWarnings(as.numeric(as.character(dat$dlt)))
  empty <- is.na(dat$dose)|dat$dose==""
  if(any(empty & (!is.na(dat$treated)|!is.na(dat$dlt)))) fail("dose-mtpi-error-data","请补齐有数据的剂量名称；空行的受试者数和 DLT 数留空。")
  dat <- dat[!empty,,drop=FALSE]
  if(nrow(dat)<2||anyDuplicated(dat$dose)) fail("dose-mtpi-error-data","请填写至少两个唯一、按升序排列的剂量水平。")
  if(anyNA(dat$treated)||anyNA(dat$dlt)||any(!is.finite(dat$treated))||any(!is.finite(dat$dlt))||any(dat$treated<0|dat$dlt<0|dat$treated!=floor(dat$treated)|dat$dlt!=floor(dat$dlt))||any(dat$dlt>dat$treated)) fail("dose-mtpi-error-data","受试者数和 DLT 数必须是非负整数，且 DLT 数不得超过受试者数。")
  if(any(dat$treated==0 & dat$dlt!=0)) fail("dose-mtpi-error-data","未入组剂量的 DLT 数必须为 0。")
  if(length(current)!=1||is.na(current)||current<1||current>nrow(dat)||current!=floor(current)) fail("dose-mtpi-error-current","请选择有剂量数据行对应的当前剂量。")
  observed <- ifelse(dat$treated>0,dat$dlt/dat$treated,NA_real_)
  iso <- rep(NA_real_,nrow(dat)); idx <- which(dat$treated>0)
  if(length(idx)) {
    # Weighted pool-adjacent-violators fit to observed dose-level DLT rates.
    means <- numeric(); weights <- numeric(); starts <- integer(); ends <- integer()
    for(i in idx) {
      means <- c(means,observed[i]); weights <- c(weights,dat$treated[i]); starts <- c(starts,i); ends <- c(ends,i)
      while(length(means)>1 && means[length(means)-1]>means[length(means)]) {
        k <- length(means); w <- weights[k-1]+weights[k]
        means[k-1] <- (means[k-1]*weights[k-1]+means[k]*weights[k])/w
        weights[k-1] <- w; ends[k-1] <- ends[k]
        means <- means[-k]; weights <- weights[-k]; starts <- starts[-k]; ends <- ends[-k]
      }
    }
    for(k in seq_along(means)) iso[starts[k]:ends[k]] <- means[k]
  }
  lo <- target-epsilon; hi <- target+epsilon
  dose_rows <- lapply(seq_len(nrow(dat)),function(i) {
    a <- dat$dlt[i]+1; b <- dat$treated[i]-dat$dlt[i]+1
    p1 <- pbeta(lo,a,b); p2 <- pbeta(hi,a,b)-p1; p3 <- 1-pbeta(hi,a,b)
    upm <- c(underdose=p1/lo,equivalence=p2/(hi-lo),overdose=p3/(1-hi))
    list(dose=dat$dose[i],treated=dat$treated[i],dlt=dat$dlt[i],observed=observed[i],isotonic=iso[i],
      posterior_mean=a/(a+b),posterior_lower=qbeta(.025,a,b),posterior_upper=qbeta(.975,a,b),
      posterior_over_target=1-pbeta(target,a,b),upm=as.list(upm))
  })
  selected <- dose_rows[[current]]
  excluded <- which(vapply(dose_rows,function(d)d$posterior_over_target>.95,logical(1)))
  max_allowed <- if(length(excluded)) min(excluded)-1L else nrow(dat)
  if(current>max_allowed) {
    action <- if(max_allowed==0) "停止入组（最低剂量超过安全界限）" else "降至最高未排除剂量（该剂量及以上排除）"
    next_index <- if(max_allowed==0) NA_integer_ else max_allowed
  } else {
    best <- names(which.max(unlist(selected$upm)))
    action <- switch(best,underdose="升级至下一剂量",equivalence="维持当前剂量",overdose="降至下一低剂量")
    next_index <- switch(best,underdose=if(current<nrow(dat))current+1L else NA_integer_,equivalence=current,overdose=if(current>1)current-1L else NA_integer_)
    if(best=="underdose" && !is.na(next_index) && next_index>max_allowed) {action<-"维持当前剂量（更高剂量已触发安全排除）";next_index<-current}
    if(is.na(next_index)) action <- if(best=="underdose") "维持当前剂量（已到最高剂量）" else "停止入组（最低剂量建议降阶）"
  }
  list(type="mtpi",target=target,epsilon=epsilon,lower=lo,upper=hi,current=selected,
    action=action,next_dose=if(is.na(next_index)) NULL else dat$dose[next_index],doses=dose_rows,
    prior="Beta(1,1)",exclusion="若任一剂量后验 Pr(p > target) > 0.95，该剂量及以上视为排除；若最低剂量被排除则建议停止。升级建议会受此安全规则约束。",
    curve_note="单调曲线为按入组人数加权的经验 DLT 率 PAVA 拟合，仅用于展示；标准 mTPI 决策基于当前剂量独立 Beta 后验的 UPM。")
}
