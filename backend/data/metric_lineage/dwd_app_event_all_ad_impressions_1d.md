# dwd.dwd_app_event_all_ad_impressions_1d

## 业务说明

**定义**：每日App端广告曝光明细表，记录用户观看广告的行为及用户属性。

**使用场景**：广告运营和分析师使用，用于分析用户广告曝光情况、评估广告收益及作为下游汇总的基础。


### 过滤条件含义

- `event_name = 'ad_impressions'` → 筛选广告曝光事件


### 来源表作用

- `src.src_app_event_all` — 提供App端用户的广告曝光行为明细
- `ods.ods_bs_user` — 补充曝光用户的各项基础属性信息

---

文件：dwd/dwd_app_event_all_ad_impressions_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：src.src_app_event_all
    过滤条件：day = TO_DATE('${date_var}') AND event_name = 'ad_impressions'

  [LEFT] `ods.ods_bs_user`  别名 `b`
    用到字段：user_id, user_name, nick_name, first_name, last_name, phone, account, role, coins, bonus, head_picture_url, create_by, create_time, update_by, update_time, remark, tripartite_code, firebase_source, bind_time, country_name, region, region_name, city, postal_code, lat_lon, device_code, user_status, sex, email, latest_active_date, is_recharge, latest_active_ip, short_play_id, country_code, platform
    JOIN ON：a.uid = b.user_id

**全部来源表**：ods.ods_bs_user