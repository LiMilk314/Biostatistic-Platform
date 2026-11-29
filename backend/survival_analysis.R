source("backend/validation.R",encoding="UTF-8")

prepare_survival <- function(tte,cfg,adsl=NULL) {
  fail <- input_error
  text <- function(x) is.character(x)&&length(x)==1&&!is.na(x)&&nzchar(x)
  if (!"USUBJID" %in% names(tte)) fail("sv-tte","ADTTE 缺少 USUBJID。")
  keys <- intersect(c("STUDYID","USUBJID"),names(tte))
  if (anyNA(tte[keys])||any(vapply(tte[keys],function(x)any(trimws(as.character(x))==""),logical(1))))
    fail("sv-tte","ADTTE 的受试者标识存在缺失。")
  if (!is.null(adsl)) {
    if (!all(keys %in% names(adsl))) fail("sv-adsl",paste0("ADSL 需要连接键：",paste(keys,collapse=", ")))
    if (anyNA(adsl[keys])||anyDuplicated(adsl[keys])) fail("sv-adsl","ADSL 连接键缺失或重复；请使用每名受试者一行的数据。")
    extra <- setdiff(names(adsl),keys)
    names(adsl)[match(extra,names(adsl))] <- paste0("ADSL:",extra)
    adsl$.joined <- TRUE
    tte <- merge(tte,adsl,by=keys,all.x=TRUE,sort=FALSE)
    if(anyNA(tte$.joined)) fail("sv-adsl","部分 ADTTE 受试者无法匹配 ADSL；请检查 STUDYID 和 USUBJID。")
  }
  columns <- c(endpoint="sv-endpoint-var",time="sv-time",censor="sv-censor",group="sv-group")
  for(k in names(columns)) if(!text(cfg[[k]])||!cfg[[k]] %in% names(tte))
    fail(columns[[k]],"请选择当前数据中有效的变量。")
  endpoints <- unlist(cfg$endpoints)
  if(!length(endpoints)||!all(endpoints %in% c("OS","PFS"))) fail("sv-endpoints","请选择 OS 和/或 PFS。")
  if(!all(endpoints %in% as.character(tte[[cfg$endpoint]]))) fail("sv-endpoints","当前终点变量中没有所选的 OS/PFS 值。")
  tte <- tte[as.character(tte[[cfg$endpoint]]) %in% endpoints,,drop=FALSE]
  for(prefix in c("population","record")) {
    v <- cfg[[paste0(prefix,"_var")]]
    value <- cfg[[paste0(prefix,"_value")]]
    if(text(v)) {
      if(!v %in% names(tte)) fail(paste0("sv-",prefix),"筛选变量不在当前数据中。")
      if(!text(value)) fail(paste0("sv-",prefix),paste0("请填写 ",v," 的纳入值。"))
      tte <- tte[!is.na(tte[[v]]) & as.character(tte[[v]])==value,,drop=FALSE]
    }
  }
  if(!nrow(tte)) fail("sv-population","筛选后没有记录，请检查人群和分析记录条件。")
  if(!text(cfg$reference)||!text(cfg$comparison)||identical(cfg$reference,cfg$comparison))
    fail("sv-reference","请选择两个不同的参考组和比较组。")
  if(anyNA(tte[[cfg$group]])) fail("sv-group","筛选后的分组变量含缺失，请修复或更换分组变量。")
  before_groups <- nrow(tte)
  tte <- tte[as.character(tte[[cfg$group]]) %in% c(cfg$reference,cfg$comparison),,drop=FALSE]
  if(!nrow(tte)) fail("sv-group","当前比较组/参考组在筛选后没有数据。")
  if(!is.numeric(tte[[cfg$time]])||anyNA(tte[[cfg$time]])||any(!is.finite(tte[[cfg$time]]))||any(tte[[cfg$time]]<0))
    fail("sv-time","分析时间必须是完整、有限且非负的数值；请检查所选时间变量。")
  event <- cfg$event_value; censored <- unlist(cfg$censor_values)
  if(!text(event)||!length(censored)||event %in% censored) fail("sv-event","请分别指定事件值和删失值，两者不能重叠。")
  codes <- as.character(tte[[cfg$censor]])
  if(anyNA(codes)||any(!codes %in% c(event,censored))) fail("sv-event",
    paste0("删失变量含缺失或未声明的编码。实际编码：",paste(unique(codes),collapse=", "),"。请完整指定事件/删失值。"))
  units <- c(DAYS=1,MONTHS=365.25/12,YEARS=365.25)
  if(!text(cfg$source_unit)||!cfg$source_unit %in% names(units)||!text(cfg$display_unit)||!cfg$display_unit %in% names(units))
    fail("sv-unit","请选择源时间单位和显示单位。")
  if(cfg$time=="AVAL" && "AVALU" %in% names(tte)) {
    actual <- toupper(as.character(tte$AVALU))
    actual[actual=="DAY"] <- "DAYS"; actual[actual=="MONTH"] <- "MONTHS"; actual[actual=="YEAR"] <- "YEARS"
    if(anyNA(actual)||any(actual!=cfg$source_unit)) fail("sv-unit","所选源单位与 ADTTE 的 AVALU 不一致，或存在混合/缺失单位。")
  }
  cont <- unlist(cfg$continuous); cat <- unlist(cfg$categorical)
  if(!length(c(cont,cat))) fail("sv-continuous","Adjusted Cox PH 回归至少需要选择一个基线协变量。")
  if(length(intersect(cont,cat))) fail("sv-categorical","同一协变量不能同时作为连续和分类变量。")
  covars <- c(cont,cat)
  if(any(!covars %in% names(tte))) fail("sv-continuous","协变量不在当前数据中，请重新选择。")
  if(any(covars %in% c(keys,cfg$group,cfg$time,cfg$censor,cfg$endpoint))) fail("sv-continuous","协变量不能包含受试者编号、分组、时间、删失或终点变量。")
  for(v in cont) if(!is.numeric(tte[[v]])||any(!is.finite(tte[[v]]) & !is.na(tte[[v]])))
    fail("sv-continuous",paste0(v," 必须为数值型且不含 Inf；缺失值仅在调整模型中进行完整病例排除。"))
  tte$.time <- tte[[cfg$time]]*units[[cfg$source_unit]]/units[[cfg$display_unit]]
  tte$.event <- as.integer(codes==event)
  tte$.arm <- factor(ifelse(as.character(tte[[cfg$group]])==cfg$reference,"reference","comparison"),levels=c("reference","comparison"))
  for(ep in endpoints) {
    z <- tte[as.character(tte[[cfg$endpoint]])==ep,,drop=FALSE]
    if(!nrow(z)||length(unique(z$.arm))!=2) fail("sv-group",paste0(ep," 筛选后需要参考组和比较组均有记录。"))
    if(anyDuplicated(z[keys])) fail("sv-record",paste0(ep," 每名受试者存在多条记录。请通过分析记录标志筛选，例如 ANL01FL=Y；不能直接重复计入。"))
  }
  list(data=tte,other_group_records=before_groups-nrow(tte))
}

