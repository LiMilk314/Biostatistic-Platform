input_error <- function(field, message) {
  stop(structure(list(message=message, call=NULL, field=field),
                 class=c("input_error","error","condition")))
}
error_payload <- function(e) {
  if (inherits(e,"input_error")) {
    list(error=conditionMessage(e),field=e$field,kind="input")
  } else {
    message("Internal error: ",conditionMessage(e))
    list(error="系统处理失败，请重试；若仍失败，请提供任务编号以检查日志。",
         field="system",kind="system")
  }
}
validate_baseline <- function(d,cfg) {
  fail <- input_error
  scalar_text <- function(x) is.character(x) && length(x)==1L && !is.na(x) && nzchar(trimws(x))
  if (!scalar_text(cfg$group)) fail("group","请选择治疗分组变量，例如 TRT01P。")
  if (!cfg$group %in% names(d)) fail("group",paste0("变量 ",cfg$group," 不在当前数据中，请重新选择治疗分组。"))
  for (field in c("continuous","categorical")) {
    values <- unlist(cfg[[field]])
    missing <- setdiff(values,names(d))
    if (length(missing)) fail(field,paste0("当前数据缺少变量：",paste(missing,collapse="、"),"。请重新选择。"))
  }
  if (!"USUBJID" %in% names(d)) fail("dataset","ADaM 文件缺少 USUBJID；请上传包含受试者编号的 ADSL。")
  keys <- intersect(c("STUDYID","USUBJID"),names(d))
  if (anyNA(d[keys]) || any(vapply(d[keys],function(x)any(trimws(as.character(x))==""),logical(1))))
    fail("dataset","STUDYID / USUBJID 存在缺失值，请补全受试者标识后重新上传。")
  dup <- duplicated(d[keys])
  if (any(dup)) fail("dataset",paste0("受试者编号重复，例如 ",paste(head(d$USUBJID[dup],3),collapse="、"),
    "。基线分析需要每人一行的 ADSL，请检查上传文件。"))
  if (!is.null(cfg$filter) && !identical(cfg$filter,"")) {
    if (!scalar_text(cfg$filter) || !cfg$filter %in% names(d)) fail("filter","人群标志不在当前数据中，请重新选择或清空。")
    if (!scalar_text(cfg$filter_value)) fail("filter-value",paste0("已选择人群标志 ",cfg$filter,"，请填写纳入值，例如 Y。"))
    keep <- !is.na(d[[cfg$filter]]) & as.character(d[[cfg$filter]])==cfg$filter_value
    if (!any(keep)) fail("filter-value",paste0(cfg$filter," = ",cfg$filter_value,
      " 未匹配任何受试者。该变量可用值：",paste(head(unique(as.character(na.omit(d[[cfg$filter]]))),10),collapse="、"),
      "；请修改纳入值或清空人群标志。"))
    d <- d[keep,,drop=FALSE]
  }
  if (!nrow(d)) fail("dataset","数据文件没有受试者记录，请上传非空 ADSL。")
  if (anyNA(d[[cfg$group]]) || any(trimws(as.character(d[[cfg$group]]))==""))
    fail("group",paste0("分组变量 ",cfg$group," 含缺失值。请选择完整的分组变量，或修复源数据。"))
  cont <- unlist(cfg$continuous); cat <- unlist(cfg$categorical)
  if (!length(c(cont,cat))) fail("continuous","连续变量和分类变量至少选择一项。")
  overlap <- intersect(cont,cat)
  if (length(overlap)) fail("categorical",paste0(paste(overlap,collapse="、")," 同时被选为连续和分类变量，请只保留一种类型。"))
  if (cfg$group %in% c(cont,cat)) fail(if(cfg$group %in% cont)"continuous" else "categorical",
    paste0(cfg$group," 已用于治疗分组，请从基线变量列表中移除。"))
  if (!is.numeric(cfg$digits)||length(cfg$digits)!=1||is.na(cfg$digits)||
      cfg$digits<0||cfg$digits>5||cfg$digits!=floor(cfg$digits))
    fail("digits","小数位数必须为 0–5 之间的整数。")
  stats <- unlist(cfg$statistics)
  if (length(cont) && (!length(stats)||!all(stats %in% c("mean","median","range"))))
    fail("statistics","已选择连续变量，请至少勾选一种有效的连续统计量。")
  groups <- sort(unique(as.character(d[[cfg$group]])))
  if (length(groups)>8) fail("group",paste0(cfg$group," 有 ",length(groups)," 个组，当前最多支持 8 组，请选择治疗组变量。"))
  order <- unlist(cfg$group_order)
  if (length(order) && (!setequal(order,groups)||anyDuplicated(order)))
    fail("group-order",paste0("请将以下组名各填写一次，使用英文逗号分隔：",paste(groups,collapse=","),"；或留空自动排序。"))
  orders <- cfg$category_orders
  if (!is.null(orders) && (!is.list(orders)||(length(orders) && is.null(names(orders)))))
    fail("category-orders",'类别顺序必须为 JSON 对象，例如 {"SEX":["F","M"]}。')
  if (length(setdiff(names(orders),cat))) fail("category-orders",
    paste0("类别顺序包含未选中的分类变量：",paste(setdiff(names(orders),cat),collapse="、"),"。请删除对应设置或选择该变量。"))
  for (v in cont) {
    if (!is.numeric(d[[v]])) fail("continuous",paste0(v," 不是数值型变量。请移到分类变量，或修复源数据中的非数值内容。"))
    if (any(!is.finite(d[[v]]) & !is.na(d[[v]]))) fail("continuous",paste0(v," 含 Inf 等非有限值，请修复源数据。"))
  }
  for (v in cat) {
    levels <- sort(unique(as.character(na.omit(d[[v]]))))
    if(length(levels)>50) fail("categorical",paste0(v," 超过 50 个类别。请确认是否应作为连续变量。"))
    order <- unlist(orders[[v]])
    if (length(order) && (!setequal(order,levels)||anyDuplicated(order)))
      fail("category-orders",paste0(v," 的类别顺序不匹配。请将以下值各填写一次：",paste(levels,collapse="、"),"；或删除该变量的顺序设置。"))
  }
  invisible(TRUE)
}
