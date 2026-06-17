# StarRocks 数仓表结构总览

**生成时间**: 66243.644926875
**总表数**: 251
**数据库数**: 10

---

## 一、数据库统计

| 数据库 | 表数量 |
|--------|--------|
| _statistics_ | 7 |
| ads | 99 |
| dim | 6 |
| dwd | 25 |
| dwm | 9 |
| dws | 3 |
| ods | 81 |
| src | 2 |
| test | 19 |

---

## 二、数仓分层统计

| 分层 | 表数量 | 说明 |
|------|--------|------|
| ODS | 84 | 操作数据层（原始数据） |
| DWD | 25 | 明细数据层（清洗后） |
| DWM | 9 | 中间汇总层 |
| DWS | 3 | 汇总数据层 |
| ADS | 102 | 应用数据层 |
| DIM | 6 | 维度表 |
| OTHER | 22 | 其他 |

---

## 三、表清单（按库分组）

### _statistics_

| 表名 | 数仓分层 |
|------|----------|
| column_statistics | OTHER |
| external_column_statistics | OTHER |
| external_histogram_statistics | OTHER |
| histogram_statistics | OTHER |
| pipe_file_list | OTHER |
| table_statistic_v1 | OTHER |
| task_run_history | OTHER |

### ads

| 表名 | 数仓分层 |
|------|----------|
| ads_ad_perspective_v4 | ADS |
| ads_ad_perspective_v5 | ADS |
| ads_ad_scene_metrics | ADS |
| ads_bi_abtest_data_1h | ADS |
| ads_bi_ad_daily_report_1d | ADS |
| ads_bi_ad_daily_report_v5_1d | ADS |
| ads_bi_brand_ad_data_1d | ADS |
| ads_bi_campaign_pay_report_1d | ADS |
| ads_bi_core_data_base_1d | ADS |
| ads_bi_core_data_info_1d | ADS |
| ads_bi_core_data_info_1d_new | ADS |
| ads_bi_core_indicators | ADS |
| ads_bi_pay_success_cnt_1d_view | ADS |
| ads_bi_short_play_base_data_1d | ADS |
| ads_bi_short_play_base_data_1d_view | ADS |
| ads_bi_short_play_campaign_v5_view | ADS |
| ads_bi_short_play_content_1d | ADS |
| ads_bi_short_play_content_retention_1d | ADS |
| ads_bi_short_play_content_retention_1d_new | ADS |
| ads_bi_short_play_content_retention_view | ADS |
| ads_bi_short_play_content_td | ADS |
| ads_bi_short_play_csum_info | ADS |
| ads_bi_short_play_member_1d | ADS |
| ads_bi_short_play_member_1d_string | ADS |
| ads_bi_short_play_member_td | ADS |
| ads_bi_short_play_member_td_string | ADS |
| ads_bi_short_play_perspective_kanban_1d | ADS |
| ads_bi_short_play_pop_rank_1d | ADS |
| ads_bi_short_play_pop_rank_view | ADS |
| ads_bi_short_play_ranking_3d | ADS |
| ads_bi_short_play_recharge | ADS |
| ads_bi_short_play_sub_renewal_view | ADS |
| ads_bi_sub_renewal_info_view | ADS |
| ads_bi_user_latest_active_1d | ADS |
| ads_bi_user_latest_active_td | ADS |
| ads_bi_user_login_device_td | ADS |
| ads_bi_user_watch_statistics_1d | ADS |
| ads_bs_day_report_research_v3 | ADS |
| ads_bs_day_report_v2 | ADS |
| ads_bs_day_report_v3 | ADS |
| ads_bs_day_report_v3_test | ADS |
| ads_bs_day_report_v5 | ADS |
| ads_bs_day_stats_research_v3 | ADS |
| ads_bs_day_stats_v2 | ADS |
| ads_bs_day_stats_v3 | ADS |
| ads_bs_day_stats_v5 | ADS |
| ads_bs_financial_stast_daily_rep_v2 | ADS |
| ads_bs_income_reg_day_report_research_v3 | ADS |
| ads_bs_income_reg_day_report_v2 | ADS |
| ads_bs_income_reg_day_report_v3 | ADS |
| ads_bs_income_reg_day_report_v5 | ADS |
| ads_bs_natural_user_short_play_stats_research_v3 | ADS |
| ads_bs_natural_user_short_play_stats_v2 | ADS |
| ads_bs_natural_user_short_play_stats_v3 | ADS |
| ads_bs_natural_user_short_play_stats_v5 | ADS |
| ads_bs_platform_day_report_v2 | ADS |
| ads_bs_platform_day_report_v3 | ADS |
| ads_bs_platform_day_report_v5 | ADS |
| ads_bs_short_play_report_v2 | ADS |
| ads_bs_short_play_report_v3 | ADS |
| ads_bs_short_play_report_v5 | ADS |
| ads_bs_short_play_watch_count_1d | ADS |
| ads_cms_audiences_user_info | ADS |
| ads_cms_audiences_user_info_bak | ADS |
| ads_cms_audiences_user_info_test | ADS |
| ads_cms_card_bin_rank | ADS |
| ads_cms_material_daily_report | ADS |
| ads_cms_material_daily_report_v5 | ADS |
| ads_cms_material_designer_info | ADS |
| ads_cms_material_designer_info_v5 | ADS |
| ads_cms_payment_statistics | ADS |
| ads_core_day_metrics_monitoring_1d | ADS |
| ads_core_hours_error_campaign_data_1h | ADS |
| ads_core_hours_metrics_monitoring_1h | ADS |
| ads_core_metrics | ADS |
| ads_drama_play_error_metrics | ADS |
| ads_drama_play_metrics | ADS |
| ads_episode_play_info_td | ADS |
| ads_feed_drama_rate | ADS |
| ads_interface_short_play_data_1d_view | ADS |
| ads_interface_short_play_data_td | ADS |
| ads_login_metrics | ADS |
| ads_personalize_content_meta_1d | ADS |
| ads_personalize_content_meta_all | ADS |
| ads_product_content_meta_1d | ADS |
| ads_product_user_behavior_1d | ADS |
| ads_product_user_behavior_view | ADS |
| ads_product_user_short_play_1d | ADS |
| ads_table_task | ADS |
| ads_user_active_retention_1d | ADS |
| ads_user_active_retention_1d_old | ADS |
| ads_user_event_active_retention_1d | ADS |
| ads_wide_user_create_v3_1d | ADS |
| mg_material_daily_report | ADS |
| test123 | ADS |
| test_app_event_all_server_time | ADS |
| test_app_event_all_server_time1 | ADS |
| test_array | ADS |
| test_bitmap | ADS |

