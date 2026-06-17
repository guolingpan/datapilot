# ads.ads_bi_core_data_info_1d

## 业务说明

**定义**：统计每日大盘新增、活跃、播放转化及订阅指标，用于业务监控。

**使用场景**：管理层与运营使用，用于监控大盘健康度、评估买量效果、分析播放转化及订阅规模，辅助调整策略。


### 指标含义

- `new_user_v3_cnt` — V3版本大盘新增用户数（设备去重）
- `new_user_campaign_v3_cnt` — V3版本广告买量带来的新增用户数
- `new_user_v2_cnt` — V2版本大盘新增用户数（设备去重）
- `new_user_natural_v3_cnt` — V3版本自然新增（非买量）用户数
- `dau_cnt` — 每日活跃用户数DAU（设备去重）
- `login_user_cnt` — 每日成功登录的活跃用户数
- `parse_to_jump_user_cnt` — 完成从解析到跳转动作的用户数
- `start_to_parse_user_cnt` — 完成从启动到解析动作的用户数
- `immersion_user_cnt` — 达到沉浸式深度体验标准的用户数
- `valid_episode_cnt` — 用户当日最大有效观看剧集数


### 过滤条件含义

- `WHERE dt <= '${date_var}'` → 限定为截止到统计日期的历史注册用户
- `WHERE TO_DATE(end_time) >= '${date_var}' AND TO_DATE(start_time) <= '${date_var}'` → 筛选统计日期当天处于有效订阅期的用户


### 来源表作用

- `dim.dim_user_account_view` — 提供用户账号基础属性及设备维度信息
- `ads.ads_wide_user_create_v3_1d` — 提供V3版本用户的注册及买量归因信息
- `dwd.dwd_trade_subscription_user_view` — 提供用户的商业化订阅状态及套餐信息

---

文件：ads/ads_bi_core_data_info_1d.sql
层级：ads

## CTE 血缘

### CTE: user_info

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：user_id, subscrible_type, country_code, platform, dt, match_id, os_version, app_language, app_version, campaign_id, campaign_name, channel, short_play_code, optimizer_group_id, optimizer, invest, end_time, start_time, sku_id

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, user_id, match_id, os_version, app_language, app_version, campaign_id, campaign_name, channel, short_play_code, optimizer_group_id, optimizer, invest
    过滤条件：WHERE dt <= '${date_var}'

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：user_id, end_time, start_time, sku_id
    过滤条件：WHERE TO_DATE(end_time) >= '${date_var}' AND TO_DATE(start_time) <= '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16

