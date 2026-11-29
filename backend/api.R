.libPaths(c(normalizePath(".r-library"), .libPaths()))
library(plumber); library(jsonlite)
source("backend/validation.R",encoding="UTF-8")
source("backend/survival_analysis.R",encoding="UTF-8")
source("backend/dose_decision.R",encoding="UTF-8")
source("backend/ae_analysis.R",encoding="UTF-8")
dir.create("runtime/data",recursive=TRUE,showWarnings=FALSE)
dir.create("runtime/jobs",recursive=TRUE,showWarnings=FALSE)
jobs <- new.env(parent=emptyenv())
restart_pending <- FALSE
valid_id <- function(x) is.character(x) && length(x)==1 && grepl("^[a-f0-9]{64}$",x)
data_path <- function(id) {
  if (!valid_id(id)) input_error("dataset","请先上传 ADaM 数据或加载演示 ADSL。")
  p <- file.path("runtime/data",paste0(id,".rds"))
  if (!file.exists(p)) input_error("dataset","数据文件已不可用，请重新上传 ADaM 文件。")
  p
}
register <- function(d, id) {
  if (!"USUBJID" %in% names(d)) input_error("dataset","文件缺少 USUBJID，请上传包含受试者编号的 ADSL 数据文件。")
  for (v in names(d)) {
    if (inherits(d[[v]],"haven_labelled")) d[[v]] <- haven::zap_labels(d[[v]])
    if (is.character(d[[v]])) d[[v]][trimws(d[[v]])==""] <- NA_character_
  }
  saveRDS(d,file.path("runtime/data",paste0(id,".rds")))
  list(id=id,n=nrow(d),columns=unname(as.list(names(d))),
       numeric=unname(as.list(names(d)[vapply(d,is.numeric,logical(1))])),
       values=lapply(d,function(x) {v<-sort(unique(as.character(na.omit(x)))); if(length(v)<=50)as.list(v) else list()}))
}
tick <- function() {
  ids <- ls(jobs)
  for (id in ids) {
    j <- jobs[[id]]
    if (j$status=="running" && !j$process$is_alive()) {
      j$status <- if(file.exists(file.path(j$path,"result.json"))) "complete" else "failed"
      jobs[[id]] <- j
    }
  }
  if (any(vapply(ls(jobs),function(id)jobs[[id]]$status=="running",logical(1)))) return()
  for (id in ls(jobs)) if(jobs[[id]]$status=="queued") {
    j <- jobs[[id]]
    j$process <- processx::process$new(file.path(R.home("bin"),"Rscript.exe"),
      c("--vanilla","backend/worker.R",j$path),stdout=file.path(j$path,"stdout.log"),stderr=file.path(j$path,"stderr.log"))
    j$status <- "running"; jobs[[id]] <- j; break
  }
}
safe <- function(fn) function(req,res,...) tryCatch({
  extras <- list(...)
  extras <- extras[intersect(names(extras),setdiff(names(formals(fn)),c("req","res")))]
  do.call(fn,c(list(req=req,res=res),extras))
},error=function(e) {
  res$status <- if(inherits(e,"input_error")) 400 else 500
  error_payload(e)
})
api <- pr()
api <- pr_set_serializer(api,serializer_json(auto_unbox=TRUE,na="null",null="null"))
api <- pr_get(api,"/health",function() list(status="ok"))
api <- pr_post(api,"/prepare-restart",safe(function(req,res) {
  if (!identical(req$HTTP_X_SERVICE_TOKEN,Sys.getenv("SERVICE_MANAGER_TOKEN")) ||
      !nzchar(Sys.getenv("SERVICE_MANAGER_TOKEN"))) {
    res$status <- 403
    return(list(error="无效的服务管理请求。"))
  }
  tick()
  busy <- any(vapply(ls(jobs),function(id)jobs[[id]]$status %in% c("queued","running"),logical(1)))
  if (busy) {
    res$status <- 409
    return(list(error="有统计任务正在运行或排队，请等待任务完成后再重启。"))
  }
  restart_pending <<- TRUE
  list(status="ready")
}))
api <- pr_post(api,"/demo",safe(function(req,res) {
  d <- read.csv("data/demo_adsl.csv",stringsAsFactors=FALSE,na.strings="")
  register(d,digest::digest(file="data/demo_adsl.csv",algo="sha256"))
}))
api <- pr_post(api,"/survival-demo",safe(function(req,res) {
  tte <- "data/demo_adtte.csv"; adsl <- "data/demo_adsl.csv"
  if(!file.exists(tte)||!file.exists(adsl)) input_error("sv-tte","演示数据缺失，请运行 scripts/make_demo.py。")
  list(tte=register(read.csv(tte,stringsAsFactors=FALSE,na.strings="",check.names=FALSE),digest::digest(file=tte,algo="sha256")),
       adsl=register(read.csv(adsl,stringsAsFactors=FALSE,na.strings="",check.names=FALSE),digest::digest(file=adsl,algo="sha256")),source="locally generated compact synthetic ADTTE/ADSL")
}))
api <- pr_post(api,"/ae-demo",safe(function(req,res) {
  ae <- "data/demo_adae.csv"; adsl <- "data/demo_adsl.csv"
  if(!file.exists(ae)||!file.exists(adsl)) input_error("ae-data","演示数据缺失，请运行 scripts/make_demo.py。")
  list(ae=register(read.csv(ae,stringsAsFactors=FALSE,na.strings="",check.names=FALSE),digest::digest(file=ae,algo="sha256")),
       adsl=register(read.csv(adsl,stringsAsFactors=FALSE,na.strings="",check.names=FALSE),digest::digest(file=adsl,algo="sha256")),
       source="locally generated compact synthetic ADAE/ADSL")
}))
api <- pr_post(api,"/upload",safe(function(req,res) {
  b <- req$body
  ext <- tolower(tools::file_ext(b$filename))
  if (!ext %in% c("csv","xpt","sas7bdat")) input_error("dataset","ADaM 文件仅支持 CSV、XPT、SAS7BDAT，请检查文件格式。")
  if (nchar(b$content)>140000000) input_error("dataset","ADaM 文件超过 100 MB，请缩小文件后重新上传。")
  raw <- jsonlite::base64_dec(b$content)
  id <- digest::digest(raw,algo="sha256")
  p <- tempfile(fileext=paste0(".",ext)); on.exit(unlink(p))
  writeBin(raw,p)
  d <- tryCatch(switch(ext,csv=read.csv(p,stringsAsFactors=FALSE,na.strings=c("","NA"),check.names=FALSE),
    xpt=as.data.frame(haven::read_xpt(p)),sas7bdat=as.data.frame(haven::read_sas(p))),
    error=function(e) input_error("dataset","无法读取 ADaM 文件。请检查文件是否损坏、扩展名是否正确；CSV 请使用 UTF-8 编码。"))
  if (anyDuplicated(names(d))) input_error("dataset","ADaM 文件有重复列名，请修正变量名后重新上传。")
  register(d,id)
}))
api <- pr_get(api,"/data/<id>",safe(function(req,res,id,page="0") {
  d <- readRDS(data_path(id)); page <- as.integer(page)
  if (is.na(page)||page<0) stop("Invalid page.")
  start <- page*10+1
  out <- if(start>nrow(d)) d[FALSE,,drop=FALSE] else d[start:min(start+9,nrow(d)),,drop=FALSE]
  list(rows=out,total=nrow(d))
}))
api <- pr_post(api,"/baseline",safe(function(req,res) {
  if (restart_pending) input_error("system","服务正在重启，请稍候再提交分析。")
  cfg <- req$body
  data_path(cfg$dataset)
  validate_baseline(readRDS(data_path(cfg$dataset)),cfg)
  if (is.null(cfg$title)||!nzchar(cfg$title)) cfg$title <- "Baseline Characteristics"
  code <- lapply(c("backend/baseline.R","backend/worker.R","backend/validation.R"),function(p)readBin(p,"raw",n=file.info(p)$size))
  id <- digest::digest(list(cfg,code),algo="sha256")
  p <- file.path("runtime/jobs",id)
  if (!file.exists(file.path(p,"result.json")) && is.null(jobs[[id]])) {
    dir.create(p,recursive=TRUE,showWarnings=FALSE)
    unlink(file.path(p,"error.json"))
    write_json(cfg,file.path(p,"request.json"),auto_unbox=TRUE)
    jobs[[id]] <- list(status="queued",path=p)
  }
  tick()
  list(id=id)
}))
api <- pr_get(api,"/jobs/<id>",safe(function(req,res,id) {
  if (!valid_id(id)) stop("Invalid job ID.")
  tick(); p <- file.path("runtime/jobs",id)
  if(file.exists(file.path(p,"result.json"))) return(list(status="complete",result=read_json(file.path(p,"result.json"))))
  if(file.exists(file.path(p,"error.json"))) return(c(list(status="failed"),read_json(file.path(p,"error.json"))))
  j <- jobs[[id]]
  if(is.null(j)) stop("Job not found. Please submit again.")
  list(status=j$status,error=if(j$status=="failed") "计算进程异常退出，请重试；若仍失败，请提供任务编号以检查日志。" else NULL,field="system")
}))
api <- pr_post(api,"/survival",safe(function(req,res) {
  if(restart_pending) input_error("system","服务正在重启，请稍候。")
  cfg <- req$body; cfg$type <- "survival"
  tte <- readRDS(data_path(cfg$dataset))
  adsl <- if(!is.null(cfg$adsl)&&nzchar(cfg$adsl)) readRDS(data_path(cfg$adsl)) else NULL
  prepare_survival(tte,cfg,adsl)
  code <- lapply(c("backend/survival_analysis.R","backend/worker.R","backend/validation.R"),function(p)readBin(p,"raw",n=file.info(p)$size))
  id <- digest::digest(list(cfg,code,as.character(packageVersion("survival"))),algo="sha256")
  p <- file.path("runtime/jobs",id)
  if(!file.exists(file.path(p,"result.json")) && (is.null(jobs[[id]])||jobs[[id]]$status=="failed")) {
    dir.create(p,recursive=TRUE,showWarnings=FALSE);unlink(file.path(p,"error.json"))
    write_json(cfg,file.path(p,"request.json"),auto_unbox=TRUE)
    jobs[[id]] <- list(status="queued",path=p)
  }
  tick();list(id=id)
}))
api <- pr_post(api,"/ae",safe(function(req,res) {
  if(restart_pending) input_error("system","服务正在重启，请稍候。")
  cfg <- req$body; cfg$type <- "ae"
  ae <- readRDS(data_path(cfg$dataset))
  adsl <- if(!is.null(cfg$adsl)&&nzchar(cfg$adsl)) readRDS(data_path(cfg$adsl)) else NULL
  validate_ae(ae,adsl,cfg)
  code <- lapply(c("backend/ae_analysis.R","backend/worker.R","backend/validation.R"),function(p)readBin(p,"raw",n=file.info(p)$size))
  id <- digest::digest(list(cfg,code),algo="sha256"); p <- file.path("runtime/jobs",id)
  if(!file.exists(file.path(p,"result.json")) && (is.null(jobs[[id]])||jobs[[id]]$status=="failed")) {
    dir.create(p,recursive=TRUE,showWarnings=FALSE);unlink(file.path(p,"error.json"))
    write_json(cfg,file.path(p,"request.json"),auto_unbox=TRUE)
    jobs[[id]] <- list(status="queued",path=p)
  }
  tick();list(id=id)
}))
api <- pr_post(api,"/dose/boin",safe(function(req,res) {
  b <- req$body
  tryCatch(boin_decision_table(as.numeric(b$target),as.numeric(b$lower),as.numeric(b$upper),as.numeric(b$max_n)),
    dose_input_error=function(e) input_error(e$field,conditionMessage(e)))
}))
api <- pr_post(api,"/dose/mtpi",safe(function(req,res) {
  b <- req$body
  tryCatch(mtpi_analysis(b$rows,as.numeric(b$target),as.numeric(b$epsilon),as.integer(b$current)),
    dose_input_error=function(e) input_error(e$field,conditionMessage(e)))
}))
api <- pr_get(api,"/survival-download/<id>/<format>",safe(function(req,res,id,format) {
  if(!valid_id(id)||!format %in% c("csv","pdf","json")) stop("Invalid download")
  p <- file.path("runtime/jobs",id)
  if(!file.exists(file.path(p,"result.json"))) stop("Result not ready")
  f <- file.path(p,if(format=="json")"result.json" else paste0("survival.",format))
  if(!file.exists(f)) stop("File not found")
  res$setHeader("Content-Type",switch(format,csv="text/csv; charset=utf-8",pdf="application/pdf",json="application/json"))
  res$body <- readBin(f,"raw",n=file.info(f)$size);res
}),serializer=serializer_content_type("application/octet-stream"))
api <- pr_get(api,"/download/<id>/<format>",safe(function(req,res,id,format) {
  if (!valid_id(id)||!format %in% c("csv","docx")) stop("Invalid download.")
  job_type <- tryCatch(read_json(file.path("runtime/jobs",id,"request.json"),simplifyVector=TRUE)$type,error=function(e)NULL)
  prefix <- if(identical(job_type,"ae")) "ae" else "baseline"
  p <- file.path("runtime/jobs",id,paste0(prefix,".",format))
  if (!file.exists(file.path("runtime/jobs",id,"result.json"))) stop("Result not ready.")
  res$setHeader("Content-Type",if(format=="csv")"text/csv; charset=utf-8" else "application/vnd.openxmlformats-officedocument.wordprocessingml.document")
  res$body <- readBin(p,"raw",n=file.info(p)$size); res
}),serializer=serializer_content_type("application/octet-stream"))
api$run(host="127.0.0.1",port=as.integer(Sys.getenv("R_API_PORT","8000")))
