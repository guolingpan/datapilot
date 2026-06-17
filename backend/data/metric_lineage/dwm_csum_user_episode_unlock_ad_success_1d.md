# dwm.dwm_csum_user_episode_unlock_ad_success_1d

## 业务说明

**定义**：统计用户每日看广告解锁短剧成功的次数及时间，面向短剧商业化场景。

**使用场景**：短剧运营与商业化团队使用，用于分析用户看广告解锁剧集的频次与意愿，评估广告变现效果及短剧吸引力。


### 指标含义

- `unlock_cnt` — 用户当天看广告成功解锁剧集的总次数
- `fst_tm` — 用户当天首次看广告解锁成功的时间
- `lst_tm` — 用户当天末次看广告解锁成功的时间


### 过滤条件含义

- `a.event_name IN ('episode_unlock_ad_success')` → 筛选看广告解锁剧集成功的事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户行为事件明细数据
- `episode_unlock_ad_success` — 过滤后的广告解锁成功事件明细
- `dim.dim_user_account_view` — 关联获取用户账号基础属性维度

---

文件：dwm/dwm_csum_user_episode_unlock_ad_success_1d.sql
层级：dwm

## CTE 血缘

### CTE: episode_unlock_ad_success

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('episode_unlock_ad_success')

## 最终 SELECT 血缘

  [MAIN] `episode_unlock_ad_success`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, page_from, short_play_code, episode, is_ep_end, lock_begin, event_id, server_time, event_name

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20

**输出指标（聚合）**：
  - `unlock_cnt` = `COUNT(1) AS unlock_cnt /* 解锁次数 */`
  - `fst_tm` = `MIN(server_time) AS fst_tm /*  当天首次曝光时间 */`
  - `lst_tm` = `MAX(server_time) AS lst_tm /* 当天末次曝光时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | episode_unlock_ad_success | dim.dim_user_account_view