**输出指标（聚合）**：
  - `new_user_v3_cnt` = `BITMAP_UNION(bitmap_keys['new_user_v3_cnt']) AS new_user_v3_cnt`
  - `new_user_campaign_v3_cnt` = `BITMAP_UNION(bitmap_keys['new_user_campaign_v3_cnt']) AS new_user_campaign_v3_cnt`
  - `new_user_v2_cnt` = `BITMAP_UNION(bitmap_keys['new_user_v2_cnt']) AS new_user_v2_cnt`
  - `new_user_natural_v3_cnt` = `BITMAP_UNION(bitmap_keys['new_user_natural_v3_cnt']) AS new_user_natural_v3_cnt`
  - `dau_cnt` = `BITMAP_UNION(bitmap_keys['dau_user_cnt']) AS dau_cnt`
  - `login_user_cnt` = `BITMAP_UNION(bitmap_keys['login_user_cnt']) AS login_user_cnt`
  - `parse_to_jump_user_cnt` = `BITMAP_UNION(bitmap_keys['parse_to_jump_user_cnt']) AS parse_to_jump_user_cnt`
  - `start_to_parse_user_cnt` = `BITMAP_UNION(bitmap_keys['start_to_parse_user_cnt']) AS start_to_parse_user_cnt`
  - `immersion_user_cnt` = `BITMAP_UNION(bitmap_keys['immersion_user_cnt']) AS immersion_user_cnt`
  - `valid_episode_cnt` = `MAX(int_keys['valid_episode_cnt']) AS valid_episode_cnt`
  - `all_income` = `COALESCE(MAX(decimal_keys['all_pay']), 0) + COALESCE(MAX(decimal_keys['all_subscrible']), 0) + COALESCE(MAX(decimal_keys['all_ad_income']), 0) AS all_income`
  - `all_income_fix` = `COALESCE(MAX(decimal_keys['all_pay']), 0) + COALESCE(MAX(decimal_keys['all_subscrible']), 0) + COALESCE(MAX(decimal_keys['all_ad_income_fix']), 0) AS all_income_fix`
  - `pure_all_income` = `COALESCE(MAX(decimal_keys['pure_all_pay']), 0) + COALESCE(MAX(decimal_keys['pure_all_subscrible']), 0) + COALESCE(MAX(decimal_keys['all_ad_income_fix']), 0) AS pure_all_income /* ,ifnull(max(decimal_k`
  - `return_all_income` = `COALESCE(MAX(decimal_keys['all_pay']), 0) + COALESCE(MAX(decimal_keys['all_subscrible']), 0) + COALESCE(MAX(decimal_keys['all_ad_income_fix']), 0) AS return_all_income`
  - `all_cost` = `COALESCE(MAX(decimal_keys['all_cost']), 0) AS all_cost`
  - `pure_all_cost` = `COALESCE(MAX(decimal_keys['pure_all_cost']), 0) AS pure_all_cost`
  - `new_user_all_income` = `COALESCE(MAX(decimal_keys['new_user_all_pay']), 0) + COALESCE(MAX(decimal_keys['new_user_all_subscrible']), 0) + COALESCE(MAX(decimal_keys['new_user_all_ad_income']), 0) AS new_user_all_income`
  - `new_user_all_income_fix` = `COALESCE(MAX(decimal_keys['new_user_all_pay']), 0) + COALESCE(MAX(decimal_keys['new_user_all_subscrible']), 0) + COALESCE(MAX(decimal_keys['new_user_all_ad_income_fix']), 0) AS new_user_all_income_fix`
  - `new_user_all_pay` = `COALESCE(MAX(decimal_keys['new_user_all_pay']), 0) AS new_user_all_pay`
  - `new_user_all_subscrible` = `COALESCE(MAX(decimal_keys['new_user_all_subscrible']), 0) AS new_user_all_subscrible`
  - `new_user_all_ad_income` = `COALESCE(MAX(decimal_keys['new_user_all_ad_income']), 0) AS new_user_all_ad_income`
  - `new_user_all_ad_income_fix` = `COALESCE(MAX(decimal_keys['new_user_all_ad_income_fix']), 0) AS new_user_all_ad_income_fix`
  - `pure_new_user_all_income` = `COALESCE(MAX(decimal_keys['pure_new_user_all_pay']), 0) + COALESCE(MAX(decimal_keys['pure_new_user_all_subscrible']), 0) + COALESCE(MAX(decimal_keys['new_user_all_ad_income']), 0) AS pure_new_user_all`
  - `pure_new_user_all_income_fix` = `COALESCE(MAX(decimal_keys['pure_new_user_all_pay']), 0) + COALESCE(MAX(decimal_keys['pure_new_user_all_subscrible']), 0) + COALESCE(MAX(decimal_keys['new_user_all_ad_income_fix']), 0) AS pure_new_user`
  - `new_user_all_cost` = `COALESCE(MAX(decimal_keys['new_user_all_cost']), 0) AS new_user_all_cost`
  - `pure_new_user_all_cost` = `COALESCE(MAX(decimal_keys['pure_new_user_all_cost']), 0) AS pure_new_user_all_cost`
  - `all_pay` = `COALESCE(MAX(decimal_keys['all_pay']), 0) AS all_pay`
  - `pay_user_cnt` = `BITMAP_UNION(bitmap_keys['pay_user_cnt']) AS pay_user_cnt`
  - `all_subscrible` = `COALESCE(MAX(decimal_keys['all_subscrible']), 0) AS all_subscrible`
  - `subscrible_user_cnt` = `BITMAP_UNION(bitmap_keys['subscrible_user_cnt']) AS subscrible_user_cnt`
  - `all_ad_income` = `COALESCE(MAX(decimal_keys['all_ad_income']), 0) AS all_ad_income`
  - `all_ad_income_fix` = `COALESCE(MAX(decimal_keys['all_ad_income_fix']), 0) AS all_ad_income_fix`
  - `charge_user_cnt` = `BITMAP_UNION(bitmap_keys['charge_user_cnt']) AS charge_user_cnt`
  - `new_charge_user_cnt` = `BITMAP_UNION(bitmap_keys['new_charge_user_cnt']) AS new_charge_user_cnt`
  - `return_subscrible_user_cnt` = `BITMAP_UNION(bitmap_keys['return_subscrible_user_cnt']) AS return_subscrible_user_cnt`
  - `all_return_subscrible` = `COALESCE(MAX(decimal_keys['all_return_subscrible']), 0) AS all_return_subscrible`
  - `return_pay_user_cnt` = `BITMAP_UNION(bitmap_keys['return_pay_user_cnt']) AS return_pay_user_cnt`
  - `all_return_pay` = `COALESCE(MAX(decimal_keys['all_return_pay']), 0) AS all_return_pay`
  - `all_return_user_cnt` = `BITMAP_UNION(BITMAP_OR(COALESCE(bitmap_keys['return_subscrible_user_cnt'], BITMAP_EMPTY()), COALESCE(bitmap_keys['return_pay_user_cnt'], BITMAP_EMPTY()))) AS all_return_user_cnt`
  - `all_return_income` = `COALESCE(MAX(decimal_keys['all_return_subscrible']), 0) + COALESCE(MAX(decimal_keys['all_return_pay']), 0) AS all_return_income`
  - `launch_user_cnt` = `BITMAP_UNION(bitmap_keys['launch_user_cnt']) AS launch_user_cnt`
  - `order_create_user_cnt` = `BITMAP_UNION(bitmap_keys['order_create_user_cnt']) AS order_create_user_cnt`
  - `order_create_fail_user_cnt` = `BITMAP_UNION(bitmap_keys['order_create_fail_user_cnt']) AS order_create_fail_user_cnt`
  - `order_create_cancel_user_cnt` = `BITMAP_UNION(bitmap_keys['order_create_cancel_user_cnt']) AS order_create_cancel_user_cnt`
  - `all_session_cnt` = `MAX(int_keys['all_session_cnt']) AS all_session_cnt`
  - `all_session_duration` = `MAX(int_keys['all_session_duration']) AS all_session_duration`
  - `all_session_user_cnt` = `BITMAP_UNION(bitmap_keys['all_session_user_cnt']) AS all_session_user_cnt`
  - `push_cnt` = `MAX(int_keys['push_cnt']) AS push_cnt`
  - `push_user_cnt` = `BITMAP_UNION(bitmap_keys['push_user_cnt']) AS push_user_cnt`
  - `push_click_cnt` = `MAX(int_keys['push_click_cnt']) AS push_click_cnt`
  - `push_click_user_cnt` = `BITMAP_UNION(bitmap_keys['push_click_user_cnt']) AS push_click_user_cnt`
  - `ad_impression_cnt` = `MAX(int_keys['ad_impression_cnt']) AS ad_impression_cnt`
  - `ad_impression_reward_cnt` = `MAX(int_keys['ad_impression_reward_cnt']) AS ad_impression_reward_cnt`
  - `ad_impression_interstitial_cnt` = `MAX(int_keys['ad_impression_interstitial_cnt']) AS ad_impression_interstitial_cnt`
  - `ad_impression_appopen_cnt` = `MAX(int_keys['ad_impression_appopen_cnt']) AS ad_impression_appopen_cnt`
  - `ad_impression_native_cnt` = `MAX(int_keys['ad_impression_native_cnt']) AS ad_impression_native_cnt`
  - `ad_impression_user_cnt` = `BITMAP_UNION(bitmap_keys['ad_impression_user_cnt']) AS ad_impression_user_cnt`
  - `ad_show_cnt` = `MAX(int_keys['ad_show_cnt']) AS ad_show_cnt`
  - `ad_show_reward_cnt` = `MAX(int_keys['ad_show_reward_cnt']) AS ad_show_reward_cnt`
  - `ad_show_interstitial_cnt` = `MAX(int_keys['ad_show_interstitial_cnt']) AS ad_show_interstitial_cnt`
  - `ad_show_appopen_cnt` = `MAX(int_keys['ad_show_appopen_cnt']) AS ad_show_appopen_cnt`
  - `ad_show_native_cnt` = `MAX(int_keys['ad_show_native_cnt']) AS ad_show_native_cnt`
  - `ad_show_user_cnt` = `BITMAP_UNION(bitmap_keys['ad_show_user_cnt']) AS ad_show_user_cnt`

**全部来源表**：dim.dim_user_account_view | ads.ads_wide_user_create_v3_1d | dwd.dwd_trade_subscription_user_view