### dim

| 表名 | 数仓分层 |
|------|----------|
| dim_short_play_id_info | DIM |
| dim_short_play_info_view | DIM |
| dim_short_play_trailer_info_view | DIM |
| dim_user_account_view | DIM |
| dim_user_account_view_bak | DIM |
| dim_white_device_view | DIM |

### dwd

| 表名 | 数仓分层 |
|------|----------|
| dim_mg_campaign_info_view | DWD |
| dim_short_play_drama_info_view | DWD |
| dwd_ad_bs_ad_match_view | DWD |
| dwd_ad_income_rate_1d | DWD |
| dwd_ad_mg_ad_daily_report_view | DWD |
| dwd_ad_mg_admob_income_view | DWD |
| dwd_ad_mg_click_ad_lp_view | DWD |
| dwd_ad_revenue_1d | DWD |
| dwd_app_event_active_user_1d | DWD |
| dwd_app_event_ad_income_1d | DWD |
| dwd_app_event_all_ad_impressions_1d | DWD |
| dwd_flow_app_event_all_view | DWD |
| dwd_grant_bs_bonus_record_view | DWD |
| dwd_iaa_income_1d | DWD |
| dwd_iaa_income_match_1d | DWD |
| dwd_natural_ad_fix_1d | DWD |
| dwd_payment_data_1d | DWD |
| dwd_platform_ad_revenue_1d | DWD |
| dwd_platform_report_tmp_1d | DWD |
| dwd_real_items_1d | DWD |
| dwd_reg_ad_revenue_1d | DWD |
| dwd_reg_payment_1d | DWD |
| dwd_report_tmp_1d | DWD |
| dwd_trade_bs_order_view | DWD |
| dwd_trade_subscription_user_view | DWD |

### dwm

