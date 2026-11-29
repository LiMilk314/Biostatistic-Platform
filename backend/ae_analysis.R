# Adverse-event incidence summary. Counts are unique subjects, not event records.
source("backend/validation.R", encoding="UTF-8")

validate_ae <- function(ae, adsl, cfg) {
  fail <- input_error
  required <- c("group", "term", "grade")
  for (key in required) {
    v <- cfg[[key]]
    if (is.null(v) || length(v) != 1L || is.na(v) || !nzchar(v))
      fail(paste0("ae-", key), paste0("请选择", switch(key, group="治疗分组", term="不良事件术语", grade="毒性分级"), "变量。"))
    if (!v %in% names(ae)) fail(paste0("ae-", key), paste0("变量 ", v, " 不在 ADAE 数据中，请重新选择。"))
  }
  if (!"USUBJID" %in% names(ae)) fail("ae-data", "ADAE 缺少 USUBJID。")
  if (anyNA(ae$USUBJID) || any(trimws(as.character(ae$USUBJID)) == "")) fail("ae-data", "ADAE 的 USUBJID 存在缺失值。")
  for (key in c("relation", "emergent", "serious", "action", "death")) {
    v <- cfg[[key]]
    if (!is.null(v) && nzchar(v) && !v %in% names(ae))
      fail(paste0("ae-", key), paste0("变量 ", v, " 不在 ADAE 数据中，请重新选择或清空。"))
  }
  for (pair in list(c("relation", "relation_values"), c("emergent", "emergent_values"),
                    c("serious", "serious_values"), c("death", "death_values"))) {
    if (!is.null(cfg[[pair[1]]]) && nzchar(cfg[[pair[1]]]) && !length(unlist(cfg[[pair[2]]])))
      fail(paste0("ae-", gsub("_", "-", pair[2])), paste0("已选择 ", cfg[[pair[1]]], "，请填写至少一个纳入值。"))
  }
  if (!is.null(adsl)) {
    if (!"USUBJID" %in% names(adsl)) fail("ae-adsl", "ADSL 缺少 USUBJID，无法计算安全性分析分母。")
    if (anyNA(adsl$USUBJID) || any(trimws(as.character(adsl$USUBJID)) == "")) fail("ae-adsl", "ADSL 的 USUBJID 存在缺失值。")
    if (is.null(cfg$adsl_group) || !cfg$adsl_group %in% names(adsl))
      fail("ae-adsl-group", "请在 ADSL 中选择治疗分组变量。")
    if (!is.null(cfg$adsl_filter) && nzchar(cfg$adsl_filter) && !cfg$adsl_filter %in% names(adsl))
      fail("ae-adsl-filter", "ADSL 人群标志变量不存在，请重新选择或清空。")
    keys <- intersect(c("STUDYID", "USUBJID"), names(adsl))
    if (anyDuplicated(adsl[keys])) fail("ae-adsl", "ADSL 中受试者标识重复；安全性分母要求每名受试者一行。")
  }
  if (!is.numeric(cfg$threshold) || length(cfg$threshold) != 1L || is.na(cfg$threshold) || cfg$threshold < 0 || cfg$threshold > 100)
    fail("ae-threshold", "发生率阈值请输入 0–100 之间的百分比数值。")
  if (!is.numeric(cfg$grade_cutoff) || length(cfg$grade_cutoff) != 1L || is.na(cfg$grade_cutoff) || cfg$grade_cutoff < 1 || cfg$grade_cutoff > 5 || cfg$grade_cutoff != floor(cfg$grade_cutoff))
    fail("ae-grade-cutoff", "重度事件分级界值请输入 1–5 之间的整数。")
  invisible(TRUE)
}

