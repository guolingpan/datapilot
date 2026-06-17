insert overwrite table  ads.`ads_bi_resource_summary_td` partition(dt= '${date_var}')


select
    md5(concat_ws('-',app_language,platform,scene,country_code,country_level,resource_bit_id,activity_id,activity_name)) md5_key
        ,app_language
        ,platform
        ,scene
        ,country_code
        ,country_level
        ,resource_bit_id
        ,activity_id
        ,activity_name
        ,default.bitmap_union(show_unt)   show_unt
        ,sum(show_pv)                   show_pv

        ,default.bitmap_union(click_unt)  click_unt
        ,sum(click_pv)                  click_pv

from ads.`ads_bi_resource_summary_1d`
where dt >= '2025-04-19' and  dt<= '${date_var}'

group by 1,2,3,4,5,6,7,8,9



/*


CREATE TABLE ads.`ads_bi_resource_summary_td`(
  `md5_key`             string COMMENT '',

  `app_language`        string COMMENT 'app语言',
  `platform`            string COMMENT '平台',
  `country_code`        string COMMENT '国家代码',
  `country_level`       string COMMENT '国家分级',
  `resource_bit_id`     string COMMENT '资源位ID',
  `activity_id`         string COMMENT '活动id',
  `activity_name`       string COMMENT '活动名称',

  `show_unt`            binary COMMENT '资源位曝光人数',
  `show_pv`             bigint COMMENT '资源位曝光次数',
  `click_unt`           binary COMMENT '资源位点击人数',
  `click_pv`            bigint COMMENT '资源位点击次数'
   )
COMMENT '付费运营看板-资源位汇总数据'
PARTITIONED BY (
  `dt` string COMMENT '??')

*/