| 表名 | 数仓分层 |
|------|----------|
| dwm_flow_user_search_page_1d | DWM |
| dwm_flow_user_search_result_1d | DWM |
| dwm_watch_user_enter_reel_play_1d | DWM |
| dwm_watch_user_playback_progress_track_1d | DWM |
| dwm_watch_user_playback_progress_track_1d_mid | DWM |
| dwm_watch_user_reel_cut_1d | DWM |
| dwm_watch_user_reel_cut_1d_mid | DWM |
| dwm_watch_user_reel_play_1d | DWM |
| dwm_watch_user_reel_play_1d_mid | DWM |

### dws

| 表名 | 数仓分层 |
|------|----------|
| dws_user_behavior_1d | DWS |
| dws_watch_epis_playback_progress_track_1d | DWS |
| dws_watch_epis_playback_progress_track_td | DWS |

### ods

| 表名 | 数仓分层 |
|------|----------|
| hi_admob_income_day | ODS |
| hi_admob_income_day1 | ODS |
| hi_bonus_record | ODS |
| hi_class_new | ODS |
| hi_short_play | ODS |
| hi_user | ODS |
| ods_bs_ad_match | ODS |
| ods_bs_app_report | ODS |
| ods_bs_bonus_record | ODS |
| ods_bs_collect | ODS |
| ods_bs_country_timezone | ODS |
| ods_bs_drama_unlock | ODS |
| ods_bs_order | ODS |
| ods_bs_sign_bonus | ODS |
| ods_bs_subscription_user | ODS |
| ods_bs_third_pay_marketing | ODS |
| ods_bs_third_pay_order | ODS |
| ods_bs_user | ODS |
| ods_bs_user_bind | ODS |
| ods_bs_watch_history | ODS |
| ods_bs_white_device | ODS |
| ods_mg_ad_daily_account | ODS |
| ods_mg_ad_daily_report | ODS |
| ods_mg_ad_daily_report_hourly | ODS |
| ods_mg_ad_group | ODS |
| ods_mg_admob_income | ODS |
| ods_mg_admob_income_day | ODS |
| ods_mg_auto_ad | ODS |
| ods_mg_auto_ad_adcreative | ODS |
| ods_mg_auto_ad_adset | ODS |
| ods_mg_auto_ad_campaign | ODS |
| ods_mg_auto_adgroup | ODS |
| ods_mg_auto_campaign | ODS |
| ods_mg_banner_short_play | ODS |
| ods_mg_campaign | ODS |
| ods_mg_channel_fee_config | ODS |
| ods_mg_class | ODS |
| ods_mg_class_language | ODS |
| ods_mg_click_ad_lp | ODS |
| ods_mg_country_currency | ODS |
| ods_mg_coupon | ODS |
| ods_mg_cover_ab_test_config | ODS |
| ods_mg_cover_ab_test_config_detail | ODS |
| ods_mg_default_config | ODS |
| ods_mg_drama | ODS |
| ods_mg_drama_price | ODS |
| ods_mg_drama_trailer | ODS |
| ods_mg_hour_country_report | ODS |
| ods_mg_label | ODS |
| ods_mg_language_manger | ODS |
| ods_mg_link_generation | ODS |
| ods_mg_marketing_campaign | ODS |
| ods_mg_marketing_link | ODS |
| ods_mg_material | ODS |
| ods_mg_material_daily_report | ODS |
| ods_mg_net_alliance_cost_operate_log | ODS |
| ods_mg_optimizer | ODS |
| ods_mg_pixel | ODS |
| ods_mg_price_country_level | ODS |
| ods_mg_purse_record | ODS |
| ods_mg_push | ODS |
| ods_mg_put_country | ODS |
| ods_mg_resource_recommend | ODS |
| ods_mg_short_play | ODS |
| ods_mg_short_play_class | ODS |
| ods_mg_short_play_config | ODS |
| ods_mg_short_play_config_batch | ODS |
| ods_mg_short_play_country | ODS |
| ods_mg_short_play_label | ODS |
| ods_mg_short_play_language | ODS |
| ods_mg_short_play_make | ODS |
| ods_mg_short_play_new_user_rec | ODS |
| ods_mg_sku_country_model | ODS |
| ods_mg_sku_model | ODS |
| ods_mg_sku_model_config | ODS |
| ods_mg_sku_product | ODS |
| ods_mg_subscription_config | ODS |
| ods_mg_subscription_product | ODS |
| ods_mg_video_ad | ODS |
| ods_sys_country | ODS |
| test01 | ODS |

