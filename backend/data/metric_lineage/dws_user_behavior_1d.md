# dws.dws_user_behavior_1d

## 业务说明

**定义**：统计用户每日基础属性、广告归因及行为状态，用于用户运营分析。

**使用场景**：运营与市场人员使用。用于分析用户广告来源质量与活跃充值情况，以优化投放策略和制定精细化运营方案。


### 过滤条件含义

- `NOT campaign_id IS NULL AND TRIM(campaign_id) <> ''` → 仅保留有明确广告计划归因的匹配记录


### 来源表作用

- `ods.ods_bs_user` — 提供用户基础属性、资产及活跃状态信息
- `ods.ods_bs_ad_match` — 提供用户的广告投放归因与匹配信息
- `ods.ods_bs_white_device` — 标识用户设备是否属于测试或白名单

---

文件：dws/dws_user_behavior_1d.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] `ods.ods_bs_user`  别名 `a`
    用到字段：user_name, nick_name, first_name, last_name, phone, account, role, coins, bonus, user_id, head_picture_url, create_by, create_time, update_by, update_time, remark, tripartite_code, firebase_source, bind_time, country_name, region, region_name, city, postal_code, lat_lon, device_code, user_status, sex, email, device_id, ip_address, country_code, latest_active_date, is_recharge, latest_active_ip, short_play_id, platform

  [LEFT] 内联子查询 `b`

  [LEFT] 内联子查询 `c`
    来源表：ods.ods_bs_ad_match
    过滤条件：NOT campaign_id IS NULL AND TRIM(campaign_id) <> ''

  [LEFT] 内联子查询 `d`
    来源表：ods.ods_bs_white_device

**全部来源表**：ods.ods_bs_user