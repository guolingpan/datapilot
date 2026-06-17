# ads.ads_bi_click_task_finish_data_1d

## 业务说明

**定义**：统计每日用户看剧任务的转化漏斗，面向任务激励业务场景

**使用场景**：运营和产品人员使用。用于分析看剧任务的参与度与各进度完成率，优化激励策略和任务难度


### 指标含义

- `reg_unt` — 当日注册用户数（按用户ID去重）
- `enter_task_page_unt` — 进入任务页（触发奖励展示）的用户数
- `click_unt` — 点击“看剧”任务的用户数
- `finish_1_unt` — 看剧任务进度达到20的用户数
- `finish_2_unt` — 看剧任务进度达到120的用户数
- `finish_3_unt` — 看剧任务进度达到300的用户数
- `finish_4_unt` — 看剧任务进度达到480的用户数
- `finish_5_unt` — 看剧任务进度达到900的用户数
- `finish_6_unt` — 看剧任务进度达到1200的用户数
- `finish_7_unt` — 看剧任务进度达到1800的用户数


### 过滤条件含义

- `a.dt >= '2025-07-07'` → 限定业务上线或统计起始日期
- `event_name IN ('task_click', 'task_finish', 'reward_show')` → 仅筛选任务点击、完成及奖励展示事件


### 来源表作用

- `dim.dim_user_account_view` — 提供基础用户账户信息作为分析底表
- `dwd.dwd_flow_app_event_all_view` — 提供用户在App内的任务行为事件明细

---

文件：ads/ads_bi_click_task_finish_data_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：dt, platform, user_id, create_time
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -1, 'DAY') AND a.dt <= '${date_var}' AND a.dt >= '2025-07-07'

  [LEFT] 内联子查询 `b`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：dt >= DATE_ADD('${date_var}', -1, 'DAY') AND dt <= '${date_var}' AND event_name IN ('task_click', 'task_finish', 'reward_show')

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `reg_unt` = `COUNT(DISTINCT a.user_id) AS reg_unt`
  - `enter_task_page_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'reward_show' THEN b.user_id ELSE NULL END) AS enter_task_page_unt`
  - `click_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_click' AND task_name = 'watch_drama' THEN b.user_id ELSE NULL END) AS click_unt`
  - `finish_1_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 20 THEN b.user_id ELSE NULL END) AS finish_1_unt`
  - `finish_2_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 120 THEN b.user_id ELSE NULL END) AS finish_2_unt`
  - `finish_3_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 300 THEN b.user_id ELSE NULL END) AS finish_3_unt`
  - `finish_4_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 480 THEN b.user_id ELSE NULL END) AS finish_4_unt`
  - `finish_5_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 900 THEN b.user_id ELSE NULL END) AS finish_5_unt`
  - `finish_6_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 1200 THEN b.user_id ELSE NULL END) AS finish_6_unt`
  - `finish_7_unt` = `COUNT(DISTINCT CASE WHEN event_name = 'task_finish' AND completion_progress = 1800 THEN b.user_id ELSE NULL END) AS finish_7_unt`

**全部来源表**：dim.dim_user_account_view