### src

| 表名 | 数仓分层 |
|------|----------|
| src_app_event_all | OTHER |
| src_app_event_all_log | OTHER |

### test

| 表名 | 数仓分层 |
|------|----------|
| ads_bi_core_data_info_1d | ADS |
| ads_bi_short_play_base_data_1d | ADS |
| ads_product_content_meta_1d | ADS |
| good | OTHER |
| mg_link_generation | OTHER |
| ods_mg_short_play | ODS |
| ods_sys_country | ODS |
| ods_sys_country1 | ODS |
| test0001 | OTHER |
| test03 | OTHER |
| test123 | OTHER |
| test_app_event_all | OTHER |
| test_bs_profile_stat_record | OTHER |
| test_login_retentaion_country_ever_day_1d | OTHER |
| test_mg_label | OTHER |
| test_trade_user_subscribe_1d | OTHER |
| testmap | OTHER |
| user | OTHER |
| ziyou_mg_short_play | OTHER |

### tmp

*（无表）*


---

## 四、分层映射配置

以下 JSON 配置可用于血缘图着色：

```json
{
  "_statistics_.column_statistics": "OTHER",
  "_statistics_.external_column_statistics": "OTHER",
  "_statistics_.external_histogram_statistics": "OTHER",
  "_statistics_.histogram_statistics": "OTHER",
  "_statistics_.pipe_file_list": "OTHER",
  "_statistics_.table_statistic_v1": "OTHER",
  "_statistics_.task_run_history": "OTHER",
  "ads.ads_ad_perspective_v4": "ADS",
  "ads.ads_ad_perspective_v5": "ADS",
  "ads.ads_ad_scene_metrics": "ADS",
  "ads.ads_bi_abtest_data_1h": "ADS",
  "ads.ads_bi_ad_daily_report_1d": "ADS",
  "ads.ads_bi_ad_daily_report_v5_1d": "ADS",
  "ads.ads_bi_brand_ad_data_1d": "ADS",
  "ads.ads_bi_campaign_pay_report_1d": "ADS",
  "ads.ads_bi_core_data_base_1d": "ADS",
  "ads.ads_bi_core_data_info_1d": "ADS",
  "ads.ads_bi_core_data_info_1d_new": "ADS",
  "ads.ads_bi_core_indicators": "ADS",
  "ads.ads_bi_pay_success_cnt_1d_view": "ADS",
  "ads.ads_bi_short_play_base_data_1d": "ADS",
  "ads.ads_bi_short_play_base_data_1d_view": "ADS",
  "ads.ads_bi_short_play_campaign_v5_view": "ADS",
  "ads.ads_bi_short_play_content_1d": "ADS",
  "ads.ads_bi_short_play_content_retention_1d": "ADS",
  "ads.ads_bi_short_play_content_retention_1d_new": "ADS",
  "ads.ads_bi_short_play_content_retention_view": "ADS",
  "ads.ads_bi_short_play_content_td": "ADS",
  "ads.ads_bi_short_play_csum_info": "ADS",
  "ads.ads_bi_short_play_member_1d": "ADS",
  "ads.ads_bi_short_play_member_1d_string": "ADS",
  "ads.ads_bi_short_play_member_td": "ADS",
  "ads.ads_bi_short_play_member_td_string": "ADS",
  "ads.ads_bi_short_play_perspective_kanban_1d": "ADS",
  "ads.ads_bi_short_play_pop_rank_1d": "ADS",
  "ads.ads_bi_short_play_pop_rank_view": "ADS",
  "ads.ads_bi_short_play_ranking_3d": "ADS",
  "ads.ads_bi_short_play_recharge": "ADS",
  "ads.ads_bi_short_play_sub_renewal_view": "ADS",
  "ads.ads_bi_sub_renewal_info_view": "ADS",
  "ads.ads_bi_user_latest_active_1d": "ADS",
  "ads.ads_bi_user_latest_active_td": "ADS",
  "ads.ads_bi_user_login_device_td": "ADS",
  "ads.ads_bi_user_watch_statistics_1d": "ADS",
  "ads.ads_bs_day_report_research_v3": "ADS",
  "ads.ads_bs_day_report_v2": "ADS",
  "ads.ads_bs_day_report_v3": "ADS",
  "ads.ads_bs_day_report_v3_test": "ADS",
  "ads.ads_bs_day_report_v5": "ADS",
  "ads.ads_bs_day_stats_research_v3": "ADS",
  "ads.ads_bs_day_stats_v2": "ADS",
  "ads.ads_bs_day_stats_v3": "ADS",
  "ads.ads_bs_day_stats_v5": "ADS",
  "ads.ads_bs_financial_stast_daily_rep_v2": "ADS",
  "ads.ads_bs_income_reg_day_report_research_v3": "ADS",
  "ads.ads_bs_income_reg_day_report_v2": "ADS",
  "ads.ads_bs_income_reg_day_report_v3": "ADS",
  "ads.ads_bs_income_reg_day_report_v5": "ADS",
  "ads.ads_bs_natural_user_short_play_stats_research_v3": "ADS",
  "ads.ads_bs_natural_user_short_play_stats_v2": "ADS",
  "ads.ads_bs_natural_user_short_play_stats_v3": "ADS",
  "ads.ads_bs_natural_user_short_play_stats_v5": "ADS",
  "ads.ads_bs_platform_day_report_v2": "ADS",
  "ads.ads_bs_platform_day_report_v3": "ADS",
  "ads.ads_bs_platform_day_report_v5": "ADS",
  "ads.ads_bs_short_play_report_v2": "ADS",
  "ads.ads_bs_short_play_report_v3": "ADS",
  "ads.ads_bs_short_play_report_v5": "ADS",
  "ads.ads_bs_short_play_watch_count_1d": "ADS",
  "ads.ads_cms_audiences_user_info": "ADS",
  "ads.ads_cms_audiences_user_info_bak": "ADS",
  "ads.ads_cms_audiences_user_info_test": "ADS",
  "ads.ads_cms_card_bin_rank": "ADS",
  "ads.ads_cms_material_daily_report": "ADS",
  "ads.ads_cms_material_daily_report_v5": "ADS",
  "ads.ads_cms_material_designer_info": "ADS",
  "ads.ads_cms_material_designer_info_v5": "ADS",
  "ads.ads_cms_payment_statistics": "ADS",
  "ads.ads_core_day_metrics_monitoring_1d": "ADS",
  "ads.ads_core_hours_error_campaign_data_1h": "ADS",
  "ads.ads_core_hours_metrics_monitoring_1h": "ADS",
  "ads.ads_core_metrics": "ADS",
  "ads.ads_drama_play_error_metrics": "ADS",
  "ads.ads_drama_play_metrics": "ADS",
  "ads.ads_episode_play_info_td": "ADS",
  "ads.ads_feed_drama_rate": "ADS",
  "ads.ads_interface_short_play_data_1d_view": "ADS",
  "ads.ads_interface_short_play_data_td": "ADS",
  "ads.ads_login_metrics": "ADS",
  "ads.ads_personalize_content_meta_1d": "ADS",
  "ads.ads_personalize_content_meta_all": "ADS",
  "ads.ads_product_content_meta_1d": "ADS",
  "ads.ads_product_user_behavior_1d": "ADS",
  "ads.ads_product_user_behavior_view": "ADS",
  "ads.ads_product_user_short_play_1d": "ADS",
  "ads.ads_table_task": "ADS",
  "ads.ads_user_active_retention_1d": "ADS",
  "ads.ads_user_active_retention_1d_old": "ADS",
  "ads.ads_user_event_active_retention_1d": "ADS",
  "ads.ads_wide_user_create_v3_1d": "ADS",
  "ads.mg_material_daily_report": "ADS",
  "ads.test123": "ADS",
  "ads.test_app_event_all_server_time": "ADS",
  "ads.test_app_event_all_server_time1": "ADS",
  "ads.test_array": "ADS",
  "ads.test_bitmap": "ADS",
  "dim.dim_short_play_id_info": "DIM",
  "dim.dim_short_play_info_view": "DIM",
  "dim.dim_short_play_trailer_info_view": "DIM",
  "dim.dim_user_account_view": "DIM",
  "dim.dim_user_account_view_bak": "DIM",
  "dim.dim_white_device_view": "DIM",
  "dwd.dim_mg_campaign_info_view": "DWD",
  "dwd.dim_short_play_drama_info_view": "DWD",
  "dwd.dwd_ad_bs_ad_match_view": "DWD",
  "dwd.dwd_ad_income_rate_1d": "DWD",
  "dwd.dwd_ad_mg_ad_daily_report_view": "DWD",
  "dwd.dwd_ad_mg_admob_income_view": "DWD",
  "dwd.dwd_ad_mg_click_ad_lp_view": "DWD",
  "dwd.dwd_ad_revenue_1d": "DWD",
  "dwd.dwd_app_event_active_user_1d": "DWD",
  "dwd.dwd_app_event_ad_income_1d": "DWD",
  "dwd.dwd_app_event_all_ad_impressions_1d": "DWD",
  "dwd.dwd_flow_app_event_all_view": "DWD",
  "dwd.dwd_grant_bs_bonus_record_view": "DWD",
  "dwd.dwd_iaa_income_1d": "DWD",
  "dwd.dwd_iaa_income_match_1d": "DWD",
  "dwd.dwd_natural_ad_fix_1d": "DWD",
  "dwd.dwd_payment_data_1d": "DWD",
  "dwd.dwd_platform_ad_revenue_1d": "DWD",
  "dwd.dwd_platform_report_tmp_1d": "DWD",
  "dwd.dwd_real_items_1d": "DWD",
  "dwd.dwd_reg_ad_revenue_1d": "DWD",
  "dwd.dwd_reg_payment_1d": "DWD",
  "dwd.dwd_report_tmp_1d": "DWD",
  "dwd.dwd_trade_bs_order_view": "DWD",
  "dwd.dwd_trade_subscription_user_view": "DWD",
  "dwm.dwm_flow_user_search_page_1d": "DWM",
  "dwm.dwm_flow_user_search_result_1d": "DWM",
  "dwm.dwm_watch_user_enter_reel_play_1d": "DWM",
  "dwm.dwm_watch_user_playback_progress_track_1d": "DWM",
  "dwm.dwm_watch_user_playback_progress_track_1d_mid": "DWM",
  "dwm.dwm_watch_user_reel_cut_1d": "DWM",
  "dwm.dwm_watch_user_reel_cut_1d_mid": "DWM",
  "dwm.dwm_watch_user_reel_play_1d": "DWM",
  "dwm.dwm_watch_user_reel_play_1d_mid": "DWM",
  "dws.dws_user_behavior_1d": "DWS",
  "dws.dws_watch_epis_playback_progress_track_1d": "DWS",
  "dws.dws_watch_epis_playback_progress_track_td": "DWS",
  "ods.hi_admob_income_day": "ODS",
  "ods.hi_admob_income_day1": "ODS",
  "ods.hi_bonus_record": "ODS",
  "ods.hi_class_new": "ODS",
  "ods.hi_short_play": "ODS",
  "ods.hi_user": "ODS",
  "ods.ods_bs_ad_match": "ODS",
  "ods.ods_bs_app_report": "ODS",
  "ods.ods_bs_bonus_record": "ODS",
  "ods.ods_bs_collect": "ODS",
  "ods.ods_bs_country_timezone": "ODS",
  "ods.ods_bs_drama_unlock": "ODS",
  "ods.ods_bs_order": "ODS",
  "ods.ods_bs_sign_bonus": "ODS",
  "ods.ods_bs_subscription_user": "ODS",
  "ods.ods_bs_third_pay_marketing": "ODS",
  "ods.ods_bs_third_pay_order": "ODS",
  "ods.ods_bs_user": "ODS",
  "ods.ods_bs_user_bind": "ODS",
  "ods.ods_bs_watch_history": "ODS",
  "ods.ods_bs_white_device": "ODS",
  "ods.ods_mg_ad_daily_account": "ODS",
  "ods.ods_mg_ad_daily_report": "ODS",
  "ods.ods_mg_ad_daily_report_hourly": "ODS",
  "ods.ods_mg_ad_group": "ODS",
  "ods.ods_mg_admob_income": "ODS",
  "ods.ods_mg_admob_income_day": "ODS",
  "ods.ods_mg_auto_ad": "ODS",
  "ods.ods_mg_auto_ad_adcreative": "ODS",
  "ods.ods_mg_auto_ad_adset": "ODS",
  "ods.ods_mg_auto_ad_campaign": "ODS",
  "ods.ods_mg_auto_adgroup": "ODS",
  "ods.ods_mg_auto_campaign": "ODS",
  "ods.ods_mg_banner_short_play": "ODS",
  "ods.ods_mg_campaign": "ODS",
  "ods.ods_mg_channel_fee_config": "ODS",
  "ods.ods_mg_class": "ODS",
  "ods.ods_mg_class_language": "ODS",
  "ods.ods_mg_click_ad_lp": "ODS",
  "ods.ods_mg_country_currency": "ODS",
  "ods.ods_mg_coupon": "ODS",
  "ods.ods_mg_cover_ab_test_config": "ODS",
  "ods.ods_mg_cover_ab_test_config_detail": "ODS",
  "ods.ods_mg_default_config": "ODS",
  "ods.ods_mg_drama": "ODS",
  "ods.ods_mg_drama_price": "ODS",
  "ods.ods_mg_drama_trailer": "ODS",
  "ods.ods_mg_hour_country_report": "ODS",
  "ods.ods_mg_label": "ODS",
  "ods.ods_mg_language_manger": "ODS",
  "ods.ods_mg_link_generation": "ODS",
  "ods.ods_mg_marketing_campaign": "ODS",
  "ods.ods_mg_marketing_link": "ODS",
  "ods.ods_mg_material": "ODS",
  "ods.ods_mg_material_daily_report": "ODS",
  "ods.ods_mg_net_alliance_cost_operate_log": "ODS",
  "ods.ods_mg_optimizer": "ODS",
  "ods.ods_mg_pixel": "ODS",
  "ods.ods_mg_price_country_level": "ODS",
  "ods.ods_mg_purse_record": "ODS",
  "ods.ods_mg_push": "ODS",
  "ods.ods_mg_put_country": "ODS",
  "ods.ods_mg_resource_recommend": "ODS",
  "ods.ods_mg_short_play": "ODS",
  "ods.ods_mg_short_play_class": "ODS",
  "ods.ods_mg_short_play_config": "ODS",
  "ods.ods_mg_short_play_config_batch": "ODS",
  "ods.ods_mg_short_play_country": "ODS",
  "ods.ods_mg_short_play_label": "ODS",
  "ods.ods_mg_short_play_language": "ODS",
  "ods.ods_mg_short_play_make": "ODS",
  "ods.ods_mg_short_play_new_user_rec": "ODS",
  "ods.ods_mg_sku_country_model": "ODS",
  "ods.ods_mg_sku_model": "ODS",
  "ods.ods_mg_sku_model_config": "ODS",
  "ods.ods_mg_sku_product": "ODS",
  "ods.ods_mg_subscription_config": "ODS",
  "ods.ods_mg_subscription_product": "ODS",
  "ods.ods_mg_video_ad": "ODS",
  "ods.ods_sys_country": "ODS",
  "ods.test01": "ODS",
  "src.src_app_event_all": "OTHER",
  "src.src_app_event_all_log": "OTHER",
  "test.ads_bi_core_data_info_1d": "ADS",
  "test.ads_bi_short_play_base_data_1d": "ADS",
  "test.ads_product_content_meta_1d": "ADS",
  "test.good": "OTHER",
  "test.mg_link_generation": "OTHER",
  "test.ods_mg_short_play": "ODS",
  "test.ods_sys_country": "ODS",
  "test.ods_sys_country1": "ODS",
  "test.test0001": "OTHER",
  "test.test03": "OTHER",
  "test.test123": "OTHER",
  "test.test_app_event_all": "OTHER",
  "test.test_bs_profile_stat_record": "OTHER",
  "test.test_login_retentaion_country_ever_day_1d": "OTHER",
  "test.test_mg_label": "OTHER",
  "test.test_trade_user_subscribe_1d": "OTHER",
  "test.testmap": "OTHER",
  "test.user": "OTHER",
  "test.ziyou_mg_short_play": "OTHER"
}
```
