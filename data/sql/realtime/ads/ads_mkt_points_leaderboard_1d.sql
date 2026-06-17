-- 营销积分：用户×活动×榜 宽表 ADS（列与 建模分析/验证sql.sql 最终 SELECT 一致，不含 is_show_user）
-- 来源：dwm.dwm_mkt_user_points_behavior_wide_1d（与 ads_mkt_points_user_activity_wide_1d 同源；本表不含 is_show_user 以严格对齐验证结果列）
-- 调度：在 dwm_mkt_user_points_behavior_wide_1d 成功后执行；分区写法同 ads_mkt_points_user_activity_wide_1d
/*
CREATE TABLE IF NOT EXISTS ads.ads_mkt_points_leaderboard_1d (
  dt                          DATE            NOT NULL COMMENT '报表日(累计截止该日)',
  user_id                     BIGINT          NOT NULL COMMENT '用户ID',
  leaderboard_id              BIGINT          NOT NULL COMMENT '排行榜ID',
  activity_id                 BIGINT          COMMENT '活动/链接ID',
  platform_str                VARCHAR(32)     COMMENT 'android/ios',
  user_type_name              VARCHAR(32)     COMMENT '机器人/非机器人',
  nick_name                   VARCHAR(65533)  COMMENT '昵称',
  country_code                VARCHAR(128)    COMMENT '国家码',
  link_title                  VARCHAR(65533)  COMMENT '链接标题',
  page_title                  VARCHAR(65533)  COMMENT '页面标题',
  business_type_name          VARCHAR(128)    COMMENT '榜业务类型中文',
  activity_start_time         DATETIME        COMMENT '积分统计开始(UTC+8)',
  activity_end_time           DATETIME        COMMENT '积分统计结束(UTC+8)',
  sign_cnt                    BIGINT          COMMENT '签到次数 sub=101',
  click_fav_cnt               BIGINT          COMMENT '点赞收藏次数 102',
  newbie_task_cnt             BIGINT          COMMENT '新手任务 201',
  daily_task_cnt              BIGINT          COMMENT '每日任务 202',
  watch_episode_cnt           BIGINT          COMMENT '观看集数 302',
  watch_drama_cnt             BIGINT          COMMENT '观看部数 303',
  is_vip_renew                VARCHAR(8)      COMMENT '是否开通续费vip 是/否',
  vip_pay_amount              DOUBLE          COMMENT '40102 实付美元汇总',
  is_iap_buy                  VARCHAR(8)      COMMENT '是否内购 是/否',
  iap_9_99_cnt                BIGINT          COMMENT '50102笔数',
  iap_49_99_cnt               BIGINT          COMMENT '50103笔数',
  iap_99_99_cnt               BIGINT          COMMENT '50104笔数',
  sign_points                 BIGINT          COMMENT '签到积分',
  click_fav_points            BIGINT          COMMENT '收藏积分',
  newbie_task_points          BIGINT          COMMENT '新手任务积分',
  daily_task_points           BIGINT          COMMENT '每日任务积分',
  watch_episode_points        BIGINT          COMMENT '观集积分',
  watch_drama_points          BIGINT          COMMENT '观剧积分',
  vip_open_points             BIGINT          COMMENT '40101积分',
  vip_pay_points              BIGINT          COMMENT '40102积分',
  iap_buy_points              BIGINT          COMMENT '50101积分',
  iap_9_99_points             BIGINT          COMMENT '50102积分',
  iap_49_99_points            BIGINT          COMMENT '50103积分',
  iap_99_99_points            BIGINT          COMMENT '50104积分',
  today_total_points          BIGINT          COMMENT '当自然日累计 point_type 1~5',
  yesterday_total_points      BIGINT          COMMENT '前一自然日累计',
  total_points                BIGINT          COMMENT '窗内累计 point_type 1~5',
  is_in_activity              VARCHAR(32)     COMMENT '进入活动用户/未进入活动用户',
  etl_tm                      DATETIME        COMMENT '写入时间'
) ENGINE = OLAP
DUPLICATE KEY(dt, user_id, leaderboard_id, activity_id, platform_str, user_type_name)
COMMENT '营销积分-用户活动榜宽表 ADS(对齐验证sql最终列，与 user_activity_wide 同源少 is_show_user)'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(user_id) BUCKETS 10
PROPERTIES (
  "bloom_filter_columns" = "user_id",
  "compression" = "ZSTD",
  "fast_schema_evolution" = "true",
  "partition_live_number" = "400",
  "replicated_storage" = "true",
  "replication_num" = "3"
);
*/

insert overwrite ads.ads_mkt_points_leaderboard_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
SELECT
    dt,
    user_id,
    leaderboard_id,
    activity_id,
    platform_str,
    user_type_name,
    nick_name,
    country_code,
    link_title,
    page_title,
    business_type_name,
    activity_start_time,
    activity_end_time,
    sign_cnt,
    click_fav_cnt,
    newbie_task_cnt,
    daily_task_cnt,
    watch_episode_cnt,
    watch_drama_cnt,
    is_vip_renew,
    vip_pay_amount,
    is_iap_buy,
    iap_9_99_cnt,
    iap_49_99_cnt,
    iap_99_99_cnt,
    sign_points,
    click_fav_points,
    newbie_task_points,
    daily_task_points,
    watch_episode_points,
    watch_drama_points,
    vip_open_points,
    vip_pay_points,
    iap_buy_points,
    iap_9_99_points,
    iap_49_99_points,
    iap_99_99_points,
    today_total_points,
    yesterday_total_points,
    total_points,
    is_in_activity,
    NOW() AS etl_tm
FROM dwm.dwm_mkt_user_points_behavior_wide_1d
WHERE dt = DATE('${date_var}');
