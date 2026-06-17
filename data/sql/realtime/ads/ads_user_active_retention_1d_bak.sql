/**
  create table ads.ads_user_active_retention_1d_bak(
    dt               date comment '用户新增日期',
    md5_key          string comment 'md5_key',
    retention_day    int comment '留存天数',
    country_code     string comment '国家id',
    platform         string comment '设备类型',
    os_version       string comment '系统版本',
    app_language     string comment '语言',
    app_version      string comment '应用版本',
    channel          string comment '渠道',
    short_play_code  string comment '短剧',
    short_play_name  string comment '短剧名',
    campaign_id      string comment 'Campaign ID',
    campaign_name    string comment 'Campaign Name',
    optimizer        string comment '优化师',
    optimizer_set_id bigint comment '优化师组id',
    invest           string comment '投放方式',
    subscription     smallint comment '是否订阅用户(1是0否)',
    inapp            smallint comment '是否内购用户(1是0否)',
    new_user_cnt     bitmap comment '日新增',
    retention_user_cnt bitmap comment '留存用户数',
    etl_tm           datetime comment '清洗时间'
) ENGINE = OLAP
primary KEY(dt,md5_key) comment '留存表'
PARTITION BY RANGE(dt)
(start ('2024-03-01') end ('2025-05-07') every (interval 1 day))
DISTRIBUTED BY HASH(md5_key) BUCKETS 1
PROPERTIES (
'compression' = 'ZSTD',
'dynamic_partition.buckets' = '1',
'dynamic_partition.enable' = 'true',
'dynamic_partition.end' = '3',
'dynamic_partition.history_partition_num' = '0',
'dynamic_partition.prefix' = 'p',
'dynamic_partition.start' = '-2147483648',
'dynamic_partition.time_unit' = 'day',
'dynamic_partition.time_zone' = 'Asia/Shanghai',
'enable_persistent_index' = 'false',
'fast_schema_evolution' = 'true',
'replicated_storage' = 'true',
'replication_num' = '3'
);
 */

-- 按月分区
insert overwrite ads.ads_user_active_retention_1d_bak partition (${common_var})
select reg_dt as dt,md5_key,
       max(retention_day) as retention_day,
       max(country_code) as country_code,
       max(platform) as platform,
       max(os_version) as os_version,
       max(app_language) as app_language,
       max(app_version) as app_version,
       max(channel) as channel,
       max(short_play_code) as short_play_code,
       max(short_play_name) as short_play_name,
       max(campaign_id) as campaign_id,
       max(campaign_name) as campaign_name,
       max(optimizer) as optimizer,
       max(optimizer_set_id) as optimizer_set_id,
       max(invest) as invest,
       max(subscription) as subscription,
       max(inapp) as inapp,
       bitmap_union(new_user_cnt) as new_user_cnt,
       bitmap_union(retention_user_cnt) as retention_user_cnt,
       now() as etl_tm
from ads.ads_user_active_retention_1d_mid
where reg_dt>=date_sub(date_trunc('month','${date_var}'),interval 12 month)
  and reg_dt<=date_add('${date_var}',interval 1 day )
  and reg_dt<date_add(date_trunc('month','${date_var}'),interval 1 month)
-- 处理在不同天数，retention_day多次为null的情况导致md5_key一样
group by 1,2;