(function () {
  const zhToEn = {
    "01  基线特征":"Baseline", "02  生存分析":"Survival", "03  AE 统计":"Adverse Event", "04  剂量决策":"Dose Escalation",
    "01  数据来源":"01  Data Source", "01  生存分析数据":"01  Survival Data", "02  分析配置":"02  Analysis Setup",
    "02  终点与治疗组":"02  Endpoints and Treatment Groups", "03  Cox 调整变量":"03  Cox Covariates",
    "03  AE 统计":"03  AE Summary", "04  剂量决策":"04  Dose Decision", "BOIN 决策表":"BOIN Decision Table",
    "mTPI 当前剂量":"mTPI", "基线特征分析":"Baseline", "生存分析":"Survival",
    "AE 统计":"Adverse Event", "剂量决策":"Dose Escalation", "ANALYSIS / BASELINE":"ANALYSIS / BASELINE",
    "●  本地工作空间":"●  Local Workspace", "重启服务并刷新":"RESTART", "刷新":"Refresh", "EN/中文":"EN/中文",
    "重载已保存的代码。页面选择会重置，已保存的数据和结果保留。":"Reload saved code. Page selections will reset; saved data and results will be retained.",
    "加载演示 ADSL":"Load Demo ADSL", "加载演示 ADAE + ADSL":"Load Demo ADAE + ADSL",
    "加载演示 ADTTE + ADSL":"Load Demo ADTTE + ADSL", "移除 ADSL":"Remove ADSL",
    "ADSL 数据文件":"ADSL Data File", "ADAE 数据文件":"ADAE Data File", "ADTTE 数据文件":"ADTTE Data File",
    "ADSL 安全性分析人群（推荐）":"ADSL Safety Population (Recommended)",
    "用于准确计算各组分母；拖入文件，或点击上传":"For accurate group denominators; drop a file here or click to upload",
    "ADAE variables（可选）":"ADAE variables (optional)", "ADSL variables（可选）":"ADSL variables (optional)",
    "ADTTE variables（可选）":"ADTTE variables (optional)", "CSV / JSON · variable、label":"CSV / JSON · variable, label",
    "CSV / XPT / SAS7BDAT":"CSV / XPT / SAS7BDAT", "CSV / XPT / SAS7BDAT · 最大 100 MB":"CSV / XPT / SAS7BDAT · 100 MB max",
    "拖入文件，或点击上传":"Drop a file here or click to upload", "尚未加载数据。演示数据由固定种子生成，仅包含基线分析需要的示例变量。":"No ADSL loaded. Demo data use a fixed seed and include only variables needed for the baseline example.",
    "尚未加载 ADAE。":"No ADAE loaded.", "未加载 ADAE variables；预览表头不显示标签提示。":"No ADAE variables file loaded; preview headers will not show label tooltips.",
    "未加载 ADSL variables；预览表头不显示标签提示。":"No ADSL variables file loaded; preview headers will not show label tooltips.",
    "未提供 ADSL；暂以 ADAE 中出现的受试者作为分母。":"ADSL not provided; subjects appearing in ADAE will be used as the denominator.",
    "未加载变量字典；预览表头不显示标签提示。":"No variables file loaded; preview headers will not show label tooltips.",
    "清除变量字典":"Clear Variables File", "表格标题":"Table Title", "治疗分组":"Treatment Group",
    "ADAE 治疗分组":"ADAE Treatment Group", "ADSL 治疗分组":"ADSL Treatment Group",
    "组别顺序":"Group Order", "拖动方块调整组别顺序。选择治疗分组后自动载入该变量的取值。":"Drag the blocks to reorder groups. Values load automatically after you select a treatment-group variable.",
    "人群标志（留空使用全部受试者）":"Population Flag (leave blank to include everyone)", "纳入值":"Inclusion Value",
    "连续变量":"Continuous Variables", "分类变量（数值编码也可在此选择）":"Categorical Variables (numeric codes may also be selected)",
    "连续统计量":"Continuous Statistics", "均值（SD）":" Mean (SD)", "中位数（Q1，Q3）":" Median (Q1, Q3)",
    "最小值–最大值":" Min–Max", "小数位数":"Decimal Places", "显示总体列":" Show Overall Column",
    "统计与显示设置":"Statistics and Display Settings", "类别顺序 JSON（可选，例如 {\"SEX\":[\"F\",\"M\"]}）":"Category Order JSON (optional, e.g. {\"SEX\":[\"F\",\"M\"]})",
    "生成基线特征→":"Generate Baseline Table →", "分析结果":"Analysis Results", "待生成":"Not Generated",
    "基线分析":"Baseline Analysis", "生存分析":"Survival Analysis", "不良事件分析":"Adverse Event Analysis",
    "点击生成后开始分析":"Click Generate to run the analysis", "数据预览":"Data Preview", "ADAE 数据预览":"ADAE Data Preview",
    "ADTTE 数据预览":"ADTTE Data Preview", "每页 10 行；预览不将完整数据集传到浏览器。":"10 rows per page. The full dataset is not sent to the browser.",
    "表头可悬停查看变量标签；每页 10 行。":"Hover over column headers to view variable labels; 10 rows per page.",
    "拖动方块调整组别顺序。选择治疗分组后自动载入该变量的取值。":"Drag the blocks to reorder groups. Group values load automatically when you select a treatment variable.",
    "先选择治疗分组变量":"Select a treatment-group variable first", "未加载 ADSL variables；预览表头不显示标签提示。":"No ADSL variables file loaded; preview headers will not show label tooltips.",
    "已加载":"Loaded", "待生成":"Not Generated", "已完成":"Complete", "分析失败":"Analysis Failed",
    "排队中":"Queued", "计算中":"Running", "输入未就绪":"Inputs Not Ready", "系统异常":"System Error",
    "02 终点与治疗组":"02 Endpoints and Treatment Groups", "分析终点":"Endpoints", "参考组 / 比较组":"Reference / Comparison Groups",
    "参考组（HR 分母）":"Reference Group (HR denominator)", "比较组（HR 分子）":"Comparison Group (HR numerator)",
    "仅分析选定的两个治疗组。ADSL: 前缀表示来自可选 ADSL 的变量。":"Only the two selected treatment groups are analyzed. The ADSL: prefix identifies variables from the optional ADSL file.",
    "时间、事件和筛选设置":"Time, Event, and Filter Settings", "终点代码变量":"Endpoint Code Variable", "分析时间变量":"Analysis Time Variable",
    "事件 / 删失变量":"Event / Censoring Variable", "事件值 / 删失值（明确指定）":"Event Value / Censoring Values (specify explicitly)",
    "事件值":"Event Value", "删失值，多值用英文逗号分隔":"Censoring Values (separate multiple values with commas)",
    "源时间单位 / 图表时间单位":"Source Time Unit / Display Unit", "人群标志 = 纳入值（可选）":"Population Flag = Inclusion Value (optional)",
    "分析记录标志 = 纳入值（可选）":"Analysis Record Flag = Inclusion Value (optional)", "生成生存分析 →":"Generate Survival Analysis →",
    "必须选择分析计划规定的基线协变量。调整模型使用完整病例，并报告排除人数。":"Select baseline covariates specified in the analysis plan. The adjusted model uses complete cases and reports exclusions.",
    "内置固定种子生成的精简合成数据 · 240 名受试者 · OS / PFS":"Compact synthetic data generated with a fixed seed · 240 subjects · OS / PFS",
    "表头可悬停查看变量标签；每页 10 行。":"Hover over column headers to view variable labels; 10 rows per page.",
    "不良事件术语（优先选择 AEDECOD）":"Adverse Event Term (prefer AEDECOD)", "毒性分级（优先选择 AETOXGR）":"Toxicity Grade (prefer AETOXGR)",
    "筛选与汇总设置":"Filtering and Summary Settings", "治疗相关性变量（留空不筛选）":"Treatment-Relatedness Variable (leave blank for no filter)",
    "治疗相关性纳入值（逗号分隔；如 Y）":"Treatment-Relatedness Values (comma-separated, e.g. Y)",
    "治疗期间出现标志（留空不筛选）":"Treatment-Emergent Flag (leave blank for no filter)", "纳入值（逗号分隔；如 Y）":"Inclusion Values (comma-separated, e.g. Y)",
    "严重不良事件标志（可选）":"Serious Adverse Event Flag (optional)", "严重事件纳入值":"Serious Event Values",
    "事件处置（用于剂量降低 / 中断 / 终止行，可选）":"Action Taken (used for dose reduction/interruption/discontinuation rows; optional)",
    "死亡标志（可选）":"Death Flag (optional)", "死亡标志纳入值":"Death Flag Values", "安全性分析分母（上传 ADSL 后启用）":"Safety Population Denominator (enabled after ADSL upload)",
    "ADSL 人群标志（可选）":"ADSL Population Flag (optional)", "ADSL 纳入值":"ADSL Inclusion Value",
    "事件术语显示阈值（任一组任何级别发生率，%）":"Event Term Display Threshold (any-grade incidence in either group, %)",
    "重度事件分级界值":"Severe Event Grade Cutoff", "生成 AE 统计→":"Generate AE Summary →", "不良事件汇总":"Adverse Event Summary",
    "分母优先采用上传的 ADSL 安全性分析人群；未上传 ADSL 时，将使用 ADAE 中出现的受试者作为分母。":"The uploaded ADSL safety population is preferred as the denominator. Without ADSL, subjects appearing in ADAE are used.",
    "生成 OS / PFS 演示数据":"Load OS / PFS Demo Data", "演示 ADSL":"Demo ADSL", "移除 ADSL":"Remove ADSL",
    "BOIN 数学原理与参数":"BOIN Method and Parameters", "mTPI 数学原理与参数":"mTPI Method and Parameters",
    "BOIN 用当前剂量观察到的 DLT 率 x/n，与由目标及可接受界限推导出的升级、降级阈值比较。":"BOIN compares the observed DLT rate x/n at the current dose with escalation and de-escalation thresholds derived from the target and acceptable bounds.",
    "φ 是目标 DLT 概率；φ1 是认为需要考虑升级的低毒界限；φ2 是认为需要考虑降级的高毒界限。需满足 0 < φ1 < φ < φ2 < 1。":"φ is the target DLT probability; φ1 is the lower bound for considering escalation; φ2 is the upper bound for considering de-escalation. Require 0 < φ1 < φ < φ2 < 1.",
    "x/n ≤ λe：E，升级":"x/n ≤ λe: E, escalate", "λe < x/n < λd：S，维持":"λe < x/n < λd: S, stay", "x/n ≥ λd：D，降级":"x/n ≥ λd: D, de-escalate",
    "DE 安全排除：至少 3 人时，使用 Beta(1,1) 先验；若 Pr(p > φ | x,n) > 0.95，排除当前及更高剂量。这里 p 为当前剂量真实 DLT 概率。":"DE safety exclusion: with at least 3 patients, use a Beta(1,1) prior. If Pr(p > φ | x,n) > 0.95, exclude the current and higher doses. Here p is the true DLT probability at the current dose.",
    "人数上限只决定预计算决策表显示的 n 范围；每格为该 n 与 DLT 数 x 对应的决策。":"The patient cap sets the n range shown in the precomputed table. Each cell gives the decision for that n and DLT count x.",
    "每个剂量独立使用二项似然和 Beta 先验更新毒性概率。输入 n 为该剂量已评估人数，x 为发生 DLT 人数。":"For each dose, a binomial likelihood and Beta prior update the toxicity probability independently. Here, n is the number evaluated at that dose and x is the number who experienced a DLT.",
    "目标 φ 与 epsilon 定义三个区间：":"The target φ and ε define three intervals:", "φ 是目标 DLT 概率；epsilon 是目标区间半宽，必须让 φ±epsilon 留在 (0,1) 内。平坦 Beta(1,1) 是演示使用的先验。":"φ is the target DLT probability. ε is the half-width of the target interval; φ ± ε must remain within (0, 1). This demo uses a uniform Beta(1,1) prior.",
    "UPM(I) = Pr(p ∈ I | x,n) / 区间宽度":"UPM(I) = Pr(p ∈ I | x,n) / Interval Width",
    "UI 的 UPM 最大：升级 E":"If UI has the highest UPM: escalate (E)", "EI 的 UPM 最大：维持 S":"If EI has the highest UPM: stay at the current dose (S)", "OI 的 UPM 最大：降级 D":"If OI has the highest UPM: de-escalate (D)",
    "每剂量 DLT 数据（单元格可编辑；预填值仅为演示示例）":"DLT Data by Dose (editable cells; preset values are examples only)",
    "若任一剂量 Pr(p > φ | x,n) > 0.95，则该剂量和更高剂量排除；最低剂量排除时建议停止。":"If any dose has Pr(p > φ | x,n) > 0.95, exclude that dose and all higher doses. If the lowest dose is excluded, stopping is recommended.",
    "曲线使用按样本量加权的单调 PAVA 拟合经验 DLT 率，帮助查看剂量趋势；标准 mTPI 的 UPM 决策仍只依赖当前剂量数据。":"The curve uses a sample-size-weighted monotone PAVA fit of observed DLT rates to show the dose trend. Standard mTPI UPM decisions still use only the current-dose data.",
    "BOIN 决策表":"BOIN Decision Table", "基于目标 DLT 率和上下毒性界限，预计算每个队列规模下的 E / S / D / DE 决策。":"Precompute E / S / D / DE decisions for each cohort size using the target DLT rate and toxicity bounds.",
    "目标 DLT 概率 φ（0–1）":"Target DLT Probability φ (0–1)", "下界 φ1（低于目标）":"Lower Bound φ1 (below target)", "上界 φ2（高于目标）":"Upper Bound φ2 (above target)",
    "每队列人数上限 n":"Maximum Cohort Size n", "生成 BOIN 决策表 →":"Generate BOIN Decision Table →", "mTPI 当前剂量分析":"mTPI Current-Dose Analysis",
    "按剂量顺序录入已评估人数和 DLT 数，再选取当前剂量。":"Enter the number evaluated and DLT count for each dose, then select the current dose.",
    "目标 DLT 概率 φ":"Target DLT Probability φ", "epsilon（目标等价区间半宽）":"epsilon (target interval half-width)",
    "每剂量 DLT 数据（单元格可编辑；预填值仅为演示示例）":"DLT Data by Dose (editable cells; preset values are examples only)",
    "样例不是临床试验数据；请替换为实际汇总后再解读。剂量按从低到高排序。":"These examples are not clinical trial data. Replace them with actual summaries before interpretation. Doses are ordered from low to high.",
    "剂量水平":"Dose Level", "已评估人数 n":"Number Evaluated n", "DLT 数 x":"DLT Count x", "添加剂量行":"Add Dose Row", "当前剂量":"Current Dose", "计算 mTPI 决策 →":"Calculate mTPI Decision →",
    "下载 Excel":"Download Excel", "下载 PNG":"Download PNG", "目标等价区间":"Target Equivalence Interval", "观察 DLT 率":"Observed DLT Rate", "加权单调拟合":"Weighted Monotone Fit",
    "剂量（由低到高）":"Dose (low to high)", "DLT 概率":"DLT Probability", "过低（升级）":"Underdosing (Escalate)", "目标（维持）":"Target (Stay)", "过高（降级）":"Overdosing (De-escalate)",
    "区间":"Interval", "区间范围":"Interval Range", "后验概率":"Posterior Probability", "剂量":"Dose", "观察率":"Observed Rate", "单调拟合率":"Monotone Fitted Rate", "后验均值":"Posterior Mean",
    "建议：停止":"Recommendation: Stop", "建议：升级":"Recommendation: Escalate", "建议：维持":"Recommendation: Stay", "建议：降级":"Recommendation: De-escalate",
    "建议：升阶":"Recommendation: Escalate", "建议：降阶":"Recommendation: De-escalate", "决策表已生成":"Decision table generated", "已完成 mTPI 分析":"mTPI analysis complete", "输入有误":"Invalid Input",
    "系统":"System", "ADSL 数据":"ADSL Data", "ADTTE 数据":"ADTTE Data", "终点变量":"Endpoint Variable", "分析终点":"Endpoints", "时间变量":"Time Variable", "删失变量":"Censoring Variable", "事件与删失编码":"Event and Censoring Codes", "时间单位":"Time Unit", "参考组 / 比较组":"Reference / Comparison Groups", "连续协变量":"Continuous Covariates", "分类协变量":"Categorical Covariates", "分析人群筛选":"Population Filter", "分析记录筛选":"Analysis Record Filter",
    "连续统计量":"Continuous Statistics", "分类变量":"Categorical Variables", "事件术语":"Event Term", "毒性分级":"Toxicity Grade", "严重事件标志":"Serious Event Flag", "事件处置":"Action Taken", "死亡标志":"Death Flag", "治疗相关性":"Treatment Relatedness", "治疗期间出现标志":"Treatment-Emergent Flag", "发生率阈值":"Incidence Threshold", "重度分级界值":"Severe Grade Cutoff",
    "参考组":"Reference Group", "比较组":"Comparison Group", "参考组 / 比较组":"Reference / Comparison Groups", "连续协变量":"Continuous Covariates", "分类协变量":"Categorical Covariates",
    "任何治疗相关不良事件":"Any treatment-related adverse event", "任何治疗相关严重不良事件":"Any treatment-related serious adverse event", "治疗相关不良事件发生率 ≥10% 的事件":"Treatment-related adverse events with incidence ≥10%", "贫血":"Anemia", "恶心":"Nausea", "疲劳":"Fatigue", "皮疹":"Rash", "嗜中性粒细胞计数降低":"Neutrophil count decreased",
    "导致剂量降低":"Leading to dose reduction", "导致给药中断":"Leading to dose interruption", "导致治疗终止":"Leading to treatment discontinuation", "导致死亡":"Leading to death",
    "下载 Word":"Download Word", "下载 CSV":"Download CSV", "下载 PDF":"Download PDF", "下载 JSON":"Download JSON", "已完成":"Complete", "失败":"Failed", "任务已提交。结果对应本次提交的配置。":"Task submitted. Results will correspond to this configuration.",
    "待生成":"Not Generated", "生成中":"Generating", "任务编号":"Task ID", "请检查以下位置：":"Please check the following fields:", "分析计划":"Analysis Plan",
    "高级设置":"Advanced Settings", "设置":"Settings", "生存分析结果":"Survival Analysis Results", "结果":"Results", "系统":"System",
    "连续统计量":"Continuous Statistics", "组别顺序（逗号分隔；留空自动排序）":"Group Order (comma-separated; leave blank to sort automatically)",
    "先选择治疗分组变量":"Select a treatment-group variable first", "未使用额外 ADSL":"No additional ADSL used",
    "ADSL: 前缀表示来自可选 ADSL 的变量。":"The ADSL: prefix identifies variables from the optional ADSL file.",
    "数据文件：":"Data File:", "数据字典已清除；可上传与当前 ADSL 对应的 variables 文件。":"Variables file cleared; upload a variables file matching the current ADSL.",
    "请先加载 ADSL，再上传对应的 variables 文件。":"Load ADSL before uploading its variables file.", "变量字典已清除；可上传与当前 ADSL 对应的 variables 文件。":"Variables file cleared; upload a variables file matching the current ADSL.",
    "纳入值（逗号分隔；如 Y）":"Inclusion Values (comma-separated, e.g. Y)", "已选择变量，请填写纳入值，多个值用逗号分隔。":"A variable is selected. Enter one or more inclusion values, separated by commas.",
    "已选择 ADSL 人群标志，请填写纳入值，例如 Y。":"An ADSL population flag is selected. Enter the inclusion value, such as Y.",
    "尚未加载 ADSL。演示数据由固定种子生成，仅包含基线分析需要的示例变量。":"No ADSL loaded. Demo data use a fixed seed and include only variables needed for the baseline example.",
    "未加载变量字典；预览表头不显示标签提示。":"No variables file loaded; preview headers will not show label tooltips.",
    "数据预览":"Data Preview", "分析结果":"Analysis Results", "统计与显示设置":"Statistics and Display Settings", "筛选与汇总设置":"Filtering and Summary Settings",
    "baseline":"Baseline", "请先加载 ADTTE。":"Load ADTTE first.", "请选择治疗分组变量。":"Select a treatment-group variable.", "请选择终点代码变量。":"Select an endpoint-code variable.",
    "请选择分析时间变量。":"Select a time variable.", "请选择事件 / 删失变量。":"Select an event/censoring variable.", "参考组和比较组必须不同。":"The reference and comparison groups must be different.",
    "Adjusted Cox PH 回归":"Adjusted Cox PH Regression", "HR 方向：":"HR direction: ", "排除其他治疗组记录":"records from other treatment groups were excluded",
    "阴影为 95% CI，十字为删失标记。":"Shading shows the 95% CI; crosses mark censored observations.", "纳入":"Included ", "人，事件":" subjects; events ", "因协变量缺失排除":"; excluded for missing covariates: ",
    "PH 比例风险假设检验（Schoenfeld）":"Proportional Hazards Assumption Test (Schoenfeld)", "PH 检验 p 值不是治疗效应 p 值。较小值提示可能违反比例风险假设；需结合诊断图与分析计划进一步评估。":"The PH test p-value is not a treatment-effect p-value. A small value may indicate a violation of the proportional hazards assumption; review diagnostic plots and the analysis plan.",
    "调整模型使用所选协变量完整的病例。森林图展示 Cox 模型系数，不是亚组治疗效应。":"The adjusted model uses complete cases for selected covariates. The forest plot shows Cox model coefficients, not subgroup treatment effects.",
    "分母优先采用上传的 ADSL 安全性分析人群；未上传 ADSL 时，将使用 ADAE 中出现的受试者作为分母。":"The uploaded ADSL safety population is preferred as the denominator. Without ADSL, subjects appearing in ADAE are used.",
    "ADAE 文件读取失败，请检查文件格式。":"Could not read the ADAE file. Check the file format.", "ADSL 文件读取失败，请检查文件格式。":"Could not read the ADSL file. Check the file format.",
    "文件读取失败，请检查格式。":"Could not read the file. Check its format.", "请先上传 ADAE 或加载合成演示数据。":"Upload ADAE or load the synthetic demo data first.",
    "请先上传 ADSL 数据或加载演示 ADSL。":"Upload ADSL or load the ADSL demo first.", "请先上传 ADSL 或加载演示 ADSL。":"Upload ADSL or load the ADSL demo first.",
    "请选择治疗分组变量，例如 TRT01P。":"Select a treatment-group variable, such as TRT01P.", "连续变量和分类变量至少选择一项。":"Select at least one continuous or categorical variable.",
    "已选择":"Selected", "请选择":"Select ", "变量。":" variable.", "请输入":"Enter ", "之间的整数。":" as an integer.",
    "生成失败":"Generation Failed", "输入未就绪":"Inputs Not Ready", "结果显示失败，请检查服务日志。":"Could not display results. Check the service log.",
    "结果获取失败，请检查服务日志。":"Could not retrieve results. Check the service log.", "页面选择会重置，已保存的数据和结果保留。":"Page selections reset; saved data and results are retained.",
    "当前剂量可评估人数 n":"Number evaluable at current dose n", "当前剂量评估人数 n":"Number evaluated at current dose n", "DLT 人数 x":"Number of DLTs x",
    "升级阈值 λe":"Escalation Threshold λe", "降级阈值 λd":"De-escalation Threshold λd", "DE 安全规则":"DE Safety Rule", "DLT 人数 x / 可评估人数 n":"Number of DLTs x / Number Evaluable n",
    "目标 φ":"Target φ", "下界 φ1":"Lower Bound φ1", "上界 φ2":"Upper Bound φ2", "目标 DLT 率":"Target DLT Rate", "剂量":"Dose", "剂量水平":"Dose Level",
    "剂量 1":"Dose 1", "剂量 2":"Dose 2", "剂量 3":"Dose 3", "停药":"Stop", "继续":"Continue", "升级":"Escalate", "降级":"De-escalate", "维持":"Stay",
    "任一治疗相关不良事件":"Any treatment-related adverse event", "任何治疗相关严重不良事件":"Any treatment-related serious adverse event",
    "治疗相关不良事件发生率 ≥10% 的事件":"Treatment-related adverse events with incidence ≥10%", "≥10% 发生率事件":"Events with incidence ≥10%",
    "Leading to dose reduction":"Leading to dose reduction", "Leading to dose interruption":"Leading to dose interruption", "Leading to treatment discontinuation":"Leading to treatment discontinuation",
    "演示数据":"Demo data", "未加载":"Not loaded", "加载失败":"Failed to load", "请先":"Please first ", "或加载":" or load ", "数据。":" data.",
    "工作空间":"Workspace", "清除":"Clear", "生成":"Generate", "上传":"Upload", "下载":"Download", "计算":"Calculate", "运行":"Run", "停止":"Stop"
  };

  const enToZh = Object.fromEntries(Object.entries(zhToEn).map(function (entry) { return [entry[1], entry[0]]; }));
  const dynamicRules = [
    [/^演示 ADSL · (\d+) 名受试者 · (\d+) 个变量$/, "Demo ADSL · $1 subjects · $2 variables"],
    [/^演示 ADSL · (\d+) 名受试者$/, "Demo ADSL · $1 subjects"],
    [/^演示 ADAE · (\d+) 条事件记录$/, "Demo ADAE · $1 event records"],
    [/^演示 ADTTE · (\d+) 条记录 · OS \/ PFS$/, "Demo ADTTE · $1 records · OS / PFS"],
    [/^(.+) · (\d+) 名受试者 · (\d+) 个变量$/, "$1 · $2 subjects · $3 variables"],
    [/^(.+) · (\d+) 条事件记录 · (\d+) 个变量$/, "$1 · $2 event records · $3 variables"],
    [/^(.+) · (\d+) 名受试者$/, "$1 · $2 subjects"],
    [/^(.+) · 已加载 (\d+) 个变量标签$/, "$1 · $2 variable labels loaded"],
    [/^R 正在生成(.+)…$/, "R is generating $1…"],
    [/^纳入 (\d+) 人，事件 (\d+)，因协变量缺失排除 (\d+) 人。$/, "$1 subjects included, $2 events, and $3 excluded for missing covariates."],
    [/^排队中$/, "Queued"], [/^计算中$/, "Running"],
    [/^当前剂量 (.+)：(\d+)\/(\d+) DLT；后验均值 (.+)，95% CrI (.+)–(.+)；Pr\(p > φ\)=(.+)。$/, "Current dose $1: $2/$3 DLT; posterior mean $4, 95% CrI $5–$6; Pr(p > φ)=$7."],
    [/^第 (\d+) 行$/, "Row $1"],
    [/^建议：(升阶|升阶|升级|维持|降阶|降级|停止)(.*)$/, function (_, action, rest) { return ({"升阶":"Recommendation: Escalate", "升级":"Recommendation: Escalate", "维持":"Recommendation: Stay", "降阶":"Recommendation: De-escalate", "降级":"Recommendation: De-escalate", "停止":"Recommendation: Stop"}[action] || "Recommendation") + rest.replace(" → ", " → "); }]
  ];
  const reverseDynamicRules = [
    [/^Demo ADSL · (\d+) subjects · (\d+) variables$/, "演示 ADSL · $1 名受试者 · $2 个变量"],
    [/^Demo ADSL · (\d+) subjects$/, "演示 ADSL · $1 名受试者"],
    [/^Demo ADAE · (\d+) event records$/, "演示 ADAE · $1 条事件记录"],
    [/^Demo ADTTE · (\d+) records · OS \/ PFS$/, "演示 ADTTE · $1 条记录 · OS / PFS"],
    [/^(.+) · (\d+) subjects · (\d+) variables$/, "$1 · $2 名受试者 · $3 个变量"],
    [/^(.+) · (\d+) event records · (\d+) variables$/, "$1 · $2 条事件记录 · $3 个变量"],
    [/^(.+) · (\d+) subjects$/, "$1 · $2 名受试者"],
    [/^(.+) · (\d+) variable labels loaded$/, "$1 · 已加载 $2 个变量标签"],
    [/^R is generating (.+)…$/, "R 正在生成$1…"],
    [/^(.+) subjects included, (.+) events, and (.+) excluded for missing covariates\.$/, "纳入 $1 人，事件 $2，因协变量缺失排除 $3 人。"],
    [/^Current dose (.+): (.+)\/(.+) DLT; posterior mean (.+), 95% CrI (.+)–(.+); Pr\(p > φ\)=(.+)\.$/, "当前剂量 $1：$2/$3 DLT；后验均值 $4，95% CrI $5–$6；Pr(p > φ)=$7."],
    [/^Row (\d+)$/, "第 $1 行"]
  ];

  function translate(text, language) {
    const dictionary = language === "en" ? zhToEn : enToZh;
    if (dictionary[text]) return dictionary[text];
    if (language === "en") {
      for (const rule of dynamicRules) {
        if (rule[0].test(text)) return text.replace(rule[0], rule[1]);
      }
      if (text.endsWith("选项")) {
        const base = text.slice(0, -2);
        if (zhToEn[base]) return zhToEn[base] + " options";
      }
      for (const key of Object.keys(zhToEn).sort(function (a, b) { return b.length - a.length; })) {
        if (key.length >= 4 && text.startsWith(key + "：")) return zhToEn[key] + ":" + text.slice(key.length + 1);
      }
    } else {
      for (const rule of reverseDynamicRules) {
        if (rule[0].test(text)) return text.replace(rule[0], rule[1]);
      }
      if (text.endsWith(" options")) {
        const base = text.slice(0, -8);
        const match = Object.entries(zhToEn).find(function (entry) { return entry[1] === base; });
        if (match) return match[0] + "选项";
      }
    }
    return text;
  }

  function translateTree(root, language) {
    if (!root) return;
    if (root.nodeType === Node.TEXT_NODE) {
      const trimmed = root.nodeValue.trim();
      if (trimmed && root.parentElement && !root.parentElement.closest("script,style,textarea,input,.nav,.subnav,#page-title")) {
        const translated = translate(trimmed, language);
        if (translated !== trimmed) root.nodeValue = root.nodeValue.replace(trimmed, translated);
      }
      return;
    }
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    let node;
    while ((node = walker.nextNode())) {
      if (!node.parentElement || node.parentElement.closest("script,style,textarea,input,.variable-option,.order-chip,.nav,.subnav,#page-title,#preview,#ae-preview,#sv-preview")) continue;
      const original = node.nodeValue;
      const trimmed = original.trim();
      if (!trimmed) continue;
      const translated = translate(trimmed, language);
      if (translated !== trimmed) node.nodeValue = original.replace(trimmed, translated);
    }
    const elements = root.nodeType === Node.ELEMENT_NODE ? [root].concat(Array.from(root.querySelectorAll("[title],[placeholder],[aria-label]"))) : [];
    elements.forEach(function (element) {
      ["title", "placeholder", "aria-label"].forEach(function (attribute) {
        const value = element.getAttribute(attribute);
        if (value) {
          const translated = translate(value, language);
          if (translated !== value) element.setAttribute(attribute, translated);
        }
      });
    });
  }

  let currentLanguage = "en";
  window.setAppLanguage = function (language) {
    currentLanguage = language === "zh" ? "zh" : "en";
    document.documentElement.lang = currentLanguage === "en" ? "en" : "zh-CN";
    document.documentElement.dataset.language = currentLanguage;
    translateTree(document.body, currentLanguage);
  };

  const observer = new MutationObserver(function (mutations) {
    mutations.forEach(function (mutation) {
      if (mutation.type === "characterData") translateTree(mutation.target, currentLanguage);
      mutation.addedNodes && mutation.addedNodes.forEach(function (node) {
        if (node.nodeType === Node.ELEMENT_NODE || node.nodeType === Node.TEXT_NODE) translateTree(node, currentLanguage);
      });
      if (mutation.type === "attributes") translateTree(mutation.target, currentLanguage);
    });
  });
  observer.observe(document.documentElement, {subtree:true,childList:true,characterData:true,attributes:true,attributeFilter:["title","placeholder","aria-label"]});
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", function () { window.setAppLanguage("en"); });
  else window.setAppLanguage("en");
})();
