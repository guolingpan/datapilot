

/*

CREATE TABLE `ads_bi_user_auth_push_info_1d`(
  `platform` bigint COMMENT '平台 1-安卓 2-ios',
  `app_version` varchar(65533) COMMENT 'app版本号',
  `auth_rate` double COMMENT '通知权限授权率',
  `push_send_avg` double COMMENT 'push覆盖率',
  `push_click_rate` double COMMENT 'push点击率',
  `retain1` double COMMENT '次留')
COMMENT '通知权限分析数据，superset看板'
PARTITIONED BY (
  `dt` string)

*/

insert overwrite table   ads.ads_bi_user_auth_push_info_1d partition(dt='${date_var}')
select
    cast(coalesce(a.platform,b.platform,c.platform,d.platform,0) as bigint)                           platform
    ,coalesce(a.app_version,b.app_version,c.app_version,d.app_version,'')                           app_version
    ,max(not_permission_success_user_cnt)/max(not_permission_user_cnt)                              auth_rate
    ,max(push_send_user_cnt)/max(d.new_user_cnt)                                                    push_send_avg
    ,if(max(push_open_user_cnt) = 0,null,max(push_open_user_cnt)/max(push_send_user_cnt))           push_click_rate
    ,max(d.active_new_user_cnt)/max(d.new_user_cnt)                                                 retain1
from  (
    select
    dt
    ,platform
    ,app_version
    ,default.bitmap_count(default.bitmap_agg(user_id)) not_permission_user_cnt
    from dwm.`dwm_user_system_not_permission_show_1d`
    where dt = '${date_var}'
    group by 1,2,3
) a
full join  (
    select
    dt
    ,platform
    ,app_version
    ,default.bitmap_count(default.bitmap_agg(user_id)) not_permission_success_user_cnt
    from dwm.`dwm_user_not_permission_success_1d`
    where dt = '${date_var}'
    group by 1,2,3
) b on a.dt = b.dt and  a.platform = b.platform and a.app_version = b.app_version
full join
(
    select
    dt
    ,platform
    ,app_version
    ,default.bitmap_count(default.bitmap_agg(if(push_send_cnt > 0, user_id,null)))  push_send_user_cnt
    ,default.bitmap_count(default.bitmap_agg(if(push_open_cnt > 0, user_id,null)))  push_open_user_cnt
    ,sum(push_send_cnt)  push_send_cnt
    ,sum(push_open_cnt)  push_open_cnt
    from dwm.`dwm_market_user_push_info_1d`
    where dt = '${date_var}'
    group by 1,2,3
) c  on a.dt = c.dt and  a.platform = c.platform and a.app_version = c.app_version

full join (
        select
        t1.dt
        ,t1.platform
        ,t1.app_version
        ,default.bitmap_count(default.bitmap_agg(t1.user_id)) new_user_cnt
        ,default.bitmap_count(default.bitmap_agg(t2.user_id)) active_new_user_cnt
        from (
            select  distinct dt, platform,app_version, coalesce(user_id,match_id) user_id
            from ads.ads_wide_user_create_v3_1d  where dt = '${date_var}'
        ) t1
        left join (
            select distinct dt,  platform,app_version,user_id
            from  dwm.dwm_user_wide_active_1d    where dt = date(date_add('${date_var}',1))
        ) t2 on t1.platform = t2.platform and t1.app_version = t2.app_version and t1.user_id = t2.user_id
        group by 1,2,3
) d on  a.dt = d.dt and a.platform = d.platform and a.app_version = d.app_version


and a.platform = d.platform and a.app_version = d.app_version



group by 1,2