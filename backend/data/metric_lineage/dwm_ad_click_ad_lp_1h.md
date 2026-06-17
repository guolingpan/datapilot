# dwm.dwm_ad_click_ad_lp_1h

## 业务说明

**定义**：广告落地页小时级浏览与点击汇总表，用于监控广告投放效果。

**使用场景**：广告投放优化师使用，用于小时级监控各广告计划在落地页的浏览与点击转化情况，及时调整投放策略。


### 指标含义

- `pv_cnt` — 落地页浏览量（事件类型为1的触发次数）
- `click_cnt` — 落地页点击量（事件类型为2的触发次数）
- `fst_tm` — 统计周期内首次浏览或点击的时间
- `lst_tm` — 统计周期内最后一次浏览或点击的时间


### 过滤条件含义

- `NOT a.campaign_id IS NULL AND a.campaign_id <> ''` → 剔除广告计划ID为空的无效数据


### 来源表作用

- `dwd.dwd_ad_mg_click_ad_lp_view` — 提供落地页浏览与点击行为明细数据
- `dim.dim_mg_campaign_info_view` — 补充广告计划、渠道及短剧等维度属性

---

文件：dwm/dwm_ad_click_ad_lp_1h.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_ad_mg_click_ad_lp_view`  别名 `a`
    用到字段：campaign_id, platform, country_code, create_time, event_type
    过滤条件：WHERE dt = '${date_var}' AND NOT a.campaign_id IS NULL AND a.campaign_id <> ''

  [LEFT] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：channel, invest, campaign_name, account_id, optimizer, short_play_id, short_play_code, campaign_id
    JOIN ON：a.campaign_id = b.campaign_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13

**输出指标（聚合）**：
  - `pv_cnt` = `COUNT(CASE WHEN a.event_type = 1 THEN 1 ELSE NULL END) AS pv_cnt`
  - `click_cnt` = `COUNT(CASE WHEN a.event_type = 2 THEN 1 ELSE NULL END) AS click_cnt`
  - `fst_tm` = `MIN(a.create_time) AS fst_tm`
  - `lst_tm` = `MAX(a.create_time) AS lst_tm`

**全部来源表**：dwd.dwd_ad_mg_click_ad_lp_view | dim.dim_mg_campaign_info_view