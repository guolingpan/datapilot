# dwm.dwm_csum_user_episode_unlock_success_1d

## 业务说明

**定义**：统计用户每日剧集解锁成功及金币消耗情况，用于短剧消费分析。

**使用场景**：运营和内容团队使用，分析用户解锁频次与金币/赠币消耗，指导短剧定价、内容评估及促销策略。


### 指标含义

- `unlock_cnt` — 用户当天成功解锁剧集的总次数
- `coins` — 用户当天解锁剧集消耗的金币总额
- `bonus` — 用户当天解锁剧集消耗的赠币总额
- `fst_tm` — 用户当天首次成功解锁剧集的时间
- `lst_tm` — 用户当天末次成功解锁剧集的时间


### 过滤条件含义

- `a.event_name IN ('episode_unlock_success')` → 仅筛选剧集解锁成功事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP全量用户行为事件明细
- `episode_unlock_success` — 提供剧集解锁成功的事件明细
- `dim.dim_user_account_view` — 补充用户账户及设备等基础维度信息

---

文件：dwm/dwm_csum_user_episode_unlock_success_1d.sql
层级：dwm

## CTE 血缘

### CTE: episode_unlock_success

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('episode_unlock_success')

## 最终 SELECT 血缘

  [MAIN] `episode_unlock_success`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, short_play_code, episode, price, is_auto, is_ep_end, account_coins, account_tickets, lock_begin, coins, bonus, event_id, server_time, event_name

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21 / 22 / 23

**输出指标（聚合）**：
  - `unlock_cnt` = `COUNT(1) AS unlock_cnt /* 解锁次数 */`
  - `coins` = `SUM(a.coins) AS coins`
  - `bonus` = `SUM(a.bonus) AS bonus`
  - `fst_tm` = `MIN(server_time) AS fst_tm /*  当天首次曝光时间 */`
  - `lst_tm` = `MAX(server_time) AS lst_tm /* 当天末次曝光时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | episode_unlock_success | dim.dim_user_account_view