ae_analysis <- function(ae, cfg, adsl=NULL) {
  validate_ae(ae, adsl, cfg)
  value <- function(d, key) if (is.null(cfg[[key]])) rep(NA_character_, nrow(d)) else as.character(d[[cfg[[key]]]])
  id_keys <- if ("STUDYID" %in% names(ae) && (is.null(adsl) || "STUDYID" %in% names(adsl))) c("STUDYID","USUBJID") else "USUBJID"
  subject_id <- function(d) do.call(paste,c(lapply(d[id_keys],as.character),sep="\r"))
  ae$.id <- subject_id(ae)
  ae$.arm <- as.character(ae[[cfg$group]])
  ae$.term <- as.character(ae[[cfg$term]])
  ae$.grade <- suppressWarnings(as.numeric(as.character(ae[[cfg$grade]])))
  ae_all <- ae
  if (anyNA(ae$.arm) || any(!nzchar(ae$.arm))) input_error("ae-group", "ADAE 治疗分组存在缺失值，请修正或重新选择变量。")
  if (anyNA(ae$.term) || any(!nzchar(ae$.term))) input_error("ae-term", "事件术语变量含缺失值，请修正源数据。")
  if (any(!is.na(ae[[cfg$grade]]) & is.na(ae$.grade))) input_error("ae-grade", paste0(cfg$grade, " 必须为可识别的数字分级。"))

  if (!is.null(cfg$emergent) && nzchar(cfg$emergent)) {
    keep <- tolower(value(ae, "emergent")) %in% tolower(unlist(cfg$emergent_values))
    ae <- ae[keep,,drop=FALSE]
  }
  if (!is.null(cfg$relation) && nzchar(cfg$relation)) {
    rel <- tolower(value(ae, "relation"))
    selected <- unlist(cfg$relation_values)
    ae <- ae[rel %in% tolower(selected),,drop=FALSE]
  }
  if (!nrow(ae)) input_error("ae-emergent", "筛选后没有不良事件记录；请检查 TEAE / 相关性纳入值。")

  arms <- sort(unique(ae$.arm))
  if (!is.null(adsl)) {
    pop <- adsl
    if (!is.null(cfg$adsl_filter) && nzchar(cfg$adsl_filter)) {
      if (is.null(cfg$adsl_filter_value) || !nzchar(cfg$adsl_filter_value)) input_error("ae-adsl-filter-value", "已选 ADSL 人群标志，请填写纳入值，例如 Y。")
      pop <- pop[!is.na(pop[[cfg$adsl_filter]]) & as.character(pop[[cfg$adsl_filter]]) == cfg$adsl_filter_value,,drop=FALSE]
    }
    pop$.id <- subject_id(pop); pop$.arm <- as.character(pop[[cfg$adsl_group]])
    denominator_source <- "ADSL 安全性分析人群"
  } else {
    pop <- unique(ae_all[c(".id", ".arm")])
    denominator_source <- "ADAE 中出现的受试者（未提供 ADSL；可能不含无 AE 受试者）"
  }
  # ADSL is authoritative for treatment arms and therefore retains arms with zero events.
  arms <- sort(unique(pop$.arm[!is.na(pop$.arm) & nzchar(pop$.arm)]))
  if (length(arms) > 8L) input_error("ae-group", "当前最多支持 8 个治疗组，请选择合适的治疗分组变量。")
  if (!is.null(cfg$group_order) && length(unlist(cfg$group_order))) {
    ord <- unlist(cfg$group_order)
    if (anyDuplicated(ord) || !setequal(arms, ord)) input_error("ae-order", paste0("组别顺序应完整列出：", paste(arms, collapse=", "), "。"))
    arms <- ord
  }
  if (anyDuplicated(pop$.id)) input_error("ae-adsl", "同一受试者在多个治疗组出现，无法确定安全性分母。")
  den <- vapply(arms, function(g) sum(pop$.arm == g, na.rm=TRUE), integer(1))
  if (any(den == 0L)) input_error("ae-adsl-group", paste0("以下组在 ADSL 分母中没有受试者：", paste(arms[den == 0L], collapse="、"), "。请检查治疗组映射和人群筛选。"))
  ae <- ae[ae$.id %in% pop$.id & ae$.arm %in% arms,,drop=FALSE]
  if (!nrow(ae)) input_error("ae-adsl-filter", "ADSL 人群筛选后没有匹配的 ADAE 事件记录。")

  fmt <- function(ids, g) {
    n <- length(unique(ids)); d <- den[[g]]
    paste0(n, " (", formatC(100*n/d, format="f", digits=1), ")")
  }
  count <- function(z, g) unique(z$.id[z$.arm == g])
  rows <- list()
  add <- function(label, values, section=FALSE, indent=FALSE) rows[[length(rows)+1L]] <<- list(label=label, values=unname(as.list(values)), section=section, indent=indent)
  any_ids <- lapply(arms, function(g) count(ae, g))
  any_total <- unlist(lapply(arms, function(g) c(fmt(unique(ae$.id[ae$.arm==g]),g),
    fmt(unique(ae$.id[ae$.arm==g & !is.na(ae$.grade) & ae$.grade>=cfg$grade_cutoff]),g))))
  add("任何治疗相关不良事件", any_total, TRUE)
  action <- if (is.null(cfg$action) || !nzchar(cfg$action)) rep(NA_character_, nrow(ae)) else toupper(value(ae, "action"))
  action_rule <- function(pattern) grepl(pattern, action)
  death <- if (is.null(cfg$death) || !nzchar(cfg$death)) rep(FALSE, nrow(ae)) else toupper(value(ae, "death")) %in% toupper(unlist(cfg$death_values))
  action_rows <- list(
    "导致剂量降低" = action_rule("REDUC"),
    "导致给药中断" = action_rule("INTERRUPT|WITHHOLD|PAUS"),
    "导致治疗终止" = action_rule("WITHDRAW|DISCONTINU"),
    "导致死亡" = death
  )
  has_action <- !is.null(cfg$action) && nzchar(cfg$action)
  for (lab in names(action_rows)) {
    keep <- action_rows[[lab]]
    ids <- lapply(arms, function(g) unique(ae$.id[keep & ae$.arm == g]))
    add(lab, unlist(lapply(seq_along(arms), function(i) c(if (has_action) fmt(ids[[i]], arms[[i]]) else "—", "—"))), indent=TRUE)
  }
  if (!is.null(cfg$serious) && nzchar(cfg$serious)) {
    serious <- toupper(value(ae, "serious")) %in% toupper(unlist(cfg$serious_values))
    ids <- lapply(arms, function(g) unique(ae$.id[serious & ae$.arm == g]))
    add("任何治疗相关严重不良事件", unlist(lapply(seq_along(arms), function(i) c(fmt(ids[[i]], arms[[i]]), "—"))), TRUE)
  }
  add(paste0("治疗相关不良事件（任一组发生率 ≥", format(cfg$threshold, trim=TRUE), "%）"), rep("", length(arms)*2L), TRUE)
  for (term in sort(unique(ae$.term))) {
    sub <- ae[ae$.term == term,,drop=FALSE]
    any <- vapply(arms, function(g) length(unique(sub$.id[sub$.arm == g])), integer(1))
    incidence <- 100 * any / den[arms]
    if (max(incidence, na.rm=TRUE) < cfg$threshold) next
    severe <- vapply(arms, function(g) length(unique(sub$.id[sub$.arm == g & !is.na(sub$.grade) & sub$.grade >= cfg$grade_cutoff])), integer(1))
    values <- as.vector(rbind(vapply(seq_along(arms), function(i) fmt(unique(sub$.id[sub$.arm == arms[i]]), arms[i]), character(1)),
      vapply(seq_along(arms), function(i) fmt(unique(sub$.id[sub$.arm == arms[i] & !is.na(sub$.grade) & sub$.grade >= cfg$grade_cutoff]), arms[i]), character(1))))
    add(term, values, indent=TRUE)
  }
  headers <- unlist(lapply(seq_along(arms), function(i) paste0(arms[i], "\n(N=", den[[i]], ")\n", c("任何级别", paste0("≥", cfg$grade_cutoff, "级")))))
  list(title=if (is.null(cfg$title)||!nzchar(cfg$title)) "不良事件汇总" else cfg$title,
       headers=as.list(headers), rows=rows, footnote=paste0("数据按受试者计数；括号内为安全性分析人群中的百分比。分母来源：", denominator_source,
       if (is.null(cfg$adsl) || !nzchar(cfg$adsl)) "。严重不良事件和事件处置行按选择的 ADAE 标志变量统计；事件术语按任一组任何级别发生率阈值筛选。" else "。严重不良事件和事件处置行按选择的 ADAE 标志变量统计；事件术语按任一组任何级别发生率阈值筛选。"))
}
