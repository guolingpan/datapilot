
/*

CREATE TABLE `ads`.`ads_bi_ad_placement_info_1d`(
  `md5_key` string COMMENT '', 
  `platform` int COMMENT '1：匹配到的android   -1:未匹配到的android，2：匹配到的ios  -2:未匹配到的ios ', 
  `country_code` string COMMENT '投放国家', 
  `app_version` string COMMENT 'app版本', 
  `ad_placement` string COMMENT '广告场景', 
  `dau` bigint COMMENT '日活', 
  `ad_placement_rate` double COMMENT '场景到达率', 
  `user_placement_cnt` double COMMENT '人均场景数', 
  `placement_show_cnt` double COMMENT '展示率', 
  `ipu` double COMMENT 'IPU', 
  `ad_income` double COMMENT '广告收入', 
  `ecpm` double COMMENT 'ecpm')
COMMENT '分析数据-superset看板'
PARTITIONED BY ( 
  `dt` string COMMENT '????')



*/


insert overwrite ads.ads_bi_ad_placement_info_1d partition(dt ='${date_var}')

select 
  md5(concat_ws(`platform`,`country_code`,`app_version`,`ad_placement`))   `md5_key`
  ,*
from  (

      select
      coalesce(a.platform,b.platform,c.platform,d.platform,0) platform
      ,coalesce(a.country_code,b.country_code,c.country_code,d.country_code,'') country_code
      ,coalesce(a.app_version,b.app_version,c.app_version,d.app_version,'') app_version
      ,coalesce(a.ad_placement,b.ad_placement,c.ad_placement,'') ad_placement
      ,default.bitmap_count(default.bitmap_union(d.dau))  dau
      ,default.bitmap_count(default.bitmap_union(a.ad_placement_show_user_cnt))/default.bitmap_count(default.bitmap_union(d.dau))
      ,max(ad_placement_show_cnt)/default.bitmap_count(default.bitmap_union(d.dau))
      ,max(ad_real_impressions_cnt)/max(ad_placement_show_cnt)
      ,max(ad_real_impressions_cnt)/default.bitmap_count(default.bitmap_union(d.dau))
      ,max(ad_income)
      ,max(ad_income) * 1000/max(ad_real_impressions_cnt)

      from
      (
          select
          platform
          ,country_code
          ,app_version
          ,ad_placement
          ,default.bitmap_agg(user_id) ad_placement_show_user_cnt
          ,count(*) ad_placement_show_cnt
          from dwm.dwm_ad_user_ad_placement_show_1d
          where dt = '${date_var}'
          group by 1,2,3,4
      )  a
      full join  (
          select
          platform
          ,country_code
          ,app_version
          ,ad_placement
          ,default.bitmap_agg(user_id) ad_real_impressions_user_cnt
          ,count(*) ad_real_impressions_cnt
          from dwm.dwm_ad_user_ad_real_impressions_1d
          where dt = '${date_var}'
          group by 1,2,3,4
      ) b on a.platform = b.platform and a.country_code = b.country_code and a.app_version = b.app_version and a.ad_placement = b.ad_placement
      full join  (
          select
          platform
          ,country_code
          ,app_version
          ,ad_placement
          ,sum(ecpm) ad_income
          from dwm.dwm_ad_user_ad_revenue_1d
          where dt = '${date_var}'
          group by 1,2,3,4
      ) c on a.platform = c.platform and a.country_code = c.country_code and a.app_version = c.app_version and a.ad_placement = c.ad_placement
      full join (

      select
      platform
      ,country_code
      ,app_version
      ,default.bitmap_agg(user_id) dau
      from  dwm.dwm_user_wide_active_1d
      where dt = '${date_var}'
      group by 1,2,3
      ) d on a.platform = d.platform and a.country_code = d.country_code and a.app_version = d.app_version

      group by 1,2,3,4
) t