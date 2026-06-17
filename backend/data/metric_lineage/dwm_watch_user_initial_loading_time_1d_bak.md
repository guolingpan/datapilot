# dwm.dwm_watch_user_initial_loading_time_1d_bak

## 业务说明

**定义**：统计每日用户观看短剧的初始加载次数及会话时间区间。

**使用场景**：产品与技术团队用于监控短剧视频初始加载性能，评估用户体验并优化播放流畅度。


### 指标含义

- `load_cnt` — 用户每日视频初始加载的总次数
- `fst_watch_tm` — 用户当天首次发生观看会话的时间
- `lst_watch_tm` — 用户当天最后一次发生观看会话的时间


### 来源表作用

- `dwm_watch_user_initial_loading_time_1d_mid_mod系列表` — 提供各模块的视频初始加载明细数据
- `dim.dim_user_account_view` — 补充用户账户、设备、国家及平台等维度信息

---

文件：dwm/dwm_watch_user_initial_loading_time_1d_bak.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm., dwm., dwm., dwm.
    过滤条件：dt = '${date_var}' UNION ALL SELECT * FROM dwm."dwm_watch_user_initial_loading_time_1d_mid_mod1" WHERE dt = '${date_var}' UNION ALL SELECT * FROM dwm."dwm_watch_user_initial_loading_time_1d_mid_mod2" 

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19

**输出指标（聚合）**：
  - `load_cnt` = `SUM(1) AS load_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次会话时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次会话时间 */`

**全部来源表**：dim.dim_user_account_view