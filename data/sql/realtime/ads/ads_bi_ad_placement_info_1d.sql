
insert overwrite ads.ads_bi_ad_placement_info_1d partition(dt ='${date_var}')


select
'${date_var}' dt
,coalesce(a.platform,b.platform,c.platform,d.platform,0) platform
,coalesce(a.country_code,b.country_code,c.country_code,d.country_code,'') country_code
,coalesce(a.app_version,b.app_version,c.app_version,d.app_version,'') app_version
,coalesce(a.ad_placement,b.ad_placement,c.ad_placement,'') ad_placement
,bitmap_union(d.dau)  dau
,bitmap_count(bitmap_union(a.ad_placement_show_user_cnt))/bitmap_count(bitmap_union(d.dau))
,max(ad_placement_show_cnt)/bitmap_count(bitmap_union(d.dau))
,max(ad_real_impressions_cnt)/max(ad_placement_show_cnt)
,max(ad_real_impressions_cnt)/bitmap_count(bitmap_union(d.dau))
,max(ad_income)
,max(ad_income) * 1000/max(ad_real_impressions_cnt)

from
(
    select
    platform
    ,country_code
    ,app_version
    ,ad_placement
    ,bitmap_union(to_bitmap(user_id)) ad_placement_show_user_cnt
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
    ,bitmap_union(to_bitmap(user_id)) ad_real_impressions_user_cnt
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
 ,bitmap_union(to_bitmap(user_id)) dau
 from  dwm.dwm_user_wide_active_1d
 where dt = '${date_var}'
 group by 1,2,3
) d on a.platform = d.platform and a.country_code = d.country_code and a.app_version = d.app_version


group by 1,2,3,4,5