survival_analysis <- function(tte,cfg,adsl=NULL) {
  prepared <- prepare_survival(tte,cfg,adsl)
  d <- prepared$data
  cont <- unlist(cfg$continuous); cat <- unlist(cfg$categorical)
  run_cox <- function(z) {
    covars <- c(cont,cat)
    original_n <- nrow(z)
    if(length(covars)) z <- z[complete.cases(z[covars]),,drop=FALSE]
    n <- nrow(z); events <- sum(z$.event)
    info <- list(model="Adjusted",n=n,events=events,excluded=original_n-n)
    unavailable <- function(message) c(info,list(status="unavailable",message=message,coefficients=list(),ph=list()))
    if(n<3||events==0||length(unique(z$.arm))<2) return(unavailable("完整病例不足、无事件或仅剩一个治疗组，无法估计 Cox 模型。"))
    terms <- ".arm"; label_map <- list(.arm=paste0(cfg$comparison," vs ",cfg$reference))
    for(i in seq_along(covars)) {
      v <- covars[i]; key <- paste0(".x",i)
      if(v %in% cat) {
        z[[key]] <- factor(as.character(z[[v]]))
        if(nlevels(z[[key]])<2||nlevels(z[[key]])>20) return(unavailable(paste0(v," 在完整病例中需要 2–20 个类别。")))
      } else {
        z[[key]] <- z[[v]]
        if(length(unique(z[[key]]))<2) return(unavailable(paste0(v," 在完整病例中没有变异。")))
      }
      label_map[[key]] <- v; terms <- c(terms,key)
    }
    f <- as.formula(paste("survival::Surv(.time,.event) ~",paste(terms,collapse=" + ")))
    warnings <- character()
    fit <- tryCatch(withCallingHandlers(survival::coxph(f,data=z,ties="efron",x=TRUE,model=TRUE),
      warning=function(w){warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")}),error=identity)
    if(inherits(fit,"error")||length(warnings)) return(unavailable("模型不收敛、存在完全分离或设计矩阵异常；请减少协变量并检查各组事件分布。"))
    s <- summary(fit); co <- s$coefficients; ci <- s$conf.int
    if(any(!is.finite(co))||any(!is.finite(ci))) return(unavailable("存在不可估计或无限大的系数/置信区间，请检查共线性或完全分离。"))
    coefficients <- lapply(seq_len(nrow(co)),function(i) {
      term <- rownames(co)[i]
      if(startsWith(term,".arm")) label <- label_map$.arm else {
        key <- terms[startsWith(term,terms)]
        key <- key[which.max(nchar(key))]
        v <- label_map[[key]]
        label <- if(v %in% cat) paste0(v,": ",substring(term,nchar(key)+1)," (ref ",levels(z[[key]])[1],")") else paste0(v," (per 1 unit)")
      }
      list(term=label,treatment=startsWith(term,".arm"),hr=unname(ci[i,"exp(coef)"]),lower=unname(ci[i,"lower .95"]),
        upper=unname(ci[i,"upper .95"]),p=unname(co[i,"Pr(>|z|)"]))
    })
    ph <- tryCatch(survival::cox.zph(fit,transform="km")$table,error=function(e)NULL)
    ph_rows <- if(is.null(ph))list() else lapply(seq_len(nrow(ph)),function(i) {
      name <- rownames(ph)[i]; label <- if(name=="GLOBAL")"GLOBAL" else label_map[[name]]
      list(term=label,p=unname(ph[i,"p"]))
    })
    c(info,list(status="ok",message=if(events<10*nrow(co))"事件数相对模型参数较少，估计可能不稳定。" else "",
      coefficients=coefficients,ph=ph_rows))
  }
  endpoints <- lapply(unlist(cfg$endpoints),function(ep) {
    z <- d[as.character(d[[cfg$endpoint]])==ep,,drop=FALSE]
    ticks <- unique(c(0,pretty(c(0,max(z$.time)),n=6)))
    ticks <- ticks[ticks>=0 & ticks<=max(z$.time)]
    curves <- lapply(levels(z$.arm),function(g) {
      x <- z[z$.arm==g,,drop=FALSE]
      fit <- survival::survfit(survival::Surv(.time,.event)~1,data=x,conf.type="log-log")
      tab <- summary(fit)$table
      list(group=if(g=="reference")cfg$reference else cfg$comparison,n=nrow(x),events=sum(x$.event),
        median=unname(tab["median"]),median_lower=unname(tab["0.95LCL"]),median_upper=unname(tab["0.95UCL"]),
        time=as.list(c(0,fit$time)),survival=as.list(c(1,fit$surv)),lower=as.list(c(1,fit$lower)),upper=as.list(c(1,fit$upper)),
        censor_time=as.list(fit$time[fit$n.censor>0]),censor_survival=as.list(fit$surv[fit$n.censor>0]),
        risk=as.list(vapply(ticks,function(t)sum(x$.time>=t),integer(1))))
    })
    lr <- if(!any(z$.event)) NA_real_ else tryCatch({s<-survival::survdiff(survival::Surv(.time,.event)~.arm,data=z);pchisq(s$chisq,df=1,lower.tail=FALSE)},error=function(e)NA_real_)
    list(endpoint=ep,n=nrow(z),events=sum(z$.event),logrank_p=lr,risk_times=as.list(ticks),curves=curves,
      models=list(run_cox(z)))
  })
  list(type="survival",source_unit=cfg$source_unit,display_unit=cfg$display_unit,reference=cfg$reference,comparison=cfg$comparison,
    other_group_records=prepared$other_group_records,endpoints=endpoints,
    notes=c("KM uses all selected subjects; adjusted Cox uses complete cases for selected covariates. Populations may differ.",
      "Cox: Efron ties, Wald 95% CI and two-sided Wald p. Log-rank p is separate. PH: scaled Schoenfeld residual test (KM transform).",
      "Source time is converted using 365.25 days/year and 30.4375 days/month. No endpoints or censoring rules are derived here.",
      "Risk counts are immediately before the displayed time. NE means not estimable. These results are based on the selected two groups."))
}

export_survival <- function(result,job) {
  rows <- list()
  for(ep in result$endpoints) for(m in ep$models) for(co in m$coefficients) rows[[length(rows)+1]] <- data.frame(
    endpoint=ep$endpoint,model=m$model,n=m$n,events=m$events,excluded=m$excluded,term=co$term,HR=co$hr,lower95=co$lower,upper95=co$upper,p_Wald=co$p)
  if(length(rows)) tab <- do.call(rbind,rows) else tab <- data.frame(note="No estimable Cox model")
  write.csv(tab,file.path(job,"survival.csv"),row.names=FALSE,fileEncoding="UTF-8")
  grDevices::pdf(file.path(job,"survival.pdf"),width=10,height=8)
  on.exit(grDevices::dev.off())
  colors <- c("#137f76","#b96c40")
  for(ep in result$endpoints) {
    layout(matrix(c(1,2),ncol=1),heights=c(4,1.2)); par(mar=c(4,4,3,1))
    max_time <- max(unlist(lapply(ep$curves,function(c)c$time)))
    plot(0,0,type="n",xlim=c(0,max(1,max_time)),ylim=c(0,1),xlab=result$display_unit,ylab="Survival probability",main=paste(ep$endpoint,"Kaplan-Meier"))
    for(i in seq_along(ep$curves)) {c<-ep$curves[[i]];lines(unlist(c$time),unlist(c$survival),type="s",col=colors[i],lwd=2)
      lines(unlist(c$time),unlist(c$lower),type="s",col=colors[i],lty=3);lines(unlist(c$time),unlist(c$upper),type="s",col=colors[i],lty=3)
      points(unlist(c$censor_time),unlist(c$censor_survival),pch=3,col=colors[i])}
    legend("topright",legend=vapply(ep$curves,function(c)c$group,character(1)),col=colors,lty=1,bty="n")
    mtext(paste("Log-rank p =",format.pval(ep$logrank_p,digits=3)),side=3,cex=.8)
    par(mar=c(1,4,1,1));plot.new()
    positions <- seq(.3,.97,length.out=length(ep$risk_times))
    text(0,1,"Number at risk",adj=0)
    for(i in seq_along(ep$curves)) {c<-ep$curves[[i]];text(0,1-i*.3,c$group,adj=0,col=colors[i],cex=.8);text(positions,1-i*.3,unlist(c$risk),col=colors[i],cex=.8)}
    text(0,0,"Time",adj=0,cex=.8);text(positions,0,round(unlist(ep$risk_times),2),cex=.8)
    layout(1);par(mar=c(5,4,4,2));plot.new();text(0,1,paste(ep$endpoint,"Cox regression"),adj=0,cex=1.3)
    y <- .9
    for(m in ep$models) {
      text(0,y,paste(m$model,"N =",m$n,"Events =",m$events,"Excluded =",m$excluded),adj=0);y<-y-.06
      if(m$status!="ok") {text(0,y,"Model not estimable",adj=0);y<-y-.06}
      for(co in m$coefficients) {if(y<.15){plot.new();y<-.95};text(0,y,sprintf("%s  HR %.3f [%.3f, %.3f]  Wald p %.4g",co$term,co$hr,co$lower,co$upper,co$p),adj=0,cex=.8);y<-y-.045}
      y<-y-.03
    }
    mtext("Adjusted: complete cases. PH test and full analysis settings are in the JSON report.",side=1,cex=.7)